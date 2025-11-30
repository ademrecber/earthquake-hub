// EMSC WebSocket Listener
// Firebase Cloud Functions yerine bu script çalıştırılacak
// Deprem geldiğinde Supabase Edge Function'ı tetikler

const WebSocket = require('ws');
const axios = require('axios');
const http = require('http');

const SUPABASE_URL = process.env.SUPABASE_URL || '';
const SUPABASE_ANON_KEY = process.env.SUPABASE_ANON_KEY || '';
const EDGE_FUNCTION_URL = `${SUPABASE_URL}/functions/v1/process-earthquake`;

// EMSC WebSocket URL
const EMSC_WS_URL = 'wss://www.seismicportal.eu/standing_order/websocket';

// İşlenmiş depremler (duplicate kontrolü)
const processedQuakes = new Set();
const CACHE_CLEAR_INTERVAL = 1000 * 60 * 10; // 10 dakika

// Cache temizleme
setInterval(() => {
  processedQuakes.clear();
  console.log('[Cache] Processed quakes cache cleared');
}, CACHE_CLEAR_INTERVAL);

let ws;
let reconnectAttempts = 0;
const MAX_RECONNECT_ATTEMPTS = 10;

function connect() {
  console.log('[EMSC] Connecting to WebSocket...');
  
  ws = new WebSocket(EMSC_WS_URL);
  
  ws.on('open', () => {
    console.log('[EMSC] WebSocket connected');
    reconnectAttempts = 0;
    
    // EMSC'ye subscribe ol (Türkiye ve çevresi)
    const subscribeMessage = {
      action: 'subscribe',
      channel: 'earthquakes',
      region: {
        type: 'circle',
        coordinates: [35.0, 39.0], // Türkiye merkez
        radius: 1000, // 1000km yarıçap
      },
    };
    
    ws.send(JSON.stringify(subscribeMessage));
    console.log('[EMSC] Subscribed to earthquakes');
  });
  
  ws.on('message', async (data) => {
    try {
      const message = JSON.parse(data.toString());
      
      // EMSC mesaj formatı
      if (message.type === 'earthquake' || message.data) {
        const quake = parseEmscMessage(message);
        
        if (!quake) return;
        
        // Duplicate kontrolü
        const quakeId = `${quake.source}_${quake.id}`;
        if (processedQuakes.has(quakeId)) {
          console.log(`[EMSC] Duplicate quake ignored: ${quakeId}`);
          return;
        }
        
        // Yaş kontrolü (3 dakikadan eski depremler için bildirim gönderme)
        const now = new Date();
        const quakeTime = new Date(quake.occurredAt);
        const ageMs = now.getTime() - quakeTime.getTime();
        const ageMinutes = ageMs / (1000 * 60);
        
        if (ageMinutes > 3) {
          console.log(`[EMSC] Quake too old (${ageMinutes.toFixed(1)} min): ${quakeId}`);
          return;
        }
        
        // Magnitude kontrolü
        if (quake.magnitude < 2.0) {
          console.log(`[EMSC] Quake magnitude too low (${quake.magnitude}): ${quakeId}`);
          return;
        }
        
        processedQuakes.add(quakeId);
        
        console.log(`[EMSC] New quake: ${quake.magnitude}M @ ${quake.location} (${quakeId})`);
        
        // Supabase Edge Function'ı tetikle
        await triggerSupabaseFunction(quake);
      }
    } catch (error) {
      console.error('[EMSC] Message parse error:', error);
    }
  });
  
  ws.on('error', (error) => {
    console.error('[EMSC] WebSocket error:', error);
  });
  
  ws.on('close', () => {
    console.log('[EMSC] WebSocket closed');
    
    // Reconnect logic
    if (reconnectAttempts < MAX_RECONNECT_ATTEMPTS) {
      reconnectAttempts++;
      const delay = Math.min(1000 * Math.pow(2, reconnectAttempts), 30000); // Exponential backoff, max 30s
      console.log(`[EMSC] Reconnecting in ${delay}ms (attempt ${reconnectAttempts}/${MAX_RECONNECT_ATTEMPTS})...`);
      setTimeout(connect, delay);
    } else {
      console.error('[EMSC] Max reconnect attempts reached. Exiting.');
      process.exit(1);
    }
  });
}

function parseEmscMessage(message) {
  try {
    // EMSC mesaj formatına göre parse et
    const data = message.data || message;
    
    if (!data.geometry || !data.properties) {
      return null;
    }
    
    const coords = data.geometry.coordinates;
    const props = data.properties;
    
    return {
      id: data.id || `${Date.now()}_${Math.random()}`,
      magnitude: props.mag || props.magnitude || 0,
      latitude: coords[1],
      longitude: coords[0],
      depth: coords[2] || 0,
      location: props.flynn_region || props.title || 'Unknown Location',
      occurredAt: new Date(props.time || props.time).toISOString(),
      source: 'EMSC',
    };
  } catch (error) {
    console.error('[EMSC] Parse error:', error);
    return null;
  }
}

async function triggerSupabaseFunction(earthquake) {
  try {
    const response = await axios.post(
      EDGE_FUNCTION_URL,
      { earthquake },
      {
        headers: {
          'Authorization': `Bearer ${SUPABASE_ANON_KEY}`,
          'Content-Type': 'application/json',
        },
        timeout: 30000, // 30 saniye timeout
      }
    );
    
    if (response.data.success) {
      console.log(`[Supabase] Function triggered: ${response.data.sent} notifications sent`);
    } else {
      console.error(`[Supabase] Function failed: ${response.data.message}`);
    }
  } catch (error) {
    console.error('[Supabase] Function trigger error:', error.message);
  }
}

// Başlat
console.log('[EMSC] Starting EMSC WebSocket listener...');
console.log(`[EMSC] Supabase URL: ${SUPABASE_URL}`);
console.log(`[EMSC] Edge Function URL: ${EDGE_FUNCTION_URL}`);

connect();

// RENDER İÇİN GEREKLİ OLAN "DUMMY" (SAHTE) SUNUCU
// Render, bir port dinlemezsek uygulamayı kapatır.
// Bu yüzden basit bir HTTP sunucusu açıyoruz (ÜCRETSİZ Web Service için)
const port = process.env.PORT || 3000;

const server = http.createServer((req, res) => {
  res.statusCode = 200;
  res.setHeader('Content-Type', 'text/plain');
  res.end('EMSC Listener Calisiyor (Deprem Bekcisi Aktif)\n');
});

server.listen(port, () => {
  console.log(`[RENDER] Health check sunucusu ${port} portunda çalışıyor.`);
});

// Graceful shutdown
process.on('SIGINT', () => {
  console.log('[EMSC] Shutting down...');
  if (ws) {
    ws.close();
  }
  if (server) {
    server.close();
  }
  process.exit(0);
});

