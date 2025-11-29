# Render Deploy - EMSC WebSocket Listener

## 🎯 Hedef: 1 Saniye Gecikme

Bu script **WebSocket** kullanarak EMSC'den anlık deprem verisi alır.
**Polling değil, gerçek zamanlı bağlantı!**

## 🚀 Render'de Deploy

### 1. Render Hesabı Oluştur
- https://render.com → Sign up (GitHub ile)

### 2. Yeni Web Service Oluştur
- "New" → "Web Service"
- GitHub repository'yi bağla
- Root Directory: `supabase`

### 3. Ayarlar
- **Name:** `emsc-listener`
- **Environment:** `Node`
- **Build Command:** `npm install`
- **Start Command:** `npm start`
- **Plan:** Free (yeterli)

### 4. Environment Variables Ekle
Render Dashboard → Environment:

```
SUPABASE_URL=https://khajkysnxwcgixwemgsc.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtoYWpreXNueHdjZ2l4d2VtZ3NjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ0MzYwNzMsImV4cCI6MjA4MDAxMjA3M30.rZi7J4luQubCGkG-jeStWFCN2kctx1pOIiAoFDU7ZeQ
```

### 5. Deploy
- "Create Web Service" → Otomatik deploy başlar
- Script 7/24 çalışır!

## ✅ Kontrol

Render Dashboard → Logs:
- `[EMSC] WebSocket connected` görünmeli
- `[EMSC] Subscribed to earthquakes` görünmeli

## 💰 Maliyet

**Render Free Tier:**
- Ücretsiz (sleep olabilir, ama WebSocket bağlantısı korunur)
- Upgrade: $7/ay (sleep yok, 7/24 çalışır)

## 🔄 Otomatik Restart

Render otomatik olarak:
- Script crash olursa restart eder
- Deployment sonrası restart eder
- 7/24 çalışır (paid plan'da)

## 🎯 Sonuç

- **Gecikme: 1-2 saniye** ✅
- **7/24 çalışır** ✅
- **Ücretsiz (free tier)** ✅
- **Otomatik restart** ✅

