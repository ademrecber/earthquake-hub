# Google Maps API Key Düzeltme Rehberi

## Sorun
Fiziksel cihazda harita yüklenmiyor, emülatörde çalışıyor.

## Sebep
Google Maps API Key'in SHA-1 parmak izi Google Cloud Console'da kayıtlı değil.

## Çözüm

### 1. Fiziksel Cihazın SHA-1 Parmak İzini Al

**Windows PowerShell'de:**
```powershell
cd android
.\gradlew signingReport
```

Veya direkt keystore'dan:
```powershell
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

**Release keystore için (production):**
```powershell
keytool -list -v -keystore "path\to\your\release.keystore" -alias your-key-alias
```

### 2. Google Cloud Console'da API Key'e Ekle

1. [Google Cloud Console](https://console.cloud.google.com/) → API & Services → Credentials
2. API Key'i bul: `AIzaSyB7VuMyqhrF9wSHbBnJTvViSFyASJQ-asw`
3. "Application restrictions" → "Android apps"
4. "Add an item" → SHA-1 ve Package name ekle:
   ```
   SHA-1: C2:E4:15:A6:26:0E:4F:C2:B4:00:00:07:29:90:F7:29:01:7C:CB:20
   Package: com.earthquakehub.app
   ```
5. "Save" butonuna tıkla

### 3. Maps SDK for Android'i Aktifleştir

1. Google Cloud Console → APIs & Services → Library
2. "Maps SDK for Android" araması yap
3. "Enable" butonuna tıkla

### 4. Uygulamayı Yeniden Derle

```powershell
flutter clean
flutter pub get
flutter run
```

## Notlar

- **Emülatör SHA-1:** Farklı bir SHA-1 kullanır, bu yüzden emülatörde çalışıyor
- **Release Build:** Production için release keystore'un SHA-1'ini de eklemelisin
- **API Key Kısıtlamaları:** Her SHA-1 için ayrı satır ekle

## Test

Harita açıldığında loglarda şunu görmelisin:
```
I/Google Android Maps SDK: Maps SDK initialized successfully
```

Hata varsa:
```
E/Google Android Maps SDK: Authorization failure
```

