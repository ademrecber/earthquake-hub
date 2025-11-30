// Supabase Edge Function: EMSC deprem işleme ve FCM gönderimi
// Deno runtime - TypeScript
// TURBO MOD: Veritabanı yazmadan önce bildirim gönder (hız optimizasyonu)

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// FCM Server Key (Legacy API - daha basit)
const FCM_SERVER_KEY = Deno.env.get('FCM_SERVER_KEY') || '';

serve(async (req) => {
  const startTime = Date.now();
  
  try {
    const { earthquake } = await req.json();
    
    // ERKEN UYARI: 3 dakikadan eski depremler için bildirim gönderme
    const now = new Date();
    const quakeTime = new Date(earthquake.occurredAt);
    const ageMs = now.getTime() - quakeTime.getTime();
    const ageMinutes = ageMs / (1000 * 60);
    
    if (ageMinutes > 3) {
      return new Response(
        JSON.stringify({ success: false, message: 'Earthquake too old' }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );
    }
    
    // Magnitude kontrolü
    if (earthquake.magnitude < 2.0) {
      return new Response(
        JSON.stringify({ success: false, message: 'Magnitude too low' }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );
    }
    
    // Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL') || '';
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '';
    const supabase = createClient(supabaseUrl, supabaseKey);
    
    // POSTGIS SORGUSU: Kullanıcı kriterlerine göre filtreleme
    // WHERE ST_DWithin(...) AND magnitude >= user_min_magnitude AND distance <= user_max_distance_km
    const { data: users, error } = await supabase.rpc('get_users_in_radius', {
      quake_lat: earthquake.latitude,
      quake_lng: earthquake.longitude,
      radius_km: 200.0, // Maksimum yarıçap (kullanıcı kriterleri sorgu içinde kontrol edilecek)
      min_magnitude: 2.0, // Minimum (kullanıcı kriterleri sorgu içinde kontrol edilecek)
      data_source: earthquake.source
    });
    
    if (error) {
      console.error('PostGIS query error:', error);
      return new Response(
        JSON.stringify({ success: false, error: error.message }),
        { status: 500, headers: { 'Content-Type': 'application/json' } }
      );
    }
    
    if (!users || users.length === 0) {
      return new Response(
        JSON.stringify({ success: true, sent: 0, message: 'No users in radius' }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );
    }
    
    // Kullanıcı kriterlerine göre filtreleme (min_magnitude, max_distance_km)
    const filteredUsers = users.filter((user: any) => {
      const userMinMag = user.min_magnitude || 2.0;
      const userMaxDist = user.max_distance_km || 200.0;
      const distance = user.distance_km || 0;
      
      // Kullanıcı kriterlerini kontrol et
      return earthquake.magnitude >= userMinMag && distance <= userMaxDist;
    });
    
    if (filteredUsers.length === 0) {
      return new Response(
        JSON.stringify({ success: true, sent: 0, message: 'No users matching criteria' }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );
    }
    
    console.log(`[FCM] Found ${filteredUsers.length} users matching criteria`);
    
    // FCM gönderimi (500'lük paketler halinde - BATCHING)
    const sent = await sendFCMNotificationsBatched(filteredUsers, earthquake);
    
    const duration = Date.now() - startTime;
    
    // ASENKRON: Veritabanına kaydet (bildirim gönderildikten sonra, hız için)
    // Bu işlem bildirim gönderimini bloklamaz
    supabase.from('earthquakes').insert({
      id: earthquake.id,
      magnitude: earthquake.magnitude,
      location: `POINT(${earthquake.longitude} ${earthquake.latitude})`,
      depth: earthquake.depth || 0,
      occurred_at: earthquake.occurredAt,
      source: earthquake.source,
      location_name: earthquake.location || 'Unknown',
    }).then(() => {
      console.log(`[DB] Earthquake logged: ${earthquake.id}`);
    }).catch((err) => {
      console.error('[DB] Log error:', err);
    });
    
    return new Response(
      JSON.stringify({ 
        success: true, 
        sent: sent,
        users_found: filteredUsers.length,
        method: 'postgis',
        duration_ms: duration
      }),
      { status: 200, headers: { 'Content-Type': 'application/json' } }
    );
    
  } catch (error) {
    console.error('Error:', error);
    return new Response(
      JSON.stringify({ success: false, error: error.message }),
      { status: 500, headers: { 'Content-Type': 'application/json' } }
    );
  }
});

// FCM Legacy API: Batch gönderim (500'lük paketler - sendEachForMulticast benzeri)
async function sendFCMNotificationsBatched(users: any[], earthquake: any): Promise<number> {
  if (!FCM_SERVER_KEY) {
    console.error('FCM_SERVER_KEY not set');
    return 0;
  }
  
  let totalSent = 0;
  const BATCH_SIZE = 500; // Google'un limiti (registration_ids array için)
  
  // Token'ları batch'lere böl
  const batches: string[][] = [];
  for (let i = 0; i < users.length; i += BATCH_SIZE) {
    const batch = users.slice(i, i + BATCH_SIZE);
    const tokens = batch.map(u => u.fcm_token).filter(t => t);
    if (tokens.length > 0) {
      batches.push(tokens);
    }
  }
  
  // Paralel gönderim (Promise.all ile)
  const sendPromises = batches.map(async (tokens, batchIndex) => {
    try {
      const response = await fetch('https://fcm.googleapis.com/fcm/send', {
        method: 'POST',
        headers: {
          'Authorization': `key=${FCM_SERVER_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          registration_ids: tokens, // Array - sendEachForMulticast benzeri
          data: {
            type: 'earthquake_alert',
            eventId: earthquake.id,
            magnitude: earthquake.magnitude.toString(),
            location: earthquake.location || 'Unknown',
            latitude: earthquake.latitude.toString(),
            longitude: earthquake.longitude.toString(),
            depth: (earthquake.depth || 0).toString(),
            occurredAt: earthquake.occurredAt,
            source: earthquake.source,
          },
          notification: {
            title: `🚨 ${earthquake.magnitude.toFixed(1)}M Deprem`,
            body: `${earthquake.location || 'Bilinmeyen Konum'}`,
          },
          android: {
            priority: 'high',
            notification: {
              sound: 'default',
              channelId: 'earthquake_alerts',
            },
          },
          apns: {
            headers: {
              'apns-priority': '10',
            },
            payload: {
              aps: {
                sound: 'default',
                contentAvailable: true,
              },
            },
          },
        }),
      });
      
      if (response.ok) {
        const result = await response.json();
        // FCM response: { success: X, failure: Y, results: [...] }
        const successCount = result.success || tokens.length;
        console.log(`[FCM] Batch ${batchIndex + 1}: ${successCount}/${tokens.length} sent`);
        return successCount;
      } else {
        const error = await response.text();
        console.error(`[FCM] Batch ${batchIndex + 1} error: ${error}`);
        return 0;
      }
    } catch (error) {
      console.error(`[FCM] Batch ${batchIndex + 1} error:`, error);
      return 0;
    }
  });
  
  const results = await Promise.all(sendPromises);
  totalSent = results.reduce((sum, r) => sum + r, 0);
  
  console.log(`[FCM] Total sent: ${totalSent}/${users.length}`);
  return totalSent;
}
