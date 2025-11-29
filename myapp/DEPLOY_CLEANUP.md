# Cleanup Fonksiyonlarını Deploy Etme

## 🔧 Sorun
`occurredAt` field'ı **string formatında** (`"2025-11-18T17:49:20.000Z"`), Timestamp değil. Bu yüzden eski cleanup fonksiyonu çalışmıyordu.

## ✅ Çözüm
Cleanup fonksiyonları artık hem **string** hem **Timestamp** formatını destekliyor.

## 🚀 Deploy Etme

### 1. Manuel Temizleme Fonksiyonu (Hemen Çalıştır)
```bash
cd functions
firebase deploy --only functions:cleanupAllOldEarthquakes
```

### 2. Otomatik Temizleme Fonksiyonu (Her 5 Dakikada Bir)
```bash
cd functions
firebase deploy --only functions:cleanupOldEarthquakes
```

### 3. Her İkisini Birden Deploy Et
```bash
cd functions
firebase deploy --only functions:cleanupAllOldEarthquakes,cleanupOldEarthquakes
```

## 📋 Deploy Sonrası

### Manuel Temizleme (Bir Kez)
Tarayıcıda açın:
```
https://us-central1-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes
```

Bu sefer **18 Kasım'dan kalma eski verileri** silecek!

## ⚙️ Nasıl Çalışıyor?

1. Tüm depremleri çeker (500'lük batch'ler)
2. Her deprem için `occurredAt` field'ını kontrol eder:
   - **Timestamp** formatı: `occurredAt.toDate()`
   - **String** formatı: `new Date(occurredAt)`
   - **Timestamp object**: `new Date(occurredAt.seconds * 1000)`
3. 30 dakikadan eski olanları siler
4. Sonraki batch'e geçer

## ✅ Kontrol

Firebase Console → Firestore → `earthquakes` collection:
- Sadece son 30 dakika içindeki depremler kalmalı
- 18 Kasım'dan kalma veriler silinmiş olmalı

