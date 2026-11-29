CREATE TABLE IF NOT EXISTS farmer_profiles (
  user_id BIGINT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  bio TEXT,
  lokasi TEXT,
  village TEXT,
  farming_experience INTEGER CHECK (farming_experience >= 0),
  farm_area NUMERIC(12,2) CHECK (farm_area >= 0),
  farming_method TEXT,
  foto_cover TEXT,
  galeri JSONB NOT NULL DEFAULT '[]'::jsonb,
  verified BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
