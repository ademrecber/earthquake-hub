-- SOS Başlatma Fonksiyonu (Atomic Transaction)
-- Bu fonksiyon, kullanıcının eski aktif çağrılarını iptal eder ve yenisini tek seferde oluşturur.
-- Hata ihtimalini SIFIRA indirir.

CREATE OR REPLACE FUNCTION start_new_sos_call(
  p_user_id TEXT,
  p_user_name TEXT,
  p_phone TEXT,
  p_message TEXT,
  p_latitude DOUBLE PRECISION,
  p_longitude DOUBLE PRECISION,
  p_is_premium BOOLEAN DEFAULT FALSE
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER -- RLS'i bypass ederek işlemleri garantiye alır
AS $$
DECLARE
  v_new_call_id UUID;
  v_result JSONB;
BEGIN
  -- 1. ADIM: Bu kullanıcının mevcut tüm aktif veya yardım bekleyen çağrılarını 'cancelled' yap
  UPDATE sos_calls
  SET 
    status = 'cancelled',
    updated_at = NOW()
  WHERE 
    user_id = p_user_id 
    AND status IN ('active', 'helpComing');

  -- 2. ADIM: Yeni SOS çağrısını oluştur
  INSERT INTO sos_calls (
    user_id,
    user_name,
    phone,
    message,
    latitude,
    longitude,
    location, -- PostGIS noktası
    status,
    is_premium,
    created_at,
    updated_at
  )
  VALUES (
    p_user_id,
    p_user_name,
    p_phone,
    p_message,
    p_latitude,
    p_longitude,
    ST_SetSRID(ST_MakePoint(p_longitude, p_latitude), 4326)::geography,
    'active',
    p_is_premium,
    NOW(),
    NOW()
  )
  RETURNING id INTO v_new_call_id;

  -- 3. ADIM: Oluşturulan kaydı döndür
  SELECT to_jsonb(s.*) INTO v_result
  FROM sos_calls s
  WHERE s.id = v_new_call_id;

  RETURN v_result;
END;
$$;

