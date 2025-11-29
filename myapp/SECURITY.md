# Güvenlik Rehberi

## 🔐 API Key Güvenliği

### Supabase API Key'leri

**ÖNEMLİ**: API key'ler `.env` dosyasında saklanıyor ve **ASLA** Git'e commit edilmemeli!

### Güvenlik Önlemleri

1. ✅ `.env` dosyası `.gitignore`'da (commit edilmeyecek)
2. ✅ `.env.example` dosyası template olarak kullanılıyor (gerçek key'ler yok)
3. ✅ `flutter_dotenv` paketi ile güvenli okuma
4. ✅ Runtime'da environment variable'lardan okuma

### Supabase Key Türleri

#### Anon Key (Public)
- ✅ Browser'da güvenli kullanılabilir
- ✅ Row Level Security (RLS) ile korumalı
- ✅ Sadece public verilere erişim
- ⚠️ **Service Role Key ASLA client-side'a eklenmemeli!**

#### Service Role Key (Private)
- ❌ **ASLA** client-side'a eklenmemeli
- ✅ Sadece server-side (Edge Functions) için
- ✅ Supabase Dashboard → Settings → API → Service Role Key

### Kurulum

1. `.env.example` dosyasını `.env` olarak kopyalayın:
   ```bash
   cp .env.example .env
   ```

2. `.env` dosyasına gerçek değerleri girin:
   ```env
   SUPABASE_URL=https://xxxxx.supabase.co
   SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
   ```

3. `.env` dosyası otomatik olarak `.gitignore`'da (commit edilmeyecek)

### Doğrulama

```bash
# .env dosyasının Git'te olmadığını kontrol et
git status

# .env dosyası listede OLMAMALI
```

### Production Deployment

Production'da environment variable'ları platform'a göre ayarlayın:

#### Android (Gradle)
```gradle
// android/app/build.gradle
android {
    defaultConfig {
        resValue "string", "supabase_url", System.getenv("SUPABASE_URL") ?: ""
        resValue "string", "supabase_anon_key", System.getenv("SUPABASE_ANON_KEY") ?: ""
    }
}
```

#### iOS (Info.plist)
```xml
<!-- ios/Runner/Info.plist -->
<key>SUPABASE_URL</key>
<string>$(SUPABASE_URL)</string>
<key>SUPABASE_ANON_KEY</key>
<string>$(SUPABASE_ANON_KEY)</string>
```

### Güvenlik Checklist

- [ ] `.env` dosyası `.gitignore`'da
- [ ] `.env.example` template olarak kullanılıyor
- [ ] Service Role Key ASLA client-side'da değil
- [ ] RLS (Row Level Security) aktif
- [ ] Production'da environment variable'lar platform'a göre ayarlı
- [ ] API key'ler log'larda görünmüyor

### Sorun Giderme

**Problem**: `.env` dosyası bulunamıyor
**Çözüm**: 
1. `.env.example` dosyasını `.env` olarak kopyalayın
2. `pubspec.yaml`'da `.env` asset olarak tanımlı mı kontrol edin

**Problem**: API key'ler çalışmıyor
**Çözüm**:
1. `.env` dosyasında boşluk/enter karakteri var mı kontrol edin
2. Key'lerin doğru kopyalandığından emin olun
3. Supabase Dashboard'dan key'leri tekrar kopyalayın

