import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import pg from 'pg';
import { loadDotEnv } from '../config/dotenv.js';

loadDotEnv();

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const databaseUrl = process.env.MIGRATION_DATABASE_URL || process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error('MIGRATION_DATABASE_URL (or DATABASE_URL) is required to run migrations.');
  process.exit(1);
}

const migrationsDir = path.resolve(__dirname, '../../migrations');
const files = (await fs.readdir(migrationsDir))
  .filter((f) => f.endsWith('.sql'))
  .sort();

const client = new pg.Client({ connectionString: databaseUrl });
await client.connect();

try {
  await client.query(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      filename TEXT PRIMARY KEY,
      applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
  `);

  const appliedRes = await client.query<{ filename: string }>('SELECT filename FROM schema_migrations');
  const applied = new Set(appliedRes.rows.map((r) => r.filename));

  for (const file of files) {
    if (applied.has(file)) {
      console.log(`Skipping already applied migration: ${file}`);
      continue;
    }
    const sql = await fs.readFile(path.join(migrationsDir, file), 'utf8');
    console.log(`Applying migration: ${file} ...`);
    await client.query('BEGIN');
    try {
      await client.query(sql);
      await client.query('INSERT INTO schema_migrations (filename) VALUES ($1)', [file]);
      await client.query('COMMIT');
      console.log(`✓ Applied migration: ${file}`);
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    }
  }

  const tablesRes = await client.query<{ tablename: string; rowsecurity: boolean }>(`
    SELECT tablename, rowsecurity
    FROM pg_tables
    WHERE schemaname = 'public'
    ORDER BY tablename;
  `);
  console.log('\nSchema verification — public tables:');
  for (const row of tablesRes.rows) {
    console.log(`  - ${row.tablename} (RLS=${row.rowsecurity ? 'ON' : 'OFF'})`);
  }
} finally {
  await client.end();
}
