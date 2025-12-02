# 🚀 Optimizasyon Planı: 0-1 Saniye Hedefi

## ❌ Mevcut Sorun: 3 Servis (Çok Yavaş + Maliyetli)

```
EMSC WebSocket → Render (Node.js) → Supabase Edge Function → FCM → Kullanıcı
```

**Sorunlar:**
- 3 farklı servis (Render, Supabase, FCM)
- Her servis gecikme ekliyor
- Maliyet: Render ($7/ay) + Supabase + FCM
- Toplam gecikme: ~2-3 saniye

## ✅ Çözüm: 2 Servis (Supabase + FCM)

### Seçenek 1: Supabase Edge Function (Serverless - WebSocket ÇALIŞMAZ)

**Sorun:** Edge Function'lar serverless - sürekli WebSocket dinleyemez.

### Seçenek 2: Flutter App'te WebSocket (Client-Side)

**Avantajlar:**
- ✅ Render'a gerek yok
- ✅ Direkt EMSC → Flutter App → FCM (local notification)
- ✅ 0-1 saniye hedefi
- ✅ Ücretsiz

**Dezavantajlar:**
- ⚠️ Background'da çalışmayabilir (Android/iOS kısıtlamaları)
- ⚠️ Her kullanıcı kendi WebSocket bağlantısı yapar (EMSC'e yük)

**Kod:**
```dart
// Flutter app'te direkt WebSocket dinle
final channel = WebSocketChannel.connect(
  Uri.parse('wss://www.seismicportal.eu/standing_order/websocket'),
);

channel.stream.listen((data) {
  // Deprem geldi → Direkt local notification gönder
  // Supabase'e sadece geçmiş için yaz (opsiyonel)
});
```

### Seçenek 3: Supabase Realtime (Önerilen)

**Avantajlar:**
- ✅ Supabase'in kendi WebSocket servisi
- ✅ Ücretsiz tier'da çalışır
- ✅ Edge Function ile entegre
- ✅ 0-1 saniye hedefi

**Sorun:** EMSC WebSocket'i Supabase Realtime'a bridge etmek gerekir.

**Çözüm:** 
1. Render'ı kaldır
2. Supabase Edge Function'da HTTP endpoint oluştur
3. EMSC'den polling yap (her 5 saniyede bir) - Edge Function cron job
4. Yeni deprem gelince → Supabase Realtime'a publish et
5. Flutter app Supabase Realtime'ı dinle → Direkt notification

### Seçenek 4: Hybrid (En İyi)

**Flutter App:**
- Background service → EMSC WebSocket dinle
- Deprem geldi → Direkt local notification
- Supabase'e sadece geçmiş için yaz (opsiyonel)

**Supabase:**
- Sadece geçmiş depremleri sakla
- FCM'e gerek yok (local notification yeterli)

**Sonuç:**
- ✅ 0 servis maliyeti (Render yok)
- ✅ 0-1 saniye gecikme
- ✅ Her kullanıcı kendi WebSocket'i dinler

## 🎯 Önerilen: Seçenek 4 (Hybrid)

**Neden?**
- En hızlı (0-1 saniye)
- En ucuz (Render yok, Supabase sadece DB)
- En basit (Flutter app'te her şey)

**Yapılacaklar:**
1. Render'ı kaldır
2. Flutter app'te WebSocket listener ekle (background service)
3. Deprem geldi → Direkt local notification
4. Supabase'e sadece geçmiş için yaz (opsiyonel)

