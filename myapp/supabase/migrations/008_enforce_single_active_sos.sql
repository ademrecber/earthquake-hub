-- Bir kullanıcının aynı anda sadece BİR TANE 'active' veya 'helpComing' statüsünde kaydı olabilir.
-- Bu, "Hayalet SOS" (iptal edilmesine rağmen kalan) sorununu veritabanı seviyesinde engeller.

-- Önce varolan hatalı/çift kayıtları temizleyelim (en yenisini tutup diğerlerini iptal edelim)
UPDATE sos_calls
SET status = 'cancelled', updated_at = NOW()
WHERE id IN (
  SELECT id FROM (
    SELECT id,
           ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY created_at DESC) as r_num
    FROM sos_calls
    WHERE status IN ('active', 'helpComing')
  ) t
  WHERE t.r_num > 1
);

-- Şimdi Unique Index'i oluşturalım
-- Not: PostgreSQL'de Partial Index kullanarak sadece belirli durumlar için unique olmasını sağlıyoruz.
DROP INDEX IF EXISTS unique_active_sos_per_user;

CREATE UNIQUE INDEX unique_active_sos_per_user 
ON sos_calls (user_id) 
WHERE status IN ('active', 'helpComing');

