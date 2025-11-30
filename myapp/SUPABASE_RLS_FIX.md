# Supabase RLS Fix: spatial_ref_sys

## Sorun

Supabase güvenlik taraması `spatial_ref_sys` tablosu için RLS uyarısı veriyor:
> "Table public.spatial_ref_sys is public, but RLS has not been enabled."

## Çözüm Yöntemleri

### Yöntem 1: Service Role Key ile (Önerilen)

1. Supabase Dashboard'a gidin
2. **Settings** > **API** bölümüne gidin
3. **Service Role Key**'i kopyalayın (⚠️ Gizli tutun!)
4. **SQL Editor**'e gidin
5. Sağ üstteki **"Use service role key"** seçeneğini aktif edin
6. `006_enable_rls_spatial_ref_sys.sql` dosyasının içeriğini yapıştırın
7. Çalıştırın

### Yöntem 2: Supabase Dashboard'dan Manuel

1. Supabase Dashboard'a gidin
2. **Database** > **Tables** bölümüne gidin
3. `spatial_ref_sys` tablosunu bulun
4. Tablo ayarlarından **"Enable RLS"** seçeneğini aktif edin
5. **Policies** sekmesine gidin
6. Yeni policy oluşturun:
   - **Policy Name**: `Public read access for spatial_ref_sys`
   - **Allowed Operation**: `SELECT`
   - **Target Roles**: `public`
   - **USING expression**: `true`

### Yöntem 3: Supabase CLI (Eğer kullanıyorsanız)

```bash
# Service role key ile migration çalıştır
supabase db push --db-url "postgresql://postgres:[SERVICE_ROLE_KEY]@[PROJECT_REF].supabase.co:5432/postgres"
```

## Not

Bu uyarı kritik değildir çünkü:
- `spatial_ref_sys` sadece okuma amaçlı kullanılır
- İçeriği statik ve güvenli (coğrafi referans sistemleri bilgisi)
- Yazma işlemi yapılmaz

Ancak Supabase güvenlik taraması bu uyarıyı verir, bu yüzden RLS etkinleştirmek önerilir.

