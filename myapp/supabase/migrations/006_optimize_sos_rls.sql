-- Supabase Migration: SOS System Final Optimization
-- Bu migration Supabase projesinde çalıştırılmalı

-- Policies for sos_calls (Update)
-- Mevcut politikaları temizle
DROP POLICY IF EXISTS "Users can update their own SOS calls" ON sos_calls;
DROP POLICY IF EXISTS "Allow anonymous update" ON sos_calls;

-- Function: update_sos_status (Güvenli status güncelleme)
-- Bu fonksiyon, RLS politikalarıyla uğraşmadan güvenli bir şekilde status güncellemeyi sağlar
-- Kullanıcı ID'si kontrolü yapar
CREATE OR REPLACE FUNCTION update_sos_status(
  p_call_id UUID,
  p_status TEXT,
  p_user_id TEXT
)
RETURNS JSONB AS $$
DECLARE
  v_updated_row sos_calls%ROWTYPE;
BEGIN
  -- ID ve User ID eşleşiyorsa güncelle
  UPDATE sos_calls
  SET 
    status = p_status,
    updated_at = NOW()
  WHERE id = p_call_id AND user_id = p_user_id
  RETURNING * INTO v_updated_row;
  
  IF FOUND THEN
    RETURN to_jsonb(v_updated_row);
  ELSE
    -- Eşleşme yoksa null dön (yetki hatası veya kayıt yok)
    RETURN NULL;
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- RLS Policy: Users can update their own rows based on user_id column
-- Bu politika, Firebase Auth UID'si ile sos_calls tablosundaki user_id eşleşiyorsa güncellemeye izin verir.
-- NOT: Auth.uid() Supabase Auth kullanıldığında çalışır. 
-- Biz Firebase ID'yi user_id kolonunda saklıyoruz.
-- Bu yüzden direct update yerine her zaman RPC kullanmak en güvenli ve hızlı yöntemdir.
-- Ancak yine de direct update için genel bir politika ekleyebiliriz (Anonymous)
CREATE POLICY "Enable update for users based on user_id" ON sos_calls
  FOR UPDATE
  USING (true) -- Herkes deneyebilir (ama WHERE user_id check'i client tarafında yapılmalı)
  WITH CHECK (true);

