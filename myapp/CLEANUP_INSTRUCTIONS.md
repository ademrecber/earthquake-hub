# Firestore Deprem Verileri Temizleme

## Durum
Firestore'daki `/earthquakes` collection'ında 18 Kasım'dan kalma eski veriler var. Otomatik temizleme fonksiyonu mevcut ama deploy edilmemiş olabilir.

## Çözüm

### 1. Otomatik Temizleme (Önerilen)
`cleanupOldEarthquakes` fonksiyonu her 5 dakikada bir otomatik çalışır ve 30 dakikadan eski depremleri siler.

**Deploy Etmek İçin:**
```bash
cd functions
firebase deploy --only functions:cleanupOldEarthquakes
```

### 2. Manuel Temizleme (Hemen)
Tüm eski depremleri hemen temizlemek için HTTP endpoint'i kullanın:

**Yöntem 1: Tarayıcıdan**
```
https://YOUR_REGION-YOUR_PROJECT.cloudfunctions.net/cleanupAllOldEarthquakes
```

**Yöntem 2: cURL ile**
```bash
curl https://YOUR_REGION-YOUR_PROJECT.cloudfunctions.net/cleanupAllOldEarthquakes
```

**Yöntem 3: Firebase Console'dan**
1. Firebase Console → Functions
2. `cleanupAllOldEarthquakes` fonksiyonunu bul
3. "Test" butonuna tıkla
4. Çalıştır

### 3. Kontrol
Firebase Console → Firestore → `earthquakes` collection'ını kontrol edin.
Sadece son 30 dakika içindeki depremler kalmalı.

## Notlar
- Otomatik temizleme: Her 5 dakikada bir çalışır
- Silme kriteri: 30 dakikadan eski depremler
- Batch limit: Her seferinde 500 kayıt silinir (daha fazlası varsa bir sonraki çalıştırmada devam eder)

