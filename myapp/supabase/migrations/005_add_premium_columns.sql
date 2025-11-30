-- Supabase Migration: Add Premium Columns to Users Table
-- Bu migration Supabase projesinde çalıştırılmalı

-- users tablosuna premium kolonlarını ekle
ALTER TABLE users 
ADD COLUMN IF NOT EXISTS is_premium BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS premium_updated_at TIMESTAMP WITH TIME ZONE;

-- Premium users index (filtreleme için)
CREATE INDEX IF NOT EXISTS idx_users_is_premium ON users(is_premium) WHERE is_premium = true;

