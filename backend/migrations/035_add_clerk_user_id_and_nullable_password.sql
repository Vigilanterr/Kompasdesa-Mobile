-- 035_add_clerk_user_id_and_nullable_password
-- Google/Clerk auth: link Clerk identity to existing users; Google accounts have no local password.
ALTER TABLE users ADD COLUMN IF NOT EXISTS clerk_user_id TEXT;
ALTER TABLE users ALTER COLUMN password DROP NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS users_clerk_user_id_unique
  ON users (clerk_user_id)
  WHERE clerk_user_id IS NOT NULL;
