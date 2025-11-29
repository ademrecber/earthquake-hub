-- Supabase Migration: Initial Schema with PostGIS
-- Bu migration Supabase projesinde çalıştırılmalı

-- PostGIS extension'ı aktif et (coğrafi sorgular için)
CREATE EXTENSION IF NOT EXISTS postgis;

-- Users tablosu (alert subscriptions için)
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  fcm_token TEXT UNIQUE NOT NULL,
  location GEOGRAPHY(POINT, 4326), -- PostGIS point (lat, lng)
  min_magnitude FLOAT DEFAULT 3.0,
  max_distance_km FLOAT DEFAULT 100.0,
  is_active BOOLEAN DEFAULT true,
  data_source TEXT DEFAULT 'EMSC', -- EMSC veya USGS
  locations JSONB DEFAULT '[]'::jsonb, -- Multi-location support
  criteria JSONB DEFAULT '{}'::jsonb, -- Alert criteria
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Coğrafi index (kritik! - PostGIS sorguları için)
CREATE INDEX IF NOT EXISTS idx_users_location ON users USING GIST(location);

-- FCM token index (hızlı arama için)
CREATE INDEX IF NOT EXISTS idx_users_fcm_token ON users(fcm_token);

-- Active users index (filtreleme için)
CREATE INDEX IF NOT EXISTS idx_users_is_active ON users(is_active) WHERE is_active = true;

-- Data source index (filtreleme için)
CREATE INDEX IF NOT EXISTS idx_users_data_source ON users(data_source);

-- Earthquakes tablosu (deprem geçmişi için - opsiyonel)
CREATE TABLE IF NOT EXISTS earthquakes (
  id TEXT PRIMARY KEY,
  magnitude FLOAT NOT NULL,
  location GEOGRAPHY(POINT, 4326), -- PostGIS point
  depth FLOAT,
  occurred_at TIMESTAMP WITH TIME ZONE NOT NULL,
  source TEXT NOT NULL, -- EMSC, USGS
  location_name TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Coğrafi index (kritik! - PostGIS sorguları için)
CREATE INDEX IF NOT EXISTS idx_earthquakes_location ON earthquakes USING GIST(location);

-- Time index (tarih bazlı sorgular için)
CREATE INDEX IF NOT EXISTS idx_earthquakes_occurred_at ON earthquakes(occurred_at DESC);

-- Source index (kaynak bazlı sorgular için)
CREATE INDEX IF NOT EXISTS idx_earthquakes_source ON earthquakes(source);

-- Updated_at trigger (otomatik güncelleme)
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- RLS (Row Level Security) - Güvenlik için
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE earthquakes ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only read their own data
CREATE POLICY "Users can read own data" ON users
  FOR SELECT USING (auth.uid()::text = id::text);

-- Policy: Users can update own data
CREATE POLICY "Users can update own data" ON users
  FOR UPDATE USING (auth.uid()::text = id::text);

-- Policy: Public read for earthquakes (herkes okuyabilir)
CREATE POLICY "Public read for earthquakes" ON earthquakes
  FOR SELECT USING (true);

