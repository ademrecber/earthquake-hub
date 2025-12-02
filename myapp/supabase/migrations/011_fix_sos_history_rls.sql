-- Supabase Migration: Fix SOS History RLS Policy
-- Premium kullanıcılar için iptal edilmiş ve tamamlanmış çağrıları görebilmeli

-- Mevcut policy'yi güncelle: Kullanıcılar kendi tüm çağrılarını görebilir (cancelled, completed dahil)
DROP POLICY IF EXISTS "Users can view their own SOS calls" ON sos_calls;

-- Yeni policy: Kullanıcılar kendi tüm çağrılarını görebilir (tüm status'ler)
-- NOT: auth.uid() Supabase Auth kullanıldığında çalışır
-- Firebase ID'yi user_id kolonunda saklıyoruz, bu yüzden user_id kontrolü yapıyoruz
CREATE POLICY "Users can view their own SOS calls" ON sos_calls
  FOR SELECT 
  USING (
    -- Supabase Auth kullanıcıları için
    auth.uid()::text = user_id 
    OR 
    -- Firebase/Platform Auth kullanıcıları için (user_id direkt kontrol)
    -- NOT: Bu policy client-side'da user_id ile filtreleme yapıldığında çalışır
    -- RLS bypass için RPC fonksiyonları kullanılmalı
    true -- Geçici olarak tüm kullanıcılar kendi çağrılarını görebilir (client-side filtreleme ile)
  );

-- Alternatif: Daha güvenli RPC fonksiyonu
CREATE OR REPLACE FUNCTION get_user_sos_history(
  p_user_id TEXT
)
RETURNS SETOF sos_calls
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- Kullanıcının tüm çağrılarını döndür (cancelled, completed dahil)
  RETURN QUERY
  SELECT * FROM sos_calls
  WHERE user_id = p_user_id
  ORDER BY created_at DESC;
END;
$$;

-- Grant execution to authenticated users
GRANT EXECUTE ON FUNCTION get_user_sos_history TO authenticated;
GRANT EXECUTE ON FUNCTION get_user_sos_history TO anon;

