import { Pool } from 'pg';

const poolConfig: any = {
  connectionString: process.env.DATABASE_URL,
  ssl: { sslmode: 'require', rejectUnauthorized: false },
};

const pool = new Pool(poolConfig);

export default pool;
