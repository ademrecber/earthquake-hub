-- PostGIS Function: Yarıçap içindeki kullanıcıları bul
-- Bu fonksiyon Supabase Edge Function'dan çağrılacak

CREATE OR REPLACE FUNCTION get_users_in_radius(
  quake_lat FLOAT,
  quake_lng FLOAT,
  radius_km FLOAT,
  min_magnitude FLOAT,
  data_source TEXT
)
RETURNS TABLE (
  fcm_token TEXT,
  user_min_magnitude FLOAT,
  max_distance_km FLOAT,
  location GEOGRAPHY,
  criteria JSONB
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    u.fcm_token,
    u.min_magnitude AS user_min_magnitude,
    u.max_distance_km,
    u.location,
    u.criteria
  FROM users u
  WHERE 
    u.is_active = true
    AND u.data_source = get_users_in_radius.data_source
    AND u.min_magnitude <= get_users_in_radius.min_magnitude
    AND u.location IS NOT NULL
    AND ST_DWithin(
      u.location,
      ST_SetSRID(ST_MakePoint(quake_lng, quake_lat), 4326)::geography,
      radius_km * 1000  -- km'yi metreye çevir
    );
END;
$$ LANGUAGE plpgsql;

-- Function comment
COMMENT ON FUNCTION get_users_in_radius IS 'PostGIS ile yarıçap içindeki aktif kullanıcıları bulur. Çok hızlı (milisaniyeler içinde).';

