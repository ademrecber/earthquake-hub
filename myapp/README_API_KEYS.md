# 🔐 API Key Güvenlik Rehberi

## ⚠️ ÖNEMLİ GÜVENLİK NOTLARI

### Google Maps API Key'leri

API key'ler **client-side** olduğu için APK/IPA içinde görünebilir. Bu **normal ve beklenen** bir durumdur.

**Güvenlik için kritik:**
1. ✅ **Key Restrictions kullanın** (Google Cloud Console'da)
2. ✅ **Application Restrictions:** Android apps / iOS apps
3. ✅ **API Restrictions:** Sadece gerekli API'leri seçin
4. ✅ Key'leri **asla commit etmeyin** (local.properties, .env)

---

## 📁 Dosya Yapısı

### Android
```
android/
  local.properties          # API key burada (gitignore'da)
  local.properties.example  # Template dosya
```

### iOS
```
ios/Runner/
  Info.plist                # Placeholder: $(GOOGLE_MAPS_API_KEY)
  AppDelegate.swift         # Environment variable'dan okuyor
```

### Web
```
web/
  index.html                # Placeholder: GOOGLE_MAPS_API_KEY_PLACEHOLDER
```

### Flutter
```
.env                        # Google Places API key (gitignore'da)
lib/core/config/api_config.dart  # .env'den okuyor
```

---

## 🚀 Kurulum

### 1. Android

**local.properties dosyası oluşturun:**
```properties
sdk.dir=C:\\Users\\YOUR_USERNAME\\AppData\\Local\\Android\\sdk
flutter.sdk=C:\\flutter\\src\\flutter
flutter.buildMode=debug
flutter.versionName=1.0.1
flutter.versionCode=2

# Google Maps API Key
google.maps.api.key=AIzaSyCxiW5KlTFY4LOA6wv4q2dESKn7yUzusPM
```

**Not:** `local.properties` dosyası `.gitignore`'da olmalı!

### 2. iOS

**Xcode Build Settings'te environment variable ekleyin:**
1. Xcode'da projeyi açın
2. Runner target'ı seçin
3. Build Settings → User-Defined
4. `GOOGLE_MAPS_API_KEY` ekleyin: `AIzaSyCxiW5KlTFY4LOA6wv4q2dESKn7yUzusPM`

**Veya Info.plist'te direkt key:**
- Info.plist'te `$(GOOGLE_MAPS_API_KEY)` placeholder'ı var
- AppDelegate.swift fallback olarak hardcoded key kullanıyor (güvenlik için key restrictions kullanın!)

### 3. Web

**Build script ile replace edin:**
```bash
# build_web.sh
sed -i 's/GOOGLE_MAPS_API_KEY_PLACEHOLDER/YOUR_KEY/g' web/index.html
flutter build web
```

**Veya direkt key kullanın** (web için key restrictions kullanın!)

### 4. Flutter (.env)

**.env dosyası oluşturun:**
```env
GOOGLE_PLACES_API_KEY=AIzaSyCxiW5KlTFY4LOA6wv4q2dESKn7yUzusPM
```

---

## 🔒 Güvenlik Önlemleri

### ✅ Yapılması Gerekenler:

1. **Key Restrictions (KRİTİK!):**
   - Google Cloud Console → APIs & Services → Credentials
   - Her key için:
     - **Application Restrictions:** Android apps / iOS apps
     - **API Restrictions:** Sadece gerekli API'leri seçin

2. **Gitignore:**
   - ✅ `.env` (zaten var)
   - ✅ `android/local.properties` (eklendi)
   - ✅ `android/app/local.properties`

3. **Key Rotation:**
   - Düzenli olarak key'leri yenileyin
   - Eski key'leri disable edin

### ❌ Yapılmaması Gerekenler:

1. ❌ Key'leri **asla commit etmeyin**
2. ❌ Key'leri **public repository'de paylaşmayın**
3. ❌ Key restrictions **olmadan kullanmayın**
4. ❌ Production'da **debug key kullanmayın**

---

## 📝 Mevcut Key'ler

### Universal Maps API Key
```
AIzaSyCxiW5KlTFY4LOA6wv4q2dESKn7yUzusPM
```

**Desteklenen API'ler:**
- Maps SDK for Android
- Maps SDK for iOS
- Maps JavaScript API
- Geocoding API
- Places API
- Places API (New)
- Directions API
- Distance Matrix API
- ve 23 API daha...

**Restrictions:**
- Application: None (tüm platformlar)
- API: 31 API seçili

---

## 🛠️ Sorun Giderme

### Android: "Google Maps API Key bulunamadı!"
- `android/local.properties` dosyasını kontrol edin
- `google.maps.api.key=YOUR_KEY` satırının olduğundan emin olun

### iOS: Harita açılmıyor
- Xcode Build Settings'te `GOOGLE_MAPS_API_KEY` environment variable'ını kontrol edin
- Veya Info.plist'te direkt key kullanın

### Web: Harita açılmıyor
- `index.html`'de placeholder'ı key ile değiştirin
- Veya build script kullanın

---

## 📚 Kaynaklar

- [Google Maps API Key Restrictions](https://developers.google.com/maps/api-security-best-practices)
- [Flutter Environment Variables](https://docs.flutter.dev/deployment/environment-variables)

