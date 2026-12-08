import pg from 'pg';
import dotenv from 'dotenv';
import path from 'path';

// Read .env manually since tsx script runs with node --env-file via npm script.
// Simpler: use process.env.DATABASE_URL which will be provided.
async function main() {
  const url = process.env.DATABASE_URL;
  if (!url) { console.error('DATABASE_URL not set'); process.exit(1); }
  const client = new pg.Client({ connectionString: url });
  await client.connect();
  const tables = await client.query(""
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public' ORDER BY table_name
"");
  console.log('TABLES:');
  tables.rows.forEach(r => console.log(' ', r.table_name));

  const cats = await client.query('SELECT id, nama_kategori FROM categories ORDER BY id');
  console.log('CATEGORIES:');
  cats.rows.forEach(r => console.log(' ', r.id, r.nama_kategori));
  await client.end();
}
main().catch(e => { console.error(e.message); process.exit(1); });
