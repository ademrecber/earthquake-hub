-- Supabase Migration: Group System Schema
-- Grup sistemi için tablolar (aile grupları, üyeler, davetler, güvenlik durumu)

-- Family Groups tablosu
CREATE TABLE IF NOT EXISTS family_groups (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  admin_id TEXT NOT NULL,
  is_active BOOLEAN DEFAULT true,
  is_archived BOOLEAN DEFAULT false,
  settings JSONB DEFAULT '{}'::jsonb, -- GroupSettings
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  archived_at TIMESTAMP WITH TIME ZONE,
  premium_expiry_date TIMESTAMP WITH TIME ZONE
);

-- Group Members tablosu (normalized - many-to-many)
CREATE TABLE IF NOT EXISTS group_members (
  id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
  group_id TEXT NOT NULL REFERENCES family_groups(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL,
  name TEXT NOT NULL,
  email TEXT,
  role TEXT NOT NULL DEFAULT 'member', -- admin, member
  is_active BOOLEAN DEFAULT true,
  safety_status TEXT DEFAULT 'unknown', -- safe, unsafe, unknown
  latitude FLOAT,
  longitude FLOAT,
  address TEXT,
  group_location_id TEXT, -- Multi-location ID
  last_seen TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(group_id, user_id)
);

-- Group Invite Requests tablosu
CREATE TABLE IF NOT EXISTS group_invite_requests (
  id TEXT PRIMARY KEY,
  group_id TEXT NOT NULL REFERENCES family_groups(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL,
  user_name TEXT NOT NULL,
  permissions JSONB DEFAULT '{}'::jsonb, -- GroupJoinPermissions
  status TEXT NOT NULL DEFAULT 'pending', -- pending, approved, rejected
  requested_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  responded_at TIMESTAMP WITH TIME ZONE,
  admin_response TEXT
);

-- Group QR Codes tablosu
CREATE TABLE IF NOT EXISTS group_qr_codes (
  id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
  group_id TEXT NOT NULL REFERENCES family_groups(id) ON DELETE CASCADE,
  group_name TEXT NOT NULL,
  owner_name TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  member_count INTEGER DEFAULT 0,
  security_token TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  expiry_date TIMESTAMP WITH TIME ZONE NOT NULL,
  is_active BOOLEAN DEFAULT true,
  UNIQUE(group_id) -- Her grup için sadece bir aktif QR kod
);

-- Safety Status Records tablosu
CREATE TABLE IF NOT EXISTS safety_status_records (
  id TEXT PRIMARY KEY,
  group_id TEXT NOT NULL REFERENCES family_groups(id) ON DELETE CASCADE,
  member_id TEXT NOT NULL,
  member_name TEXT NOT NULL,
  status TEXT NOT NULL, -- safe, unsafe, unknown
  earthquake_id TEXT,
  latitude FLOAT,
  longitude FLOAT,
  address TEXT,
  reported_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes (performans için)
CREATE INDEX IF NOT EXISTS idx_family_groups_admin_id ON family_groups(admin_id);
CREATE INDEX IF NOT EXISTS idx_family_groups_is_active ON family_groups(is_active) WHERE is_active = true;
CREATE INDEX IF NOT EXISTS idx_family_groups_is_archived ON family_groups(is_archived) WHERE is_archived = false;

CREATE INDEX IF NOT EXISTS idx_group_members_group_id ON group_members(group_id);
CREATE INDEX IF NOT EXISTS idx_group_members_user_id ON group_members(user_id);
CREATE INDEX IF NOT EXISTS idx_group_members_group_user ON group_members(group_id, user_id);

CREATE INDEX IF NOT EXISTS idx_invite_requests_group_id ON group_invite_requests(group_id);
CREATE INDEX IF NOT EXISTS idx_invite_requests_status ON group_invite_requests(status) WHERE status = 'pending';
CREATE INDEX IF NOT EXISTS idx_invite_requests_user_id ON group_invite_requests(user_id);

CREATE INDEX IF NOT EXISTS idx_qr_codes_group_id ON group_qr_codes(group_id);
CREATE INDEX IF NOT EXISTS idx_qr_codes_active ON group_qr_codes(is_active) WHERE is_active = true;
CREATE INDEX IF NOT EXISTS idx_qr_codes_expiry ON group_qr_codes(expiry_date);

CREATE INDEX IF NOT EXISTS idx_safety_records_group_id ON safety_status_records(group_id);
CREATE INDEX IF NOT EXISTS idx_safety_records_member_id ON safety_status_records(member_id);
CREATE INDEX IF NOT EXISTS idx_safety_records_reported_at ON safety_status_records(reported_at DESC);

-- Updated_at trigger
CREATE TRIGGER update_family_groups_updated_at BEFORE UPDATE ON family_groups
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_group_members_updated_at BEFORE UPDATE ON group_members
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- RLS (Row Level Security) - Güvenlik için
ALTER TABLE family_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE group_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE group_invite_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE group_qr_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE safety_status_records ENABLE ROW LEVEL SECURITY;

-- Policy: Service role full access (Edge Functions için)
CREATE POLICY "Service role full access groups" ON family_groups
  FOR ALL USING (true);

CREATE POLICY "Service role full access members" ON group_members
  FOR ALL USING (true);

CREATE POLICY "Service role full access invites" ON group_invite_requests
  FOR ALL USING (true);

CREATE POLICY "Service role full access qr" ON group_qr_codes
  FOR ALL USING (true);

CREATE POLICY "Service role full access safety" ON safety_status_records
  FOR ALL USING (true);

-- Policy: Public read/write (anon key ile - uygulama içinden)
-- NOT: Supabase client kullanıldığında anon key ile çalışır
-- Daha güvenli olması için user_id bazlı policy'ler eklenebilir
CREATE POLICY "Public access groups" ON family_groups
  FOR ALL USING (true);

CREATE POLICY "Public access members" ON group_members
  FOR ALL USING (true);

CREATE POLICY "Public access invites" ON group_invite_requests
  FOR ALL USING (true);

CREATE POLICY "Public access qr" ON group_qr_codes
  FOR ALL USING (true);

CREATE POLICY "Public access safety" ON safety_status_records
  FOR ALL USING (true);

