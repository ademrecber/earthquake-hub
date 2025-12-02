# SOS Modülü Optimizasyonu ve Senaryo Yönetimi

## Yapılan İyileştirmeler

### 1. Merkezi SOS Servisi
- **Dosya**: `lib/features/sos/data/services/central_sos_service.dart`
- **Amaç**: Tüm SOS işlemlerini merkezi bir yerden yönetmek
- **Özellikler**:
  - Free ve Premium ayrımı
  - Aktif SOS kontrolü ve otomatik iptal
  - Günlük limit kontrolü
  - Senaryo yönetimi

### 2. SosService Optimizasyonu
- **Dosya**: `lib/features/sos/data/services/sos_service.dart`
- **Değişiklikler**:
  - Aktif SOS varsa otomatik iptal edilir
  - Premium: İptal edilen çağrılar geçmişe kaydedilir
  - Free: İptal edilen çağrılar silinir
  - Günlük limit kontrolü optimize edildi

### 3. İptal Sonrası Geçmişe Kaydetme
- **Sorun**: Premium kullanıcılar için iptal edilen çağrılar geçmişe kaydedilmiyordu
- **Çözüm**:
  - `cancelSosCall` metodu Premium kullanıcılar için status'u `cancelled` yapıyor
  - `getUserSosHistory` metodu cancelled ve completed çağrıları getiriyor
  - RLS policy güncellendi (`011_fix_sos_history_rls.sql`)
  - RPC fonksiyonu eklendi: `get_user_sos_history`

### 4. Sürekli Yeniden Yükleme Sorunu
- **Sorun**: İptal sonrası sürekli `LoadNearbySosCalls` tetikleniyordu
- **Çözüm**: `_hasLoadedNearbyAfterCancel` flag'i eklendi
- **Dosya**: `lib/features/sos/presentation/widgets/sos_active_tab.dart`

## Senaryo Yönetimi

### Senaryo 1: Free Kullanıcı + Aktif SOS Yok + Günlük Limit Yok
- **Durum**: ✅ SOS gönderilir
- **İşlem**: Yeni SOS oluşturulur, Supabase'e kaydedilir

### Senaryo 2: Free Kullanıcı + Aktif SOS Var
- **Durum**: ✅ Eski SOS iptal edilir, yeni gönderilir
- **İşlem**: 
  - Eski SOS silinir (geçmişe kaydedilmez)
  - Yeni SOS oluşturulur

### Senaryo 3: Free Kullanıcı + Günlük Limit Dolmuş
- **Durum**: ❌ Hata
- **Mesaj**: "Günlük SOS hakkınızı kullandınız. Premium'a yükseltin."

### Senaryo 4: Premium Kullanıcı + Aktif SOS Yok
- **Durum**: ✅ SOS gönderilir
- **İşlem**: Yeni SOS oluşturulur, geçmişe kaydedilir

### Senaryo 5: Premium Kullanıcı + Aktif SOS Var
- **Durum**: ✅ Eski SOS iptal edilir (geçmişe kaydedilir), yeni gönderilir
- **İşlem**:
  - Eski SOS status'u `cancelled` yapılır (geçmişe kaydedilir)
  - Yeni SOS oluşturulur

### Senaryo 6: Deprem Alert'ten "Yardım Lazım" Butonu
- **Durum**: ✅ Otomatik SOS gönderilir
- **İşlem**:
  - Widget açılmadan direkt SOS gönderilir
  - Aktif SOS varsa otomatik iptal edilir
  - Günlük limit kontrolü yapılır

### Senaryo 7: Deprem Alert'ten "Güvendeyim" Butonu
- **Durum**: ✅ Grup durumu güncellenir
- **İşlem**:
  - Sadece grup kriterlerine uyan gruplar için durum güncellenir
  - Kriterlere uymayan gruplar atlanır

## Free vs Premium Ayrımı

### Free Kullanıcılar
- **Günlük Limit**: 1 SOS/gün
- **Geçmiş**: Yok (iptal edilen çağrılar silinir)
- **Konum Güncelleme**: Yok (maliyet)
- **Süre**: 1 saat

### Premium Kullanıcılar
- **Günlük Limit**: Sınırsız
- **Geçmiş**: Var (iptal edilen ve tamamlanan çağrılar kaydedilir)
- **Konum Güncelleme**: Var (3 dakikada bir)
- **Süre**: 24 saat

## Migration Dosyaları

1. **011_fix_sos_history_rls.sql**: RLS policy güncellemesi ve RPC fonksiyonu
   - Premium kullanıcılar için geçmiş çağrıları görebilme
   - `get_user_sos_history` RPC fonksiyonu

## Test Senaryoları

1. **Free Kullanıcı - İlk SOS**: ✅ Başarılı
2. **Free Kullanıcı - İkinci SOS (Aynı Gün)**: ❌ Limit hatası
3. **Premium Kullanıcı - Aktif SOS Var + Yeni SOS**: ✅ Eski iptal, yeni gönder
4. **Premium Kullanıcı - İptal Sonrası Geçmiş**: ✅ Geçmişe kaydedilir
5. **Deprem Alert - Otomatik SOS**: ✅ Widget açılmadan gönderilir

## Performans İyileştirmeleri

1. **Cache Mekanizması**: Grup listesi 5 dakika cache'lenir
2. **Paralel Güncelleme**: Tüm grup güncellemeleri paralel yapılır
3. **Retry Mekanizması**: 3 deneme, exponential backoff
4. **Sürekli Yükleme Önleme**: Flag mekanizması ile tek seferlik yükleme

