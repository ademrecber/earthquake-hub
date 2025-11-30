# Supabase Migration Checklist

## ✅ Tamamlanan Migration'lar

1. ✅ **001_initial_schema_fixed.sql** - Users ve Earthquakes tabloları + PostGIS
2. ✅ **002_postgis_function.sql** - get_users_in_radius function
3. ✅ **003_group_system_schema.sql** - Grup sistemi tabloları
4. ✅ **004_sos_system_schema.sql** - SOS sistemi tabloları
5. ✅ **005_add_premium_columns.sql** - Premium kolonları (is_premium, premium_updated_at)
6. ✅ **006_enable_rls_spatial_ref_sys.sql** - spatial_ref_sys tablosu için RLS (GÜVENLİK)

## 📋 Supabase Dashboard'da Çalıştırılacak Migration'lar

### Adım 1: Initial Schema
```sql
-- 001_initial_schema_fixed.sql dosyasının içeriğini çalıştır
```

### Adım 2: PostGIS Function
```sql
-- 002_postgis_function.sql dosyasının içeriğini çalıştır
```

### Adım 3: Group System
```sql
-- 003_group_system_schema.sql dosyasının içeriğini çalıştır
```

### Adım 4: SOS System
```sql
-- 004_sos_system_schema.sql dosyasının içeriğini çalıştır
```

### Adım 5: Premium Columns
```sql
-- 005_add_premium_columns.sql dosyasının içeriğini çalıştır
```

### Adım 6: RLS for spatial_ref_sys (GÜVENLİK)
```sql
-- 006_enable_rls_spatial_ref_sys.sql dosyasının içeriğini çalıştır
-- PostGIS sistem tablosu için RLS etkinleştir (Supabase güvenlik uyarısını düzeltir)
```

## 🔍 Kontrol Listesi

- [ ] Tüm migration'lar çalıştırıldı mı?
- [ ] PostGIS extension aktif mi?
- [ ] RLS policies doğru mu?
- [ ] Index'ler oluşturuldu mu?
- [ ] Edge Function deploy edildi mi? (`process-earthquake`)
- [ ] EMSC Listener Render'da çalışıyor mu?

## ⚠️ Bilinen Sorunlar

1. **PremiumManager**: Artık FCM token kullanıyor (Firebase Auth bağımlılığı yok)
2. **Users tablosu**: `fcm_token` unique key olarak kullanılıyor
3. **Premium sync**: FCM token ile eşleştirme yapılıyor

## 🚀 Sonraki Adımlar

1. Tüm migration'ları Supabase Dashboard'da çalıştır
2. Edge Function'ı deploy et
3. EMSC Listener'ı Render'da başlat
4. Test et!

