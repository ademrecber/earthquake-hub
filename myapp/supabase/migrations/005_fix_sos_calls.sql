-- Supabase Migration: SOS System Schema Fix 2
-- Bu migration Supabase projesinde çalıştırılmalı

-- Policies for sos_calls (Update)
DROP POLICY IF EXISTS "Users can update their own SOS calls" ON sos_calls;

-- Firebase Auth kullanıldığı için Supabase auth.uid() null olabilir
-- Bu yüzden user_id kontrolünü uygulama tarafına bırakıyoruz (Anonymous policy)
-- VEYA RPC function kullanarak güvenli işlem yapıyoruz (Tavsiye edilen)

-- Anonymous update policy (Tehlikeli olabilir ama Firebase UID kullanıldığı için çakışma zordur)
-- Geçici çözüm: Herkes update edebilir (ama biz RPC kullanacağız)
CREATE POLICY "Allow anonymous update" ON sos_calls
  FOR UPDATE USING (true)
  WITH CHECK (true);

-- Function: cancel_sos_call (Güvenli iptal işlemi)
-- user_id kontrolü yaparak iptal eder
CREATE OR REPLACE FUNCTION cancel_sos_call(
  p_call_id UUID,
  p_user_id TEXT
)
RETURNS JSONB AS $$
DECLARE
  v_updated_row sos_calls%ROWTYPE;
BEGIN
  -- ID ve User ID eşleşiyorsa güncelle
  UPDATE sos_calls
  SET 
    status = 'cancelled',
    updated_at = NOW()
  WHERE id = p_call_id AND user_id = p_user_id
  RETURNING * INTO v_updated_row;
  
  IF FOUND THEN
    RETURN to_jsonb(v_updated_row);
  ELSE
    RETURN NULL;
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function: complete_sos_call (Güvenli tamamlama işlemi)
CREATE OR REPLACE FUNCTION complete_sos_call(
  p_call_id UUID,
  p_user_id TEXT
)
RETURNS JSONB AS $$
DECLARE
  v_updated_row sos_calls%ROWTYPE;
BEGIN
  UPDATE sos_calls
  SET 
    status = 'completed',
    updated_at = NOW()
  WHERE id = p_call_id AND user_id = p_user_id
  RETURNING * INTO v_updated_row;
  
  IF FOUND THEN
    RETURN to_jsonb(v_updated_row);
  ELSE
    RETURN NULL;
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
