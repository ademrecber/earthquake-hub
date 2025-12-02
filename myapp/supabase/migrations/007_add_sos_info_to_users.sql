-- Supabase Migration: Add SOS info to users
-- Premium kullanıcıların SOS bilgilerini saklamak için

ALTER TABLE users ADD COLUMN IF NOT EXISTS sos_name TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS sos_phone TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS sos_notes TEXT;

-- Policy update: Users can update their own info
-- (Eğer önceki policy yeterli değilse)
CREATE POLICY "Users can update their own sos info" ON users
  FOR UPDATE USING (auth.uid() = id);

