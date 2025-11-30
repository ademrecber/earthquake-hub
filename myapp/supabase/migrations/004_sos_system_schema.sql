-- Supabase Migration: SOS System Schema
-- Bu migration Supabase projesinde çalıştırılmalı

-- sos_calls tablosu
CREATE TABLE IF NOT EXISTS sos_calls (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id TEXT NOT NULL, -- Anonymous veya authenticated user ID
  user_name TEXT NOT NULL,
  phone TEXT NOT NULL,
  message TEXT,
  location GEOGRAPHY(POINT, 4326) NOT NULL, -- PostGIS ile konum saklama
  latitude DOUBLE PRECISION NOT NULL, -- Query için ayrı saklanıyor
  longitude DOUBLE PRECISION NOT NULL, -- Query için ayrı saklanıyor
  status TEXT NOT NULL DEFAULT 'active', -- active, helpComing, completed, cancelled
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  help_accepted_by TEXT[] DEFAULT '{}'::text[], -- Yardım edenler (array)
  help_confirmed_by TEXT[] DEFAULT '{}'::text[], -- Yardımı onaylayanlar (array)
  is_premium BOOLEAN DEFAULT false,
  expires_at TIMESTAMP WITH TIME ZONE -- 2 saat sonra otomatik sonlandırma
);

-- Index'ler
CREATE INDEX IF NOT EXISTS idx_sos_calls_user_id ON sos_calls(user_id);
CREATE INDEX IF NOT EXISTS idx_sos_calls_status ON sos_calls(status);
CREATE INDEX IF NOT EXISTS idx_sos_calls_created_at ON sos_calls(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_sos_calls_location ON sos_calls USING GIST(location); -- PostGIS spatial index
CREATE INDEX IF NOT EXISTS idx_sos_calls_expires_at ON sos_calls(expires_at) WHERE expires_at IS NOT NULL;

-- updated_at trigger
CREATE OR REPLACE FUNCTION update_sos_calls_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_sos_calls_updated_at
  BEFORE UPDATE ON sos_calls
  FOR EACH ROW
  EXECUTE FUNCTION update_sos_calls_updated_at();

-- RLS (Row Level Security) - Güvenlik için
ALTER TABLE sos_calls ENABLE ROW LEVEL SECURITY;

-- Policies for sos_calls
-- Herkes aktif SOS çağrılarını görebilir (yakındaki yardım için)
CREATE POLICY "Anyone can view active SOS calls" ON sos_calls
  FOR SELECT USING (status = 'active' OR status = 'helpComing');

-- Kullanıcılar kendi SOS çağrılarını görebilir
CREATE POLICY "Users can view their own SOS calls" ON sos_calls
  FOR SELECT USING (auth.uid()::text = user_id OR user_id LIKE 'anonymous_%');

-- Kullanıcılar kendi SOS çağrılarını oluşturabilir
CREATE POLICY "Users can create SOS calls" ON sos_calls
  FOR INSERT WITH CHECK (true); -- Anonymous kullanıcılar da SOS gönderebilir

-- Kullanıcılar kendi SOS çağrılarını güncelleyebilir
CREATE POLICY "Users can update their own SOS calls" ON sos_calls
  FOR UPDATE USING (auth.uid()::text = user_id OR user_id LIKE 'anonymous_%');

-- Herkes yardım kabul edebilir (helpAcceptedBy array'ine ekleme)
CREATE POLICY "Anyone can accept help" ON sos_calls
  FOR UPDATE USING (status = 'active' OR status = 'helpComing');

-- Herkes yardımı onaylayabilir (helpConfirmedBy array'ine ekleme)
CREATE POLICY "Anyone can confirm help" ON sos_calls
  FOR UPDATE USING (status = 'active' OR status = 'helpComing');

-- Kullanıcılar kendi SOS çağrılarını silebilir
CREATE POLICY "Users can delete their own SOS calls" ON sos_calls
  FOR DELETE USING (auth.uid()::text = user_id OR user_id LIKE 'anonymous_%');

-- PostGIS function: Yakındaki aktif SOS çağrılarını bul
CREATE OR REPLACE FUNCTION get_nearby_active_sos_calls(
  user_latitude DOUBLE PRECISION,
  user_longitude DOUBLE PRECISION,
  radius_km DOUBLE PRECISION
)
RETURNS TABLE (
  id UUID,
  user_id TEXT,
  user_name TEXT,
  phone TEXT,
  message TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  status TEXT,
  created_at TIMESTAMP WITH TIME ZONE,
  updated_at TIMESTAMP WITH TIME ZONE,
  help_accepted_by TEXT[],
  help_confirmed_by TEXT[],
  is_premium BOOLEAN,
  expires_at TIMESTAMP WITH TIME ZONE,
  distance_km DOUBLE PRECISION
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    sc.id,
    sc.user_id,
    sc.user_name,
    sc.phone,
    sc.message,
    sc.latitude,
    sc.longitude,
    sc.status,
    sc.created_at,
    sc.updated_at,
    sc.help_accepted_by,
    sc.help_confirmed_by,
    sc.is_premium,
    sc.expires_at,
    ST_Distance(
      sc.location,
      ST_SetSRID(ST_MakePoint(user_longitude, user_latitude), 4326)::geography
    ) / 1000.0 AS distance_km
  FROM sos_calls sc
  WHERE sc.status IN ('active', 'helpComing')
    AND ST_DWithin(
      sc.location,
      ST_SetSRID(ST_MakePoint(user_longitude, user_latitude), 4326)::geography,
      radius_km * 1000.0 -- km'yi metreye çevir
    )
  ORDER BY distance_km ASC;
END;
$$ LANGUAGE plpgsql;

