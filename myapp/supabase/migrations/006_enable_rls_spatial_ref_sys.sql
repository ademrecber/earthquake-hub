-- Supabase Migration: Enable RLS for spatial_ref_sys table
-- PostGIS extension'ı tarafından oluşturulan sistem tablosu için RLS etkinleştir
-- 
-- ÖNEMLİ: Bu migration'ı çalıştırmak için SERVICE ROLE KEY kullanmanız gerekir!
-- Normal anon key ile çalışmaz çünkü spatial_ref_sys tablosunun sahibi değilsiniz.
--
-- Alternatif: Supabase Dashboard > SQL Editor > Service Role Key ile çalıştırın
-- Veya: Supabase Dashboard > Database > Tables > spatial_ref_sys > Enable RLS

-- spatial_ref_sys tablosu için RLS etkinleştir
ALTER TABLE IF EXISTS public.spatial_ref_sys ENABLE ROW LEVEL SECURITY;

-- Policy: Herkes okuyabilir (sadece SELECT - yazma yok)
-- Bu tablo PostGIS'in coğrafi referans sistemleri hakkında bilgi içerir
-- Sadece okuma amaçlı kullanılır, güvenlik riski yok
DROP POLICY IF EXISTS "Public read access for spatial_ref_sys" ON public.spatial_ref_sys;

CREATE POLICY "Public read access for spatial_ref_sys" ON public.spatial_ref_sys
  FOR SELECT USING (true);

-- Not: spatial_ref_sys tablosu PostGIS extension'ı tarafından oluşturulur
-- Bu tablo sadece okuma amaçlı kullanılır (coğrafi referans sistemleri bilgisi)
-- Yazma işlemleri yapılmaz, bu yüzden sadece SELECT policy'si yeterli
--
-- GÜVENLİK NOTU: Bu tablo için RLS etkinleştirmek zorunlu değildir çünkü:
-- 1. Sadece okuma amaçlı kullanılır
-- 2. İçeriği statik ve güvenli (coğrafi referans sistemleri bilgisi)
-- 3. Yazma işlemi yapılmaz
-- Ancak Supabase güvenlik taraması bu uyarıyı verir, bu yüzden RLS etkinleştiriyoruz.
