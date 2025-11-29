# Railway Deploy - EMSC WebSocket Listener

## 🎯 Hedef: 1 Saniye Gecikme

Bu script **WebSocket** kullanarak EMSC'den anlık deprem verisi alır.
**Polling değil, gerçek zamanlı bağlantı!**

## 🚀 Railway'de Deploy

### 1. Railway Hesabı Oluştur
- https://railway.app → Sign up (GitHub ile)

### 2. Yeni Proje Oluştur
- "New Project" → "Deploy from GitHub repo"
- Repository'yi seç (veya "Empty Project")

### 3. Environment Variables Ekle
Railway Dashboard → Project → Service → Variables:

```
SUPABASE_URL=https://khajkysnxwcgixwemgsc.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtoYWpreXNueHdjZ2l4d2VtZ3NjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ0MzYwNzMsImV4cCI6MjA4MDAxMjA3M30.rZi7J4luQubCGkG-jeStWFCN2kctx1pOIiAoFDU7ZeQ
```

### 4. Deploy
- Railway otomatik olarak `package.json` ve `Procfile`'ı algılar
- `npm install` ve `npm start` otomatik çalışır
- Script 7/24 çalışır!

## ✅ Kontrol

Railway Dashboard → Deployments → Logs:
- `[EMSC] WebSocket connected` görünmeli
- `[EMSC] Subscribed to earthquakes` görünmeli

## 💰 Maliyet

**Railway Free Tier:**
- $5 ücretsiz kredi/ay
- Bu script için yeterli (çok düşük kaynak kullanımı)

## 🔄 Otomatik Restart

Railway otomatik olarak:
- Script crash olursa restart eder
- Deployment sonrası restart eder
- 7/24 çalışır

## 🎯 Sonuç

- **Gecikme: 1-2 saniye** ✅
- **7/24 çalışır** ✅
- **Ücretsiz** ✅
- **Otomatik restart** ✅

