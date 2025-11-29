# Eski Deprem Verilerini Temizleme Rehberi

## 🎯 Amaç
Firestore'daki `/earthquakes` collection'ında 18 Kasım'dan kalma eski verileri temizlemek.

## 📋 Yöntemler

### ✅ Yöntem 1: Firebase Console (En Kolay)

1. **Firebase Console'a Git:**
   ```
   https://console.firebase.google.com/u/0/project/earthquake-hub-26cda/functions
   ```

2. **Fonksiyonu Bul:**
   - `cleanupAllOldEarthquakes` fonksiyonunu bulun
   - Eğer görünmüyorsa, önce deploy etmeniz gerekir (aşağıya bakın)

3. **Test Et:**
   - Fonksiyonun yanındaki "Test" veya "Çalıştır" butonuna tıklayın
   - Sonucu bekleyin (birkaç dakika sürebilir)

### ✅ Yöntem 2: Tarayıcıdan Direkt Çağırma

**Adımlar:**
1. Proje region'ınızı öğrenin (genelde `us-central1`, `europe-west1`, `asia-southeast1`)
2. Tarayıcıda şu URL'i açın:
   ```
   https://REGION-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes
   ```
   
   **Örnek URL'ler:**
   - `https://us-central1-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes`
   - `https://europe-west1-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes`
   - `https://asia-southeast1-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes`

3. Sonuç JSON formatında gelecek:
   ```json
   {
     "success": true,
     "deleted": 1234,
     "message": "Successfully deleted 1234 old earthquakes"
   }
   ```

### ✅ Yöntem 3: Terminal/Command Line

**Windows PowerShell:**
```powershell
Invoke-WebRequest -Uri "https://REGION-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes"
```

**cURL (Linux/Mac):**
```bash
curl https://REGION-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes
```

## 🚀 Fonksiyonu Deploy Etme (İlk Kez)

Eğer fonksiyon Firebase Console'da görünmüyorsa, deploy etmeniz gerekir:

```bash
cd functions
firebase deploy --only functions:cleanupAllOldEarthquakes
```

## ⚙️ Otomatik Temizleme (Gelecek İçin)

Otomatik temizleme fonksiyonunu deploy edin (her 5 dakikada bir çalışır):

```bash
cd functions
firebase deploy --only functions:cleanupOldEarthquakes
```

## 📊 Kontrol

Firebase Console → Firestore → `earthquakes` collection'ını kontrol edin:
- Sadece son 30 dakika içindeki depremler kalmalı
- 18 Kasım'dan kalma eski veriler silinmiş olmalı

## ⚠️ Notlar

- Fonksiyon 30 dakikadan eski TÜM depremleri siler
- Her seferinde 500 kayıt silinir (daha fazlası varsa tekrar çalıştırın)
- İşlem birkaç dakika sürebilir (çok sayıda kayıt varsa)
- Silme işlemi geri alınamaz!

## 🔍 Region Nasıl Bulunur?

1. Firebase Console → Functions
2. Herhangi bir fonksiyonun URL'ine bakın
3. URL'deki region'ı kopyalayın (örn: `us-central1`)

