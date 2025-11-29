# 🔐 Secret Token Oluşturma ve Ayarlama

## 1️⃣ Token Oluştur (Windows PowerShell)

PowerShell'i açın ve şu komutu çalıştırın:

```powershell
-join ((48..57) + (65..90) + (97..122) | Get-Random -Count 64 | ForEach-Object {[char]$_})
```

Bu komut **64 karakterlik** güçlü bir random token oluşturur.

**Örnek çıktı:**
```
aB3xK9mP2vQ7nR4tY8uI1oP6sD5fG0hJ9kL2mN8bV3cX7zA
```

## 2️⃣ Token'ı Firebase'e Kaydet

```bash
cd functions
firebase functions:config:set admin.secret_token="BURAYA_OLUŞTURDUĞUNUZ_TOKEN"
firebase functions:config:set admin.email="admin@yourdomain.com"
```

**Örnek:**
```bash
cd functions
firebase functions:config:set admin.secret_token="aB3xK9mP2vQ7nR4tY8uI1oP6sD5fG0hJ9kL2mN8bV3cX7zA"
firebase functions:config:set admin.email="admin@example.com"
```

## 3️⃣ Token'ı Güvenli Bir Yerde Sakla

⚠️ **ÖNEMLİ:** Token'ı asla:
- Git'e commit etme
- Public repository'ye yükleme
- Log dosyalarına yazma
- Screenshot'larda gösterme

✅ **Güvenli saklama:**
- Password manager (1Password, LastPass, Bitwarden)
- Encrypted note
- Güvenli bir dosyada (`.env` - gitignore'da olmalı)

## 4️⃣ Deploy Et

```bash
cd functions
firebase deploy --only functions:cleanupAllOldEarthquakes,deleteAllEarthquakes,testPollEarthquakes
```

## 5️⃣ Test Et

Token ile test:
```bash
curl "https://us-central1-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes?token=BURAYA_TOKEN"
```

Token olmadan (403 hatası beklenir):
```bash
curl "https://us-central1-earthquake-hub-26cda.cloudfunctions.net/cleanupAllOldEarthquakes"
```

## 🔄 Token'ı Değiştirme

Eğer token sızdırıldıysa veya değiştirmek isterseniz:

1. Yeni token oluştur (yukarıdaki adım 1)
2. Firebase'e kaydet (adım 2)
3. Deploy et (adım 4)
4. Eski token artık çalışmayacak

## 📝 Alternatif: Daha Güçlü Token

Eğer daha uzun token isterseniz (128 karakter):

```powershell
-join ((48..57) + (65..90) + (97..122) | Get-Random -Count 128 | ForEach-Object {[char]$_})
```

## ✅ Kontrol

Token'ın doğru ayarlandığını kontrol et:

```bash
cd functions
firebase functions:config:get
```

Çıktıda `admin.secret_token` görünmeli (değeri gizli olacak).

