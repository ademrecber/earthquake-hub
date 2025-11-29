# ⚠️ FIREBASE CLOUD FUNCTIONS KAPATILDI

Bu klasördeki Firebase Cloud Functions **Supabase Edge Functions** ile değiştirildi.

## Neden Kapatıldı?

- **Maliyet Tasarrufu**: Supabase %80-95 daha ucuz
- **PostGIS**: Coğrafi sorgular milisaniyeler içinde (Firebase'den 20-200x daha hızlı)
- **Modern Mimari**: EMSC WebSocket → Supabase Edge Function → PostGIS → FCM

## Yeni Mimari

**Eski (Firebase):**
```
EMSC/USGS API → Firebase Cloud Functions → Firestore → FCM
```

**Yeni (Supabase):**
```
EMSC WebSocket → Node.js Listener → Supabase Edge Function → PostGIS Query → FCM
```

## Yeni Dosyalar

- `supabase/functions/process-earthquake/` - Supabase Edge Function
- `supabase/scripts/emsc-listener.js` - EMSC WebSocket Listener
- `supabase/migrations/` - PostGIS migration'ları

## Geri Dönüş

Eğer Firebase'e geri dönmek isterseniz:
1. `functions/index.js` dosyasını geri yükleyin
2. `firebase deploy --only functions` çalıştırın

**NOT**: Bu dosyalar artık kullanılmıyor ve maliyet tasarrufu için kapatıldı.

