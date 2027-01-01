import crypto from 'node:crypto';
import http from 'node:http';

import { AppConfig } from './config/env.js';
import { DataStore, StoredUser } from './db/store.js';
import { AiNotConfiguredError, AiProvider, AiUpstreamError } from './services/ai/aiProvider.js';
import { hashPassword, sha256Hex, signJwt, verifyJwt, verifyPassword } from './services/authService.js';

const MAX_BODY_BYTES = 1_500_000;

class RateLimiter {
  private hits = new Map<string, { count: number; resetAt: number }>();
  private readonly maxEntries = 10_000;

  constructor(private readonly maxPerMinute: number) {}

  allow(ip: string): boolean {
    const now = Date.now();
    if (this.hits.size >= this.maxEntries) {
      for (const [k, v] of this.hits) {
        if (v.resetAt <= now) this.hits.delete(k);
      }
      if (this.hits.size >= this.maxEntries) {
        const oldest = this.hits.keys().next().value;
        if (oldest) this.hits.delete(oldest);
      }
    }
    const bucket = this.hits.get(ip);
    if (!bucket || bucket.resetAt <= now) {
      this.hits.set(ip, { count: 1, resetAt: now + 60_000 });
      return true;
    }
    bucket.count++;
    return bucket.count <= this.maxPerMinute;
  }
}

function publicUser(u: StoredUser) {
  return {
    id: u.id,
    name: u.name,
    email: u.email,
    plan: u.plan,
    currencySymbol: u.currencySymbol,
    dailyAvailableMinutes: u.dailyAvailableMinutes,
    emailVerified: u.emailVerified,
    showDailyQuote: u.showDailyQuote,
    authMode: 'cloud',
    createdAt: u.createdAt,
  };
}

function sendJson(
  res: http.ServerResponse,
  status: number,
  body: Record<string, unknown>,
  corsOrigin: string | null,
  isProduction = false,
) {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json; charset=utf-8',
    'X-Content-Type-Options': 'nosniff',
    'X-Frame-Options': 'DENY',
    'Referrer-Policy': 'no-referrer',
    'Cache-Control': 'no-store',
    'Content-Security-Policy': "default-src 'none'; frame-ancestors 'none'",
  };
  if (isProduction) {
    headers['Strict-Transport-Security'] = 'max-age=31536000; includeSubDomains';
  }
  if (corsOrigin) {
    headers['Access-Control-Allow-Origin'] = corsOrigin;
    headers['Access-Control-Allow-Headers'] = 'Content-Type, Authorization';
    headers['Access-Control-Allow-Methods'] = 'GET, POST, PUT, DELETE, OPTIONS';
    headers['Vary'] = 'Origin';
  }
  res.writeHead(status, headers);
  res.end(JSON.stringify(body));
}

async function readJsonBody(req: http.IncomingMessage): Promise<Record<string, unknown>> {
  return new Promise((resolve, reject) => {
    let bytes = 0;
    const chunks: Buffer[] = [];
    req.on('data', (chunk: Buffer) => {
      bytes += chunk.length;
      if (bytes > MAX_BODY_BYTES) {
        req.destroy();
        reject(Object.assign(new Error('Request payload too large.'), { statusCode: 413, code: 'PAYLOAD_TOO_LARGE' }));
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      if (chunks.length === 0) return resolve({});
      try {
        const parsed = JSON.parse(Buffer.concat(chunks).toString('utf8'));
        if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
          resolve(parsed as Record<string, unknown>);
        } else {
          reject(Object.assign(new Error('JSON body must be an object.'), { statusCode: 400, code: 'INVALID_JSON' }));
        }
      } catch {
        reject(Object.assign(new Error('Invalid JSON payload.'), { statusCode: 400, code: 'INVALID_JSON' }));
      }
    });
    req.on('error', reject);
  });
}

class DailyAiUsageLimiter {
  private usage = new Map<string, { day: string; count: number }>();

  consume(userId: string, limit: number): { allowed: boolean; remaining: number } {
    const today = new Date().toISOString().slice(0, 10);
    const current = this.usage.get(userId);
    if (!current || current.day !== today) {
      if (limit <= 0) return { allowed: false, remaining: 0 };
      this.usage.set(userId, { day: today, count: 1 });
      return { allowed: true, remaining: Math.max(0, limit - 1) };
    }
    if (current.count >= limit) {
      return { allowed: false, remaining: 0 };
    }
    current.count++;
    return { allowed: true, remaining: Math.max(0, limit - current.count) };
  }
}

export function createServer(deps: {
  config: AppConfig;
  store: DataStore;
  aiProvider: AiProvider;
}): http.Server {
  const { config, store, aiProvider } = deps;
  const isProd = config.nodeEnv === 'production';
  const limiter = new RateLimiter(config.rateLimitMaxPerMin);
  const aiDailyLimiter = new DailyAiUsageLimiter();

  const pickCorsOrigin = (req: http.IncomingMessage): string | null => {
    const origin = req.headers.origin;
    if (!origin) return null;
    if (!isProd && config.corsOrigins.includes('*')) return origin;
    if (config.corsOrigins.includes(origin)) return origin;
    return null;
  };

  const authenticate = async (req: http.IncomingMessage): Promise<{ user: StoredUser; jti: string } | null> => {
    const auth = req.headers.authorization;
    if (!auth || !auth.startsWith('Bearer ')) return null;
    const token = auth.slice(7).trim();
    const payload = verifyJwt(token, config.jwtSecret);
    if (!payload) return null;
    const valid = await store.isSessionValid(payload.jti, payload.sub);
    if (!valid) return null;
    const user = await store.findUserById(payload.sub);
    if (!user) return null;
    return { user, jti: payload.jti };
  };

  return http.createServer(async (req, res) => {
    const corsOrigin = pickCorsOrigin(req);
    const method = req.method ?? 'GET';
    const url = new URL(req.url ?? '/', `http://${req.headers.host ?? 'localhost'}`);
    const path = url.pathname;
    const ip = req.socket.remoteAddress ?? 'unknown';

    if (method === 'OPTIONS') {
      sendJson(res, 204, {}, corsOrigin, isProd);
      return;
    }

    if (!limiter.allow(ip)) {
      sendJson(res, 429, { code: 'RATE_LIMITED', message: 'Too many requests. Try again shortly.' }, corsOrigin, isProd);
      return;
    }

    try {
      // Liveness Health (supports both /health and /api/health)
      if (method === 'GET' && (path === '/api/health' || path === '/health')) {
        const ai = aiProvider.getStatus();
        sendJson(
          res,
          200,
          {
            status: 'ok',
            service: 'LIFE OS AI Backend',
            storageMode: config.storageMode,
            aiConfigured: ai.configured,
            aiVerified: ai.verified,
            aiState: ai.state,
            timestamp: new Date().toISOString(),
          },
          corsOrigin,
          isProd,
        );
        return;
      }

      // Readiness Health (checks real PostgreSQL connectivity)
      if (method === 'GET' && path === '/api/health/ready') {
        const dbReady = await store.ping();
        const ai = aiProvider.getStatus();
        sendJson(
          res,
          dbReady ? 200 : 503,
          {
            status: dbReady ? 'ready' : 'not_ready',
            databaseReady: dbReady,
            aiConfigured: ai.configured,
            aiVerified: ai.verified,
            aiState: ai.state,
            timestamp: new Date().toISOString(),
          },
          corsOrigin,
          isProd,
        );
        return;
      }

      // AI status / health (public safe metadata, zero secrets)
      if (method === 'GET' && (path === '/api/ai/status' || path === '/api/ai/health')) {
        const status = aiProvider.getStatus();
        sendJson(res, 200, { ...status }, corsOrigin, isProd);
        return;
      }

      // Auth: Register
      if (method === 'POST' && path === '/api/auth/register') {
        const body = await readJsonBody(req);
        const name = typeof body.name === 'string' ? body.name.trim() : '';
        const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
        const password = typeof body.password === 'string' ? body.password : '';

        if (name.length < 1 || name.length > 100) {
          sendJson(res, 400, { code: 'INVALID_NAME', message: 'Name is required (max 100 chars).' }, corsOrigin);
          return;
        }
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
          sendJson(res, 400, { code: 'INVALID_EMAIL', message: 'Please enter a valid email address.' }, corsOrigin);
          return;
        }
        if (password.length < 8 || password.length > 128) {
          sendJson(res, 400, { code: 'WEAK_PASSWORD', message: 'Password must be between 8 and 128 characters.' }, corsOrigin);
          return;
        }

        const existing = await store.findUserByEmail(email);
        if (existing) {
          sendJson(res, 409, { code: 'EMAIL_EXISTS', message: 'An account with this email already exists.' }, corsOrigin);
          return;
        }

        const { hash, salt } = await hashPassword(password);
        const verifyToken = crypto.randomBytes(24).toString('base64url');
        const user = await store.createUser({
          name,
          email,
          passwordHash: hash,
          passwordSalt: salt,
          verifyTokenHash: sha256Hex(verifyToken),
        });
        const jti = crypto.randomUUID();
        const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
        await store.createSession(jti, user.id, expiresAt);
        const token = signJwt({ sub: user.id, email: user.email, jti, role: user.role }, config.jwtSecret);
        await store.logAudit(user.id, 'auth.register', ip);
        sendJson(res, 201, { user: publicUser(user), token }, corsOrigin);
        return;
      }

      // Auth: Login
      if (method === 'POST' && path === '/api/auth/login') {
        const body = await readJsonBody(req);
        const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
        const password = typeof body.password === 'string' ? body.password : '';
        const user = await store.findUserByEmail(email);
        const ok = user ? await verifyPassword(password, user.passwordSalt, user.passwordHash) : false;
        if (!user || !ok) {
          await store.logAudit(null, 'auth.login_failed', ip, { emailProvided: Boolean(email) });
          sendJson(res, 401, { code: 'INVALID_CREDENTIALS', message: 'Invalid email or password.' }, corsOrigin);
          return;
        }
        const jti = crypto.randomUUID();
        const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
        await store.createSession(jti, user.id, expiresAt);
        const token = signJwt({ sub: user.id, email: user.email, jti, role: user.role }, config.jwtSecret);
        await store.logAudit(user.id, 'auth.login', ip);
        sendJson(res, 200, { user: publicUser(user), token }, corsOrigin);
        return;
      }

      // Auth: Password Reset Request (never leaks whether email exists)
      if (method === 'POST' && path === '/api/auth/password-reset/request') {
        const body = await readJsonBody(req);
        const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
        if (email) {
          const user = await store.findUserByEmail(email);
          if (user) {
            const rawToken = crypto.randomBytes(24).toString('base64url');
            await store.storeResetToken(user.id, sha256Hex(rawToken), new Date(Date.now() + 30 * 60 * 1000));
            await store.logAudit(user.id, 'auth.password_reset_requested', ip);
          }
        }
        sendJson(
          res,
          200,
          {
            message:
              'If that email is registered, a reset token has been generated. Configure SMTP in backend/.env to deliver emails.',
          },
          corsOrigin,
        );
        return;
      }

      // Protected routes below
      const authCtx = await authenticate(req);
      if (!authCtx) {
        sendJson(res, 401, { code: 'UNAUTHORIZED', message: 'Valid authentication token required.' }, corsOrigin);
        return;
      }

      // Auth: Logout (revokes session JTI)
      if (method === 'POST' && path === '/api/auth/logout') {
        await store.revokeSession(authCtx.jti, authCtx.user.id);
        await store.logAudit(authCtx.user.id, 'auth.logout', ip);
        sendJson(res, 200, { status: 'logged_out' }, corsOrigin);
        return;
      }

      // Account Delete
      if (method === 'DELETE' && path === '/api/account') {
        await store.logAudit(authCtx.user.id, 'account.delete', ip);
        await store.deleteAccount(authCtx.user.id);
        sendJson(res, 200, { status: 'deleted' }, corsOrigin);
        return;
      }

      // Workspace GET / PUT (isolated strictly per authCtx.user.id)
      if (method === 'GET' && path === '/api/workspace') {
        const data = await store.getWorkspace(authCtx.user.id);
        sendJson(res, 200, { data }, corsOrigin);
        return;
      }

      if (method === 'PUT' && path === '/api/workspace') {
        const body = await readJsonBody(req);
        if (!body.data || typeof body.data !== 'object' || Array.isArray(body.data)) {
          sendJson(res, 400, { code: 'INVALID_WORKSPACE', message: 'data object is required.' }, corsOrigin);
          return;
        }
        await store.saveWorkspace(authCtx.user.id, body.data as Record<string, unknown>);
        sendJson(res, 200, { status: 'saved', updatedAt: new Date().toISOString() }, corsOrigin);
        return;
      }

      // Protected live AI verification endpoint (sends real ping only when key is present)
      if (method === 'POST' && path === '/api/ai/verify') {
        const verifiedStatus = await aiProvider.verifyConnection();
        await store.logAudit(authCtx.user.id, 'ai.verify_checked', ip, {
          state: verifiedStatus.state,
        });
        sendJson(res, verifiedStatus.configured ? (verifiedStatus.verified ? 200 : 502) : 503, { ...verifiedStatus }, corsOrigin, isProd);
        return;
      }

      // AI Chat (STRICT: returns 503 AI_NOT_CONFIGURED if GEMINI_API_KEY is missing!)
      if (method === 'POST' && path === '/api/ai/chat') {
        if (!aiProvider.getStatus().configured) {
          const st = aiProvider.getStatus();
          sendJson(res, 503, { code: 'AI_NOT_CONFIGURED', message: st.message }, corsOrigin, isProd);
          return;
        }
        const quota = aiDailyLimiter.consume(authCtx.user.id, config.aiDailyLimitPerUser);
        if (!quota.allowed) {
          sendJson(
            res,
            429,
            {
              code: 'AI_USAGE_LIMIT_REACHED',
              message: `Daily AI request limit (${config.aiDailyLimitPerUser}) reached. Try again tomorrow.`,
            },
            corsOrigin,
            isProd,
          );
          return;
        }
        const body = await readJsonBody(req);
        const prompt = typeof body.prompt === 'string' ? body.prompt.trim() : '';
        if (!prompt || prompt.length > 4000) {
          sendJson(res, 400, { code: 'INVALID_PROMPT', message: 'Prompt must be 1–4000 characters.' }, corsOrigin, isProd);
          return;
        }
        const historyRaw = Array.isArray(body.history) ? body.history : [];
        const history = historyRaw
          .filter(
            (m): m is { role: 'user' | 'assistant'; content: string } =>
              Boolean(m) &&
              typeof m === 'object' &&
              ((m as { role?: string }).role === 'user' || (m as { role?: string }).role === 'assistant') &&
              typeof (m as { content?: unknown }).content === 'string',
          )
          .slice(-12);
        const context =
          body.context && typeof body.context === 'object' && !Array.isArray(body.context)
            ? (body.context as Record<string, unknown>)
            : {};

        try {
          const result = await aiProvider.generateReply({ prompt, history, context });
          await store.logAudit(authCtx.user.id, 'ai.chat_completed', ip, {
            promptLength: prompt.length,
            hasUsage: Boolean(result.usage),
            remainingToday: quota.remaining,
          });
          sendJson(res, 200, { reply: result.reply, usage: result.usage ?? null, remainingToday: quota.remaining }, corsOrigin, isProd);
        } catch (err) {
          if (err instanceof AiNotConfiguredError) {
            sendJson(res, err.statusCode, { code: err.code, message: err.message }, corsOrigin, isProd);
            return;
          }
          if (err instanceof AiUpstreamError) {
            sendJson(res, err.statusCode, { code: err.code, message: err.message }, corsOrigin, isProd);
            return;
          }
          throw err;
        }
        return;
      }

      sendJson(res, 404, { code: 'NOT_FOUND', message: 'Endpoint not found.' }, corsOrigin);
    } catch (err) {
      const e = err as { statusCode?: number; code?: string; message?: string };
      const status = e.statusCode && e.statusCode >= 400 && e.statusCode < 600 ? e.statusCode : 500;
      sendJson(
        res,
        status,
        {
          code: e.code ?? 'INTERNAL_ERROR',
          message: status >= 500 ? 'Internal server error.' : (e.message ?? 'Request error.'),
        },
        corsOrigin,
      );
    }
  });
}
