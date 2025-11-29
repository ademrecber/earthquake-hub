# 🚀 Render Deploy - Adım Adım (ÜCRETSİZ)

## ⚠️ ÖNEMLİ: Free Tier Uyarısı

Render Free Tier'da:
- **Sleep olabilir** (15 dakika inactivity sonrası)
- **Ama WebSocket bağlantısı korunur** (uyandığında otomatik reconnect)
- **İlk request'te 30-60 saniye gecikme olabilir** (cold start)

**Çözüm:** Ücretsiz kullanmak için bu kabul edilebilir. Veya $7/ay ile 7/24 çalışır.

## 📋 ADIM ADIM DEPLOY

### ADIM 1: Render'da Yeni Web Service Oluştur

1. Render Dashboard'da: **"New +"** butonuna tıklayın
2. **"Web Service"** seçin
3. GitHub repository'yi bağlayın:
   - "Connect account" → GitHub hesabınızı seçin
   - Repository'yi seçin: `myapp` (veya proje adınız)
   - "Connect" butonuna tıklayın

### ADIM 2: Service Ayarları

**Name:**
```
emsc-listener
```

**Region:**
```
Frankfurt (EU) veya Oregon (US) - size yakın olanı seçin
```

**Branch:**
```
main (veya master)
```

**Root Directory:**
```
supabase
```
⚠️ **ÖNEMLİ:** Root directory `supabase` olmalı (package.json orada)

**Environment:**
```
Node
```

**Build Command:**
```
npm install
```

**Start Command:**
```
npm start
```

**Plan:**
```
Free
```
✅ **ÜCRETSİZ** - Sleep olabilir ama çalışır

### ADIM 3: Environment Variables Ekle

"Environment" sekmesine gidin, şu 2 variable'ı ekleyin:

**Variable 1:**
- **Key:** `SUPABASE_URL`
- **Value:** `https://khajkysnxwcgixwemgsc.supabase.co`
- **Add** butonuna tıklayın

**Variable 2:**
- **Key:** `SUPABASE_ANON_KEY`
- **Value:** `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtoYWpreXNueHdjZ2l4d2VtZ3NjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ0MzYwNzMsImV4cCI6MjA4MDAxMjA3M30.rZi7J4luQubCGkG-jeStWFCN2kctx1pOIiAoFDU7ZeQ`
- **Add** butonuna tıklayın

### ADIM 4: Deploy

1. **"Create Web Service"** butonuna tıklayın
2. Deploy otomatik başlar (2-3 dakika sürer)
3. Logs'u izleyin:
   - `npm install` çalışır
   - `npm start` çalışır
   - `[EMSC] WebSocket connected` görünmeli ✅

### ADIM 5: Kontrol

**Logs'da görmeniz gerekenler:**
```
[EMSC] Starting EMSC WebSocket listener...
[EMSC] Supabase URL: https://khajkysnxwcgixwemgsc.supabase.co
[EMSC] Edge Function URL: https://khajkysnxwcgixwemgsc.supabase.co/functions/v1/process-earthquake
[EMSC] Connecting to WebSocket...
[EMSC] WebSocket connected
[EMSC] Subscribed to earthquakes
```

✅ **Başarılı!** Script 7/24 çalışıyor (free tier'da sleep olabilir ama uyandığında otomatik reconnect)

## 💰 Maliyet

**Free Tier:**
- ✅ **$0/ay** - Ücretsiz
- ⚠️ Sleep olabilir (15 dakika inactivity)
- ✅ WebSocket reconnect otomatik

**Starter Plan ($7/ay):**
- ✅ 7/24 çalışır (sleep yok)
- ✅ Daha hızlı cold start

## 🎯 Sonuç

- **Gecikme: 1-2 saniye** ✅ (WebSocket)
- **7/24 çalışır** ✅ (free tier'da sleep olabilir)
- **Ücretsiz** ✅
- **Otomatik restart** ✅

## 🔧 Sorun Giderme

**Problem:** "Build failed"
**Çözüm:** Root directory'in `supabase` olduğundan emin olun

**Problem:** "WebSocket connection failed"
**Çözüm:** Environment variables'ın doğru olduğundan emin olun

**Problem:** "Service sleeping"
**Çözüm:** Normal (free tier). İlk deprem geldiğinde uyanır ve reconnect olur.

