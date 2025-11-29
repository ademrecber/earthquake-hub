# Authentication Setup Guide

## 🔐 Google Sign-In (Android)

### Gereklilikler:

1. **Firebase Console'da Authentication ayarları:**
   - Firebase Console → Authentication → Sign-in method
   - Google Sign-In'i etkinleştir
   - Support email ekle

2. **Google Cloud Console'da OAuth Client ID:**
   - Google Cloud Console → APIs & Services → Credentials
   - OAuth 2.0 Client ID oluştur
   - Application type: Android
   - Package name: `com.earthquakehub.app`
   - SHA-1 fingerprint ekle (aşağıda nasıl alınacağı)

3. **SHA-1 Fingerprint alma:**
   ```bash
   # Debug keystore için:
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   
   # Release keystore için:
   keytool -list -v -keystore your-release-key.keystore -alias your-key-alias
   ```

4. **google-services.json:**
   - Firebase Console → Project Settings → Your apps
   - Android app için `google-services.json` indir
   - `android/app/google-services.json` konumuna koy

5. **build.gradle ayarları:**
   - `android/app/build.gradle` dosyasında `google-services` plugin eklendi ✅
   - `android/build.gradle` dosyasında `google-services` classpath eklendi ✅

### Test:
- Emülatörde Google Play Services güncel olmalı
- Gerçek cihazda Google hesabı eklenmiş olmalı

---

## 🍎 Apple Sign-In (iOS)

### Gereklilikler:

1. **Apple Developer Hesabı:**
   - Apple Developer Program üyeliği gerekli (yıllık $99)
   - App ID oluşturulmalı

2. **Xcode'da Capability ekleme:**
   - Xcode → Project → Signing & Capabilities
   - "+ Capability" → "Sign in with Apple" ekle

3. **Info.plist ayarları:**
   - `ios/Runner/Info.plist` dosyasına eklenmeli:
   ```xml
   <key>CFBundleURLTypes</key>
   <array>
       <dict>
           <key>CFBundleURLSchemes</key>
           <array>
               <string>com.earthquakehub.app</string>
           </array>
       </dict>
   </array>
   ```

4. **Firebase Console'da Apple Sign-In:**
   - Firebase Console → Authentication → Sign-in method
   - Apple Sign-In'i etkinleştir
   - OAuth redirect URL ekle

5. **Apple Developer Console'da Service ID:**
   - Apple Developer → Certificates, Identifiers & Profiles
   - Identifiers → Services IDs
   - Yeni Service ID oluştur
   - Sign in with Apple'ı etkinleştir
   - Return URLs ekle: `https://YOUR_PROJECT_ID.firebaseapp.com/__/auth/handler`

6. **Entitlements dosyası:**
   - `ios/Runner/Runner.entitlements` dosyası oluştur:
   ```xml
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
       <key>com.apple.developer.applesignin</key>
       <array>
           <string>Default</string>
       </array>
   </dict>
   </plist>
   ```

### Test:
- Gerçek iOS cihazda test edilmeli (Simulator'da çalışmaz)
- Apple Developer hesabı gerekli

---

## 📋 Özet

### Google Sign-In:
- ✅ Firebase Authentication'da Google etkin
- ✅ Google Cloud Console'da OAuth Client ID
- ✅ SHA-1 fingerprint ekli
- ✅ google-services.json dosyası mevcut
- ✅ build.gradle ayarları yapıldı

### Apple Sign-In:
- ⚠️ Apple Developer hesabı gerekli ($99/yıl)
- ⚠️ Xcode'da Capability eklenmeli
- ⚠️ Info.plist ayarları yapılmalı
- ⚠️ Firebase'de Apple Sign-In etkin
- ⚠️ Apple Developer Console'da Service ID oluşturulmalı
- ⚠️ Entitlements dosyası oluşturulmalı

---

## 🚀 Hızlı Başlangıç

### Android (Google Sign-In):
1. Firebase Console → Authentication → Google'ı etkinleştir
2. SHA-1 fingerprint al ve Google Cloud Console'a ekle
3. google-services.json'ı indir ve projeye ekle
4. Uygulamayı çalıştır

### iOS (Apple Sign-In):
1. Apple Developer hesabı al ($99/yıl)
2. Xcode'da Sign in with Apple capability ekle
3. Firebase Console → Authentication → Apple'ı etkinleştir
4. Apple Developer Console'da Service ID oluştur
5. Entitlements dosyası oluştur
6. Gerçek iOS cihazda test et

---

## ⚠️ Önemli Notlar

- **Emülatörde:** Google Sign-In çalışır, Apple Sign-In çalışmaz
- **Gerçek cihazda:** Her ikisi de çalışır
- **Premium satın alma:** Google Play Console / App Store Connect'te ürünler tanımlı olmalı
- **Test:** Emülatörde premium satın alma test edilemez, gerçek cihaz gerekli

