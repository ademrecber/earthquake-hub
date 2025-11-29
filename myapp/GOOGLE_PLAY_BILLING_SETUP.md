# Google Play Billing Kurulum Rehberi

Bu rehber, uygulamanızda premium üyelik sistemini Google Play Billing ile çalıştırmak için gereken adımları içerir.

## 📋 Ön Gereksinimler

1. **Google Play Console Hesabı**: Geliştirici hesabınız olmalı (25$ tek seferlik ücret)
2. **Uygulama Paketi**: APK/AAB dosyanız hazır olmalı
3. **Gerçek Android Cihaz**: Emülatörde test edilemez!

## 🚀 Adım Adım Kurulum

### 1. Google Play Console'da Uygulama Oluşturma

1. [Google Play Console](https://play.google.com/console) adresine gidin
2. **"Uygulama oluştur"** butonuna tıklayın
3. Uygulama adını, varsayılan dil'i ve uygulama türünü seçin
4. **"Uygulama oluştur"** butonuna tıklayın

### 2. Uygulama Bilgilerini Doldurma

1. **Uygulama erişimi** → **"Tüm kullanıcılar"** seçin
2. **Kategori** → Uygulamanızın kategorisini seçin
3. **İçerik derecelendirme** → Formu doldurun
4. **Hedef kitle ve içerik** → Formu doldurun

### 3. Internal Testing Track'e Yükleme

1. Sol menüden **"Yayın"** → **"Test"** → **"Internal testing"** seçin
2. **"Yeni sürüm oluştur"** butonuna tıklayın
3. APK veya AAB dosyanızı yükleyin
4. **"Sürüm notları"** ekleyin
5. **"Kaydet"** butonuna tıklayın
6. **"Test kullanıcıları"** bölümünden test e-postalarınızı ekleyin
7. **"Değişiklikleri gözden geçir"** → **"Yayınla"** butonuna tıklayın

### 4. Premium Ürünlerini Tanımlama

1. Sol menüden **"Monetize"** → **"Products"** → **"Subscriptions"** seçin
2. **"Create subscription"** butonuna tıklayın

#### Aylık Premium Üyelik (`premium_monthly`)

- **Product ID**: `premium_monthly` (TAM OLARAK BU OLMALI!)
- **Name**: "Premium Aylık Üyelik"
- **Description**: "Premium özelliklere aylık erişim"
- **Billing period**: 1 month
- **Price**: İstediğiniz fiyatı belirleyin (örn: 10 TL)
- **Free trial**: İsterseniz ücretsiz deneme ekleyin
- **Grace period**: İptal sonrası premium süresi (örn: 3 gün)
- **Save** butonuna tıklayın

#### Yıllık Premium Üyelik (`premium_yearly`)

- **Product ID**: `premium_yearly` (TAM OLARAK BU OLMALI!)
- **Name**: "Premium Yıllık Üyelik"
- **Description**: "Premium özelliklere yıllık erişim"
- **Billing period**: 1 year
- **Price**: İstediğiniz fiyatı belirleyin (örn: 100 TL)
- **Free trial**: İsterseniz ücretsiz deneme ekleyin
- **Grace period**: İptal sonrası premium süresi (örn: 7 gün)
- **Save** butonuna tıklayın

### 5. Test Hesapları Ekleme

1. Sol menüden **"Settings"** → **"License testing"** seçin
2. **"License testers"** bölümüne test e-postalarınızı ekleyin
3. Bu e-postalar ile giriş yapan kullanıcılar test satın alma yapabilir

### 6. Uygulamayı Test Etme

1. **Gerçek Android cihazınızda** Google Play Store'a giriş yapın
2. Test hesabınızla giriş yapın (License testers listesindeki e-posta)
3. Uygulamayı Internal Testing linkinden indirin
4. Uygulamayı açın ve Premium sayfasına gidin
5. **"Premium Üyeliği Başlat"** butonuna tıklayın
6. Google Play satın alma ekranı açılmalı

## ⚠️ Önemli Notlar

### Product ID'ler Kritik!

Uygulama kodunda şu Product ID'ler kullanılıyor:
- `premium_monthly` → Aylık üyelik
- `premium_yearly` → Yıllık üyelik

**BU ID'LER TAM OLARAK AYNI OLMALI!** Büyük/küçük harf duyarlı!

### Emülatörde Test Edilemez

Google Play Billing **sadece gerçek cihazlarda** çalışır. Emülatörde test edemezsiniz.

### Internal Testing Gerekli

Ürünleri test etmek için uygulamanın en azından **Internal Testing** track'ine yüklenmiş olması gerekir.

### Test Satın Alma

Test hesapları ile yapılan satın alımlar **gerçek para çekmez**. Google Play otomatik olarak test satın alma olarak işaretler.

## 🔍 Sorun Giderme

### "Premium ürünler henüz yüklenmedi" Hatası

**Nedenleri:**
1. Google Play Console'da ürünler tanımlı değil
2. Uygulama Internal Testing'e yüklenmemiş
3. Test hesabı eklenmemiş
4. Yanlış Product ID kullanılmış

**Çözüm:**
1. Google Play Console'da ürünleri kontrol edin
2. Product ID'lerin tam olarak `premium_monthly` ve `premium_yearly` olduğundan emin olun
3. Uygulamayı Internal Testing'e yükleyin
4. Test hesabınızı License testers listesine ekleyin
5. Gerçek cihazda test edin (emülatörde çalışmaz!)

### "Google Play Billing mevcut değil" Hatası

**Nedenleri:**
1. Google Play Services yüklü değil
2. Cihaz Google Play Store ile bağlantı kuramıyor
3. Emülatör kullanılıyor

**Çözüm:**
1. Gerçek Android cihaz kullanın
2. Google Play Services'in güncel olduğundan emin olun
3. İnternet bağlantısını kontrol edin

### Satın Alma Ekranı Açılmıyor

**Nedenleri:**
1. Ürünler yüklenmemiş
2. Test hesabı doğru değil
3. Uygulama Internal Testing'de değil

**Çözüm:**
1. Ürünlerin Google Play Console'da aktif olduğundan emin olun
2. Test hesabınızın License testers listesinde olduğundan emin olun
3. Uygulamanın Internal Testing track'inde olduğundan emin olun

## 📱 Production'a Geçiş

Production'a geçmeden önce:

1. ✅ Tüm testlerin başarılı olduğundan emin olun
2. ✅ Fiyatlandırmayı kontrol edin
3. ✅ Ücretsiz deneme ve grace period ayarlarını kontrol edin
4. ✅ Privacy Policy ve Terms of Service ekleyin
5. ✅ Content rating'i tamamlayın
6. ✅ Store listing'i doldurun

## 🔗 Faydalı Linkler

- [Google Play Billing Documentation](https://developer.android.com/google/play/billing)
- [Google Play Console](https://play.google.com/console)
- [In-App Purchase Testing Guide](https://developer.android.com/google/play/billing/test)

## 💡 İpuçları

1. **Test hesapları**: Her zaman test hesapları ile test edin, gerçek para çekilmez
2. **Product ID değişikliği**: Product ID'leri değiştirmek isterseniz, kodda da değiştirmeniz gerekir
3. **Fiyat değişikliği**: Mevcut kullanıcılar eski fiyattan devam eder
4. **Subscription iptali**: Kullanıcılar Google Play Store'dan iptal edebilir
5. **Restore Purchase**: "Hesabım Var" butonu ile kullanıcılar satın alımlarını geri yükleyebilir

