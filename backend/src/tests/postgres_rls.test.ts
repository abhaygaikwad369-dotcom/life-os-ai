import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import { test } from 'node:test';
import pg from 'pg';

const appDbUrl = process.env.TEST_PG_APP_URL;

test(
  'PostgreSQL live RLS isolates users and enforces least-privilege lifeos_app role',
  { skip: !appDbUrl ? 'TEST_PG_APP_URL not set' : false },
  async () => {
    const pool = new pg.Pool({ connectionString: appDbUrl });
    const client = await pool.connect();
    const userA = crypto.randomUUID();
    const userB = crypto.randomUUID();

    try {
      // 1. Verify runtime role is NOT superuser and does NOT have BYPASSRLS
      const roleRes = await client.query<{ rolsuper: boolean; rolbypassrls: boolean; current_user: string }>(
        `SELECT current_user, r.rolsuper, r.rolbypassrls
         FROM pg_roles r WHERE r.rolname = current_user`,
      );
      assert.equal(roleRes.rows[0].current_user, 'lifeos_app');
      assert.equal(roleRes.rows[0].rolsuper, false, 'lifeos_app must NOT be superuser');
      assert.equal(roleRes.rows[0].rolbypassrls, false, 'lifeos_app must NOT have BYPASSRLS');

      // 2. Verify lifeos_app CANNOT read audit_logs or drop/alter tables
      await assert.rejects(() => client.query('SELECT * FROM audit_logs LIMIT 1'));
      await assert.rejects(() => client.query('CREATE TABLE public.should_fail (id int)'));

      // 3. Create User A and User B inside users + profiles
      await client.query(
        `INSERT INTO users (id, email, password_hash, password_salt) VALUES ($1, $2, 'h', 's'), ($3, $4, 'h', 's')`,
        [userA, `rls_a_${userA}@example.com`, userB, `rls_b_${userB}@example.com`],
      );
      await client.query(
        `INSERT INTO profiles (user_id, name) VALUES ($1, 'Alice RLS'), ($2, 'Bob RLS')`,
        [userA, userB],
      );

      // 4. Insert private goal, habit, journal, finance & AI conversation AS User A
      await client.query('BEGIN');
      await client.query("SELECT set_config('app.current_user_id', $1, true)", [userA]);
      const goalRes = await client.query<{ id: string }>(
        `INSERT INTO goals (user_id, title, category, horizon, start_date, deadline)
         VALUES ($1, 'Alice Private Goal', 'finance', 'yearly', CURRENT_DATE, CURRENT_DATE + 90)
         RETURNING id`,
        [userA],
      );
      const goalId = goalRes.rows[0].id;
      await client.query(
        `INSERT INTO financial_transactions (user_id, title, amount, tx_type, category, tx_date)
         VALUES ($1, 'Alice Secret Salary', 95000, 'income', 'Salary', CURRENT_DATE)`,
        [userA],
      );
      await client.query(
        `INSERT INTO journal_entries (user_id, title, content) VALUES ($1, 'Alice Diary', 'Private note')`,
        [userA],
      );
      await client.query(
        `INSERT INTO ai_conversations (user_id, title) VALUES ($1, 'Alice AI Chat')`,
        [userA],
      );
      await client.query(
        `INSERT INTO workspace_snapshots (user_id, payload) VALUES ($1, '{"secret":"alice"}'::jsonb)`,
        [userA],
      );
      await client.query('COMMIT');

      // 5. Query with NO user context set -> MUST return 0 rows!
      const noCtx = await client.query('SELECT * FROM goals');
      assert.equal(noCtx.rowCount, 0, 'Unscoped query must see 0 rows under FORCE RLS');

      // 6. Query / Modify / Delete / Spoof-Insert AS User B -> ALL MUST BE BLOCKED!
      await client.query('BEGIN');
      await client.query("SELECT set_config('app.current_user_id', $1, true)", [userB]);
      assert.equal((await client.query('SELECT * FROM goals')).rowCount, 0);
      assert.equal((await client.query('SELECT * FROM financial_transactions')).rowCount, 0);
      assert.equal((await client.query('SELECT * FROM journal_entries')).rowCount, 0);
      assert.equal((await client.query('SELECT * FROM ai_conversations')).rowCount, 0);
      assert.equal((await client.query('SELECT * FROM workspace_snapshots')).rowCount, 0);

      // Attempt unauthorized UPDATE and DELETE on Alice's goal
      const upd = await client.query(`UPDATE goals SET title = 'HACKED' WHERE id = $1`, [goalId]);
      assert.equal(upd.rowCount, 0, 'User B must NOT update User A goal');
      const del = await client.query(`DELETE FROM goals WHERE id = $1`, [goalId]);
      assert.equal(del.rowCount, 0, 'User B must NOT delete User A goal');

      // Attempt spoofed INSERT claiming user_id = User A
      await assert.rejects(() =>
        client.query(
          `INSERT INTO goals (user_id, title, category, horizon, start_date, deadline)
           VALUES ($1, 'Spoof Goal', 'other', 'daily', CURRENT_DATE, CURRENT_DATE)`,
          [userA],
        ),
      );
      await client.query('ROLLBACK');

      // 7. Verify User A's record is completely untouched
      await client.query('BEGIN');
      await client.query("SELECT set_config('app.current_user_id', $1, true)", [userA]);
      const checkA = await client.query<{ title: string }>(`SELECT title FROM goals WHERE id = $1`, [goalId]);
      assert.equal(checkA.rowCount, 1);
      assert.equal(checkA.rows[0].title, 'Alice Private Goal');
      await client.query('COMMIT');

      // Cleanup test users
      await client.query(`DELETE FROM users WHERE id IN ($1, $2)`, [userA, userB]);
    } finally {
      client.release();
      await pool.end();
    }
  },
);
