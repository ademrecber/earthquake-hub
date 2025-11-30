# 🚀 Render Background Worker Deploy

## ⚠️ ÖNEMLİ: Web Service DEĞİL, Background Worker!

Render'da **Web Service** değil, **Background Worker** kullanmalısınız çünkü:
- ✅ Port dinlemesi gerekmez
- ✅ Sadece script çalışır (WebSocket listener)
- ✅ HTTP server gerekmez

## 📋 ADIM ADIM DEPLOY

### ADIM 1: Render'da Yeni Background Worker Oluştur

1. Render Dashboard'da: **"New +"** butonuna tıklayın
2. **"Background Worker"** seçin (Web Service değil!)
3. GitHub repository'yi bağlayın

### ADIM 2: Service Ayarları

**Name:**
```
emsc-listener
```

**Region:**
```
Oregon (US West) veya size yakın olanı
```

**Branch:**
```
main
```

**Root Directory:**
```
supabase
```
⚠️ **ÖNEMLİ:** Root directory `supabase` olmalı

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

**Variable 1:**
- **Key:** `SUPABASE_URL`
- **Value:** `https://khajkysnxwcgixwemgsc.supabase.co`

**Variable 2:**
- **Key:** `SUPABASE_ANON_KEY`
- **Value:** `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtoYWpreXNueHdjZ2l4d2VtZ3NjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ0MzYwNzMsImV4cCI6MjA4MDAxMjA3M30.rZi7J4luQubCGkG-jeStWFCN2kctx1pOIiAoFDU7ZeQ`

### ADIM 4: Deploy

1. **"Create Background Worker"** butonuna tıklayın
2. Deploy otomatik başlar
3. Logs'da şunları görmelisiniz:
   ```
   [EMSC] WebSocket connected
   [EMSC] Subscribed to earthquakes
   ```

✅ **Başarılı!** Port hatası olmayacak!

## 🔄 Web Service'ten Background Worker'a Geçiş

Eğer zaten Web Service oluşturduysanız:
1. Render Dashboard → Service Settings
2. **"Delete"** butonuna tıklayın
3. Yeni **Background Worker** oluşturun (yukarıdaki adımlar)

## 💰 Maliyet

**Free Tier:**
- ✅ **$0/ay** - Ücretsiz
- ⚠️ Sleep olabilir (15 dakika inactivity)
- ✅ WebSocket reconnect otomatik

**Starter Plan ($7/ay):**
- ✅ 7/24 çalışır (sleep yok)
- ✅ Daha hızlı cold start

## 🎯 Sonuç

- **Port hatası yok** ✅
- **Gecikme: 1-2 saniye** ✅
- **7/24 çalışır** ✅
- **Ücretsiz** ✅

