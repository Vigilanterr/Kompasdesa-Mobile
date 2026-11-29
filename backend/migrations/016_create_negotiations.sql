-- 016_create_negotiations
-- Negosiasi harga/jumlah. Semua penawaran disimpan sebagai histori.
CREATE TABLE IF NOT EXISTS negotiations (
  id BIGSERIAL PRIMARY KEY,
  buyer_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  farmer_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  product_id BIGINT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  room_id BIGINT NOT NULL REFERENCES chat_rooms(id) ON DELETE CASCADE,
  status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'accepted', 'rejected', 'cancelled')),
  current_offer_id BIGINT,
  accepted_offer_id BIGINT,
  initiated_by BIGINT NOT NULL REFERENCES users(id),
  accepted_at TIMESTAMPTZ,
  added_to_cart_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS negotiation_offers (
  id BIGSERIAL PRIMARY KEY,
  negotiation_id BIGINT NOT NULL REFERENCES negotiations(id) ON DELETE CASCADE,
  offered_by BIGINT NOT NULL REFERENCES users(id),
  price NUMERIC(12,2) NOT NULL CHECK (price > 0),
  quantity NUMERIC(12,3) NOT NULL CHECK (quantity > 0),
  message TEXT,
  status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'accepted', 'rejected', 'superseded')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'negotiations_current_offer_id_fkey') THEN
    ALTER TABLE negotiations ADD CONSTRAINT negotiations_current_offer_id_fkey
      FOREIGN KEY (current_offer_id) REFERENCES negotiation_offers(id) ON DELETE SET NULL;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'negotiations_accepted_offer_id_fkey') THEN
    ALTER TABLE negotiations ADD CONSTRAINT negotiations_accepted_offer_id_fkey
      FOREIGN KEY (accepted_offer_id) REFERENCES negotiation_offers(id) ON DELETE SET NULL;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chat_messages_negotiation_id_fkey') THEN
    ALTER TABLE chat_messages ADD CONSTRAINT chat_messages_negotiation_id_fkey
      FOREIGN KEY (negotiation_id) REFERENCES negotiations(id) ON DELETE SET NULL;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_negotiations_buyer ON negotiations (buyer_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_negotiations_farmer ON negotiations (farmer_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_negotiations_room ON negotiations (room_id);
CREATE INDEX IF NOT EXISTS idx_negotiation_offers_history ON negotiation_offers (negotiation_id, id DESC);
CREATE INDEX IF NOT EXISTS idx_negotiation_offers_pending ON negotiation_offers (negotiation_id)
  WHERE status = 'pending';
