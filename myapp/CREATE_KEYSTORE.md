# Keystore Oluşturma

## Adım 1: Keystore Oluşturun

Terminal'de (PowerShell veya CMD) şu komutu çalıştırın:

```bash
cd android
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

## Sorulara Cevaplar:

1. **Keystore şifresi**: `android` (veya istediğiniz şifre)
2. **Şifreyi tekrar girin**: Aynı şifre
3. **Adınız ve soyadınız**: İstediğiniz isim
4. **Organizasyon birimi**: İstediğiniz (örn: Development)
5. **Organizasyon**: İstediğiniz (örn: Your Company)
6. **Şehir**: İstediğiniz şehir
7. **Eyalet**: İstediğiniz eyalet
8. **Ülke kodu**: TR (veya istediğiniz)
9. **Onay**: `yes`

## Önemli:

- Keystore şifresini ve key.properties dosyasındaki şifreleri aynı yapın
- Keystore dosyasını (`upload-keystore.jks`) güvenli bir yerde saklayın
- Bu dosyayı kaybederseniz, uygulamanızı güncelleyemezsiniz!

## Adım 2: key.properties Güncelleme

Eğer farklı şifre kullandıysanız, `android/key.properties` dosyasını güncelleyin:

```
storePassword=YOUR_PASSWORD
keyPassword=YOUR_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

## Adım 3: AAB Oluşturun

```bash
cd ..
flutter build appbundle --release
```

