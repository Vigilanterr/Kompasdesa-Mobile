import fs from 'node:fs';
import path from 'node:path';
import pool from '../src/config/db';

// Migrasi 001-014 sudah terpasang di database yang ada; tandai sebagai baseline.
const BASELINE = '014_fix_product_status_enum.sql';

async function main() {
  await pool.query(
    'CREATE TABLE IF NOT EXISTS schema_migrations (filename TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW())'
  );

  const dir = path.join(__dirname, '..', 'migrations');
  const files = fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();

  for (const file of files) {
    const done = await pool.query('SELECT 1 FROM schema_migrations WHERE filename = $1', [file]);
    if (done.rowCount) continue;

    if (file <= BASELINE) {
      await pool.query('INSERT INTO schema_migrations (filename) VALUES ($1)', [file]);
      continue;
    }

    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      await client.query(fs.readFileSync(path.join(dir, file), 'utf8'));
      await client.query('INSERT INTO schema_migrations (filename) VALUES ($1)', [file]);
      await client.query('COMMIT');
      console.log('migrasi diterapkan:', file);
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  console.log('Migrasi selesai.');
}

main()
  .then(() => pool.end())
  .catch((error) => {
    console.error('Migrasi gagal:', error.message);
    process.exit(1);
  });
