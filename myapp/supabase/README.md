# Supabase Migration Guide

## Firebase'den Supabase'e Geçiş

Bu migration, Firebase maliyetlerini azaltmak için Supabase'e geçiş yapıyor.

### Avantajlar

1. **Maliyet**: Supabase genelde Firebase'den %80-90 daha ucuz
2. **PostGIS**: Coğrafi sorgular milisaniyeler içinde (Firebase'den 20-200x daha hızlı)
3. **SQL**: Güçlü SQL sorguları (Firebase NoSQL'den çok daha esnek)
4. **Açık Kaynak**: Kendi sunucunuzda çalıştırabilirsiniz

### Kurulum

#### 1. Supabase Projesi Oluştur

1. [Supabase](https://supabase.com) hesabı oluştur
2. Yeni proje oluştur
3. Proje URL ve anon key'i al

#### 2. Migration'ları Çalıştır

Supabase Dashboard → SQL Editor → Migration dosyalarını sırayla çalıştır:

1. `001_initial_schema.sql` - Tablolar ve PostGIS extension
2. `002_postgis_function.sql` - PostGIS fonksiyonu

#### 3. Environment Variables

Flutter projesinde `.env` dosyası oluştur (veya `lib/core/config/supabase_config.dart`):

```dart
const String supabaseUrl = 'YOUR_SUPABASE_URL';
const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

#### 4. Edge Function Deploy

Supabase Dashboard → Edge Functions → `process-earthquake` function'ı deploy et:

```bash
supabase functions deploy process-earthquake
```

Edge Function environment variables:
- `FCM_SERVER_KEY`: Firebase FCM server key (bildirim göndermek için)
- `SUPABASE_URL`: Supabase proje URL
- `SUPABASE_SERVICE_ROLE_KEY`: Supabase service role key (admin erişimi için)

#### 5. EMSC Listener (Node.js Script)

Firebase Cloud Functions yerine, EMSC'yi dinleyen bir Node.js script çalıştırın:

```bash
node supabase/scripts/emsc-listener.js
```

Bu script:
- EMSC WebSocket'i dinler
- Yeni deprem geldiğinde Supabase Edge Function'ı tetikler
- Edge Function PostGIS sorgusu yapar ve FCM gönderir

### Mimari

```
EMSC WebSocket → Node.js Listener → Supabase Edge Function → PostGIS Query → FCM
```

### Maliyet Karşılaştırması

**Firebase (Firestore):**
- Read: $0.06 per 100k
- Write: $0.18 per 100k
- 1M kullanıcı için: ~$500-1000/ay

**Supabase:**
- Database: $25/ay (Pro plan)
- Edge Functions: Dahil
- 1M kullanıcı için: ~$25-50/ay

**Tasarruf: %80-95**

### Migration Checklist

- [ ] Supabase projesi oluşturuldu
- [ ] Migration'lar çalıştırıldı
- [ ] Edge Function deploy edildi
- [ ] Flutter Supabase client entegre edildi
- [ ] EMSC listener script çalışıyor
- [ ] FCM server key ayarlandı
- [ ] Test edildi (deprem bildirimi gönderildi)
- [ ] Firebase Cloud Functions kapatıldı (maliyet tasarrufu)

### Notlar

- **FCM kalıyor**: Supabase'in kendi push servisi yok, FCM kullanmaya devam ediyoruz
- **Firebase Auth → Supabase Auth**: Auth migration ayrı bir adım (opsiyonel)
- **Veri Migration**: Mevcut Firestore verilerini Supabase'e taşıma script'i ayrıca yazılmalı

