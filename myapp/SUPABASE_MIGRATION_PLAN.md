# Supabase Geçiş Planı - Uzun Vadeli Optimizasyon

## 📋 Genel Bakış

Bu plan, mevcut Firebase Firestore sisteminden Supabase (PostgreSQL + PostGIS) geçişini detaylandırır. Bu geçiş, coğrafi sorgular için **10-100x performans artışı** sağlayacaktır.

## 🎯 Neden Supabase?

### Mevcut Sorunlar (Firebase Firestore)
1. **Coğrafi Sorgular**: Client-side haversine distance hesaplama - yavaş
2. **Maliyet**: Her deprem için tüm kullanıcıları çekip filtreleme - pahalı
3. **Ölçeklenebilirlik**: N kullanıcı × M konum = O(N×M) - ölçeklenmiyor
4. **SQL Yok**: Karmaşık sorgular yapılamıyor

### Supabase Avantajları
1. **PostGIS**: Server-side coğrafi sorgular - çok hızlı (milisaniyeler)
2. **SQL**: Karmaşık sorgular - esnek
3. **Database Trigger**: Otomatik FCM tetikleme - gerçek zamanlı
4. **Maliyet**: Sadece ilgili kullanıcılar çekiliyor - optimize

## 📊 Performans Karşılaştırması

| İşlem | Firebase (Mevcut) | Supabase (PostGIS) | İyileşme |
|-------|-------------------|-------------------|----------|
| Coğrafi sorgu (100km yarıçap) | ~500-2000ms | ~10-50ms | **20-200x** |
| Kullanıcı filtreleme | Tüm kullanıcılar çekilir | Sadece ilgili kullanıcılar | **%80-90 azalma** |
| Karmaşık sorgular | Client-side | Server-side SQL | **Sınırsız** |

## 🏗️ Mimari Tasarım

### Mevcut Mimari (Firebase)
```
EMSC API → Cloud Functions → Firestore (tüm kullanıcılar) → FCM (token bazlı)
```

### Yeni Mimari (Supabase)
```
EMSC API → Supabase Edge Function → PostgreSQL (PostGIS sorgusu) → FCM (topic/token)
```

## 📝 Geçiş Adımları

### Aşama 1: Supabase Kurulumu (1-2 gün)
1. Supabase projesi oluştur
2. PostGIS extension'ı aktif et
3. Veritabanı şeması oluştur:
   - `users` tablosu (fcm_token, location, criteria)
   - `earthquakes` tablosu (geography type ile)
   - Index'ler (coğrafi sorgular için)

### Aşama 2: Veri Migration (2-3 gün)
1. Mevcut Firestore verilerini Supabase'e taşı
2. Coğrafi verileri PostGIS formatına çevir
3. Test ve doğrulama

### Aşama 3: Edge Functions (2-3 gün)
1. EMSC WebSocket listener (Supabase Edge Function)
2. Database trigger (yeni deprem → FCM tetikleme)
3. PostGIS sorgusu ile kullanıcı filtreleme

### Aşama 4: Flutter Entegrasyonu (2-3 gün)
1. Supabase client kurulumu
2. Auth sistemi (Supabase Auth)
3. Real-time subscriptions (Supabase Realtime)

### Aşama 5: Test ve Optimizasyon (2-3 gün)
1. Performans testleri
2. Maliyet analizi
3. Production deployment

## 🔧 Teknik Detaylar

### Supabase Schema

```sql
-- Users tablosu
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  fcm_token TEXT UNIQUE NOT NULL,
  location GEOGRAPHY(POINT, 4326), -- PostGIS point
  min_magnitude FLOAT DEFAULT 3.0,
  max_distance_km FLOAT DEFAULT 100.0,
  is_active BOOLEAN DEFAULT true,
  data_source TEXT DEFAULT 'EMSC',
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- Coğrafi index (kritik!)
CREATE INDEX idx_users_location ON users USING GIST(location);

-- Earthquakes tablosu
CREATE TABLE earthquakes (
  id TEXT PRIMARY KEY,
  magnitude FLOAT NOT NULL,
  location GEOGRAPHY(POINT, 4326),
  depth FLOAT,
  occurred_at TIMESTAMP NOT NULL,
  source TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Coğrafi index
CREATE INDEX idx_earthquakes_location ON earthquakes USING GIST(location);
```

### Supabase Edge Function (Deno/TypeScript)

```typescript
// supabase/functions/process-earthquake/index.ts
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

serve(async (req) => {
  const { earthquake } = await req.json()
  
  // PostGIS sorgusu: 150km yarıçapındaki aktif kullanıcıları bul
  const { data: users } = await supabase
    .from('users')
    .select('fcm_token, min_magnitude, max_distance_km')
    .eq('is_active', true)
    .eq('data_source', earthquake.source)
    .gte('min_magnitude', earthquake.magnitude)
    .filter('location', 'st_dwithin', {
      point: `POINT(${earthquake.longitude} ${earthquake.latitude})`,
      distance: earthquake.max_distance_km || 150
    })
  
  // FCM gönderimi
  // ...
})
```

## ⚠️ Riskler ve Önlemler

1. **Migration Risk**: Veri kaybı riski
   - **Önlem**: Aşamalı migration, paralel çalıştırma

2. **Downtime**: Sistem kesintisi
   - **Önlem**: Blue-green deployment

3. **Öğrenme Eğrisi**: Yeni teknoloji
   - **Önlem**: Kapsamlı dokümantasyon, test

## 📈 Beklenen Sonuçlar

### Performans
- Coğrafi sorgular: **20-200x daha hızlı**
- Bildirim gecikmesi: **1-2 saniye** (şu an: 16-35 saniye)

### Maliyet
- Firestore read: **%80-90 azalma**
- Toplam maliyet: **%60-70 azalma**

### Ölçeklenebilirlik
- 10,000 kullanıcı: Sorunsuz
- 100,000 kullanıcı: Sorunsuz
- 1,000,000 kullanıcı: Sorunsuz

## 🚀 Uygulama Zaman Çizelgesi

- **Toplam Süre**: 10-15 gün
- **Öncelik**: Orta (Topic bazlı sistem çalışıyorsa acil değil)
- **Başlangıç**: Topic bazlı sistem stabil olduktan sonra

## ✅ Sonuç

Supabase geçişi, uzun vadede **kritik bir optimizasyon**dur. Ancak şu an topic bazlı sistem ile **%80-90 maliyet azalması** sağlandığı için acil değildir.

**Öneri**: Topic bazlı sistemi 1-2 hafta test edin, sonra Supabase geçişini planlayın.

