-- 018_fix_negotiation_user_fk
-- Referensi user di negosiasi ikut terhapus jika user dihapus.
ALTER TABLE negotiations DROP CONSTRAINT IF EXISTS negotiations_initiated_by_fkey;
ALTER TABLE negotiations ADD CONSTRAINT negotiations_initiated_by_fkey
  FOREIGN KEY (initiated_by) REFERENCES users(id) ON DELETE CASCADE;
ALTER TABLE negotiation_offers DROP CONSTRAINT IF EXISTS negotiation_offers_offered_by_fkey;
ALTER TABLE negotiation_offers ADD CONSTRAINT negotiation_offers_offered_by_fkey
  FOREIGN KEY (offered_by) REFERENCES users(id) ON DELETE CASCADE;
