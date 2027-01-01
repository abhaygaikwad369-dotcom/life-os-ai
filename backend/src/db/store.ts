import crypto from 'node:crypto';
import pg from 'pg';

export interface StoredUser {
  id: string;
  name: string;
  email: string;
  passwordHash: string;
  passwordSalt: string;
  emailVerified: boolean;
  role: 'user' | 'admin';
  plan: 'free' | 'pro' | 'premium';
  currencySymbol: string;
  dailyAvailableMinutes: number;
  showDailyQuote: boolean;
  createdAt: string;
}

export interface DataStore {
  findUserByEmail(email: string): Promise<StoredUser | null>;
  findUserById(id: string): Promise<StoredUser | null>;
  createUser(input: {
    name: string;
    email: string;
    passwordHash: string;
    passwordSalt: string;
    verifyTokenHash: string;
  }): Promise<StoredUser>;
  createSession(jti: string, userId: string, expiresAt: Date): Promise<void>;
  isSessionValid(jti: string, userId: string): Promise<boolean>;
  revokeSession(jti: string, userId: string): Promise<void>;
  storeResetToken(userId: string, tokenHash: string, expiresAt: Date): Promise<void>;
  saveWorkspace(userId: string, payload: Record<string, unknown>): Promise<void>;
  getWorkspace(userId: string): Promise<Record<string, unknown> | null>;
  deleteAccount(userId: string): Promise<void>;
  logAudit(userId: string | null, action: string, ip: string | null, metadata?: Record<string, unknown>): Promise<void>;
  ping(): Promise<boolean>;
  close(): Promise<void>;
}

export class PostgresDataStore implements DataStore {
  private readonly pool: pg.Pool;

  constructor(databaseUrl: string) {
    this.pool = new pg.Pool({
      connectionString: databaseUrl,
      max: 10,
      idleTimeoutMillis: 30_000,
      connectionTimeoutMillis: 5_000,
    });
  }

  private async withUserRls<T>(userId: string, fn: (client: pg.PoolClient) => Promise<T>): Promise<T> {
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      await client.query("SELECT set_config('app.current_user_id', $1, true)", [userId]);
      const result = await fn(client);
      await client.query('COMMIT');
      return result;
    } catch (e) {
      await client.query('ROLLBACK');
      throw e;
    } finally {
      client.release();
    }
  }

  async findUserByEmail(email: string): Promise<StoredUser | null> {
    const res = await this.pool.query(
      `SELECT u.id, u.email, u.password_hash, u.password_salt, u.email_verified, u.role, u.created_at,
              p.name, p.plan, p.currency_symbol, p.daily_available_minutes, p.show_daily_quote
       FROM users u JOIN profiles p ON p.user_id = u.id WHERE u.email = $1 LIMIT 1`,
      [email.toLowerCase()],
    );
    if (res.rowCount === 0) return null;
    const r = res.rows[0];
    return {
      id: r.id,
      name: r.name,
      email: r.email,
      passwordHash: r.password_hash,
      passwordSalt: r.password_salt,
      emailVerified: r.email_verified,
      role: r.role,
      plan: r.plan,
      currencySymbol: r.currency_symbol,
      dailyAvailableMinutes: r.daily_available_minutes,
      showDailyQuote: r.show_daily_quote,
      createdAt: new Date(r.created_at).toISOString(),
    };
  }

  async findUserById(id: string): Promise<StoredUser | null> {
    const res = await this.pool.query(
      `SELECT u.id, u.email, u.password_hash, u.password_salt, u.email_verified, u.role, u.created_at,
              p.name, p.plan, p.currency_symbol, p.daily_available_minutes, p.show_daily_quote
       FROM users u JOIN profiles p ON p.user_id = u.id WHERE u.id = $1 LIMIT 1`,
      [id],
    );
    if (res.rowCount === 0) return null;
    const r = res.rows[0];
    return {
      id: r.id,
      name: r.name,
      email: r.email,
      passwordHash: r.password_hash,
      passwordSalt: r.password_salt,
      emailVerified: r.email_verified,
      role: r.role,
      plan: r.plan,
      currencySymbol: r.currency_symbol,
      dailyAvailableMinutes: r.daily_available_minutes,
      showDailyQuote: r.show_daily_quote,
      createdAt: new Date(r.created_at).toISOString(),
    };
  }

  async createUser(input: {
    name: string;
    email: string;
    passwordHash: string;
    passwordSalt: string;
    verifyTokenHash: string;
  }): Promise<StoredUser> {
    const id = crypto.randomUUID();
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      await client.query("SELECT set_config('app.current_user_id', $1, true)", [id]);
      await client.query(
        `INSERT INTO users (id, email, password_hash, password_salt, email_verify_token_hash)
         VALUES ($1, $2, $3, $4, $5)`,
        [id, input.email.toLowerCase(), input.passwordHash, input.passwordSalt, input.verifyTokenHash],
      );
      await client.query(`INSERT INTO profiles (user_id, name) VALUES ($1, $2)`, [id, input.name]);
      await client.query(`INSERT INTO user_settings (user_id) VALUES ($1)`, [id]);
      await client.query(`INSERT INTO budgets (user_id) VALUES ($1)`, [id]);
      await client.query('COMMIT');
    } catch (e) {
      await client.query('ROLLBACK');
      throw e;
    } finally {
      client.release();
    }
    return (await this.findUserById(id))!;
  }

  async createSession(jti: string, userId: string, expiresAt: Date): Promise<void> {
    await this.pool.query(
      `INSERT INTO sessions (jti, user_id, expires_at) VALUES ($1, $2, $3)`,
      [jti, userId, expiresAt],
    );
  }

  async isSessionValid(jti: string, userId: string): Promise<boolean> {
    const res = await this.pool.query(
      `SELECT 1 FROM sessions WHERE jti = $1 AND user_id = $2 AND revoked_at IS NULL AND expires_at > NOW() LIMIT 1`,
      [jti, userId],
    );
    return (res.rowCount ?? 0) > 0;
  }

  async revokeSession(jti: string, userId: string): Promise<void> {
    await this.pool.query(
      `UPDATE sessions SET revoked_at = NOW() WHERE jti = $1 AND user_id = $2`,
      [jti, userId],
    );
  }

  async storeResetToken(userId: string, tokenHash: string, expiresAt: Date): Promise<void> {
    await this.pool.query(
      `INSERT INTO password_reset_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)`,
      [userId, tokenHash, expiresAt],
    );
  }

  async saveWorkspace(userId: string, payload: Record<string, unknown>): Promise<void> {
    await this.withUserRls(userId, async (client) => {
      await client.query(
        `INSERT INTO workspace_snapshots (user_id, payload, updated_at)
         VALUES ($1, $2::jsonb, NOW())
         ON CONFLICT (user_id) DO UPDATE SET payload = EXCLUDED.payload, updated_at = NOW()`,
        [userId, JSON.stringify(payload)],
      );
    });
  }

  async getWorkspace(userId: string): Promise<Record<string, unknown> | null> {
    return this.withUserRls(userId, async (client) => {
      const res = await client.query(
        `SELECT payload FROM workspace_snapshots WHERE user_id = $1 LIMIT 1`,
        [userId],
      );
      if (res.rowCount === 0) return null;
      return res.rows[0].payload as Record<string, unknown>;
    });
  }

  async deleteAccount(userId: string): Promise<void> {
    await this.pool.query(`DELETE FROM users WHERE id = $1`, [userId]);
  }

  async logAudit(
    userId: string | null,
    action: string,
    ip: string | null,
    metadata: Record<string, unknown> = {},
  ): Promise<void> {
    await this.pool.query(
      `INSERT INTO audit_logs (user_id, action, ip_address, metadata) VALUES ($1, $2, $3, $4::jsonb)`,
      [userId, action, ip, JSON.stringify(metadata)],
    );
  }

  async ping(): Promise<boolean> {
    try {
      await this.pool.query('SELECT 1');
      return true;
    } catch {
      return false;
    }
  }

  async close(): Promise<void> {
    await this.pool.end();
  }
}

/** Explicit test/ephemeral store (never used in production mode). */
export class InMemoryDataStore implements DataStore {
  private users = new Map<string, StoredUser>();
  private sessions = new Map<string, { userId: string; expiresAt: number; revoked: boolean }>();
  private workspaces = new Map<string, Record<string, unknown>>();
  public audits: Array<{ userId: string | null; action: string }> = [];

  async findUserByEmail(email: string): Promise<StoredUser | null> {
    const norm = email.toLowerCase();
    for (const u of this.users.values()) {
      if (u.email === norm) return u;
    }
    return null;
  }

  async findUserById(id: string): Promise<StoredUser | null> {
    return this.users.get(id) ?? null;
  }

  async createUser(input: {
    name: string;
    email: string;
    passwordHash: string;
    passwordSalt: string;
    verifyTokenHash: string;
  }): Promise<StoredUser> {
    const norm = input.email.toLowerCase();
    if (await this.findUserByEmail(norm)) {
      const err = new Error('DUPLICATE_EMAIL') as Error & { code?: string };
      err.code = '23505';
      throw err;
    }
    const user: StoredUser = {
      id: crypto.randomUUID(),
      name: input.name,
      email: norm,
      passwordHash: input.passwordHash,
      passwordSalt: input.passwordSalt,
      emailVerified: false,
      role: 'user',
      plan: 'free',
      currencySymbol: '₹',
      dailyAvailableMinutes: 480,
      showDailyQuote: true,
      createdAt: new Date().toISOString(),
    };
    this.users.set(user.id, user);
    return user;
  }

  async createSession(jti: string, userId: string, expiresAt: Date): Promise<void> {
    this.sessions.set(jti, { userId, expiresAt: expiresAt.getTime(), revoked: false });
  }

  async isSessionValid(jti: string, userId: string): Promise<boolean> {
    const s = this.sessions.get(jti);
    return !!s && s.userId === userId && !s.revoked && s.expiresAt > Date.now();
  }

  async revokeSession(jti: string, userId: string): Promise<void> {
    const s = this.sessions.get(jti);
    if (s && s.userId === userId) s.revoked = true;
  }

  async storeResetToken(): Promise<void> {}

  async saveWorkspace(userId: string, payload: Record<string, unknown>): Promise<void> {
    this.workspaces.set(userId, payload);
  }

  async getWorkspace(userId: string): Promise<Record<string, unknown> | null> {
    return this.workspaces.get(userId) ?? null;
  }

  async deleteAccount(userId: string): Promise<void> {
    this.users.delete(userId);
    this.workspaces.delete(userId);
  }

  async logAudit(userId: string | null, action: string): Promise<void> {
    this.audits.push({ userId, action });
  }

  async ping(): Promise<boolean> {
    return true;
  }

  async close(): Promise<void> {}
}
