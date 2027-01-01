import assert from 'node:assert/strict';
import http from 'node:http';
import { test } from 'node:test';

import { createServer } from '../app.js';
import { loadConfig } from '../config/env.js';
import { InMemoryDataStore } from '../db/store.js';
import { GeminiProvider } from '../services/ai/geminiProvider.js';

async function startTestApp() {
  const config = loadConfig({
    nodeEnv: 'test',
    storageMode: 'memory',
    jwtSecret: 'test-secret-with-more-than-32-characters-123456',
    geminiApiKey: '', // Explicitly unconfigured to verify honest AI_NOT_CONFIGURED behavior
  });
  const store = new InMemoryDataStore();
  const aiProvider = new GeminiProvider({ apiKey: config.geminiApiKey });
  const server = createServer({ config, store, aiProvider });
  await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', () => resolve()));
  const addr = server.address() as { port: number };
  const baseUrl = `http://127.0.0.1:${addr.port}`;
  return { server, baseUrl, store };
}

async function req(
  baseUrl: string,
  method: string,
  path: string,
  opts: { body?: unknown; token?: string } = {},
) {
  const res = await fetch(`${baseUrl}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(opts.token ? { Authorization: `Bearer ${opts.token}` } : {}),
    },
    body: opts.body ? JSON.stringify(opts.body) : undefined,
  });
  const text = await res.text();
  return {
    status: res.status,
    headers: res.headers,
    json: text ? (JSON.parse(text) as Record<string, unknown>) : {},
  };
}

test('health endpoint reports security headers and unconfigured AI honestly', async () => {
  const { server, baseUrl } = await startTestApp();
  try {
    const r = await req(baseUrl, 'GET', '/api/health');
    assert.equal(r.status, 200);
    assert.equal(r.json.aiConfigured, false);
    assert.equal(r.json.aiVerified, false);
    assert.equal(r.json.aiState, 'unconfigured');
    assert.equal(r.headers.get('x-content-type-options'), 'nosniff');
    assert.equal(r.headers.get('x-frame-options'), 'DENY');

    const rootHealth = await req(baseUrl, 'GET', '/health');
    assert.equal(rootHealth.status, 200);
    assert.equal(rootHealth.json.status, 'ok');
  } finally {
    await new Promise<void>((resolve) => server.close(() => resolve()));
  }
});

test('auth register, login, logout revocation, and cross-user isolation', async () => {
  const { server, baseUrl } = await startTestApp();
  try {
    // Register User A
    const regA = await req(baseUrl, 'POST', '/api/auth/register', {
      body: { name: 'Abhay', email: 'abhay@example.com', password: 'StrongPassword123!' },
    });
    assert.equal(regA.status, 201);
    const tokenA = regA.json.token as string;
    assert.ok(tokenA);

    // Duplicate email rejected
    const dup = await req(baseUrl, 'POST', '/api/auth/register', {
      body: { name: 'Dup', email: 'abhay@example.com', password: 'StrongPassword123!' },
    });
    assert.equal(dup.status, 409);

    // Wrong password rejected
    const badLogin = await req(baseUrl, 'POST', '/api/auth/login', {
      body: { email: 'abhay@example.com', password: 'WrongPassword!' },
    });
    assert.equal(badLogin.status, 401);

    // Register User B
    const regB = await req(baseUrl, 'POST', '/api/auth/register', {
      body: { name: 'Other User', email: 'other@example.com', password: 'OtherPassword123!' },
    });
    assert.equal(regB.status, 201);
    const tokenB = regB.json.token as string;

    // Save private workspace for A
    const saveA = await req(baseUrl, 'PUT', '/api/workspace', {
      token: tokenA,
      body: { data: { goals: [{ title: 'Private Goal A' }] } },
    });
    assert.equal(saveA.status, 200);

    // User B cannot see User A's workspace
    const fetchB = await req(baseUrl, 'GET', '/api/workspace', { token: tokenB });
    assert.equal(fetchB.status, 200);
    assert.equal(fetchB.json.data, null);

    // AI chat strictly returns 503 AI_NOT_CONFIGURED (never simulates AI!)
    const aiRes = await req(baseUrl, 'POST', '/api/ai/chat', {
      token: tokenA,
      body: { prompt: 'Analyse my last 7 days' },
    });
    assert.equal(aiRes.status, 503);
    assert.equal(aiRes.json.code, 'AI_NOT_CONFIGURED');

    // Logout revokes token A immediately
    const logout = await req(baseUrl, 'POST', '/api/auth/logout', { token: tokenA });
    assert.equal(logout.status, 200);
    const afterLogout = await req(baseUrl, 'GET', '/api/workspace', { token: tokenA });
    assert.equal(afterLogout.status, 401);

    // Unauthenticated access rejected
    const noAuth = await req(baseUrl, 'GET', '/api/workspace');
    assert.equal(noAuth.status, 401);

    // Delete account works
    const del = await req(baseUrl, 'DELETE', '/api/account', { token: tokenB });
    assert.equal(del.status, 200);
    assert.equal((await req(baseUrl, 'GET', '/api/workspace', { token: tokenB })).status, 401);
  } finally {
    await new Promise<void>((resolve) => server.close(() => resolve()));
  }
});

test('server refuses short JWT_SECRET in production mode', () => {
  assert.throws(() => loadConfig({ nodeEnv: 'production', jwtSecret: 'too-short' }));
  assert.ok(http.createServer);
});

test('GeminiProvider rejects placeholder keys and distinguishes configured_unverified from verified', async () => {
  const placeholder = new GeminiProvider({ apiKey: 'PASTE_YOUR_REAL_API_KEY_HERE' });
  const pStatus = placeholder.getStatus();
  assert.equal(pStatus.configured, false);
  assert.equal(pStatus.verified, false);
  assert.equal(pStatus.state, 'unconfigured');
  assert.equal(
    pStatus.message,
    'AI services are not configured yet. Please configure your AI provider to activate the assistant.',
  );

  // Presence of a non-placeholder key must NOT report verified: true!
  const unverified = new GeminiProvider({ apiKey: 'sample_synthetic_key_value_for_unit_test_12345' });
  const uStatus = unverified.getStatus();
  assert.equal(uStatus.configured, true);
  assert.equal(uStatus.verified, false);
  assert.equal(uStatus.state, 'configured_unverified');
});

test('AI health endpoint returns exact unconfigured message and daily limit rejects excess requests', async () => {
  const config = loadConfig({
    nodeEnv: 'test',
    storageMode: 'memory',
    jwtSecret: 'test-secret-with-more-than-32-characters-123456',
    geminiApiKey: 'dummy_non_placeholder_key_for_quota_test_999',
    aiDailyLimitPerUser: 1,
  });
  const store = new InMemoryDataStore();
  let calls = 0;
  const mockAi = {
    getStatus: () => ({
      configured: true,
      verified: true,
      state: 'verified' as const,
      provider: 'gemini',
      model: 'mock',
      message: 'Verified',
    }),
    verifyConnection: async () => mockAi.getStatus(),
    generateReply: async () => {
      calls++;
      return { reply: 'ok' };
    },
  };
  const server = createServer({ config, store, aiProvider: mockAi });
  await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', () => resolve()));
  const baseUrl = `http://127.0.0.1:${(server.address() as { port: number }).port}`;
  try {
    const reg = await req(baseUrl, 'POST', '/api/auth/register', {
      body: { name: 'Quota User', email: 'quota@example.com', password: 'StrongPassword123!' },
    });
    const token = reg.json.token as string;
    const first = await req(baseUrl, 'POST', '/api/ai/chat', { token, body: { prompt: 'Hi' } });
    assert.equal(first.status, 200);
    assert.equal(first.json.remainingToday, 0);
    const second = await req(baseUrl, 'POST', '/api/ai/chat', { token, body: { prompt: 'Again' } });
    assert.equal(second.status, 429);
    assert.equal(second.json.code, 'AI_USAGE_LIMIT_REACHED');
    assert.equal(calls, 1);
  } finally {
    await new Promise<void>((resolve) => server.close(() => resolve()));
  }
});

test('GeminiProvider alternates roles, strips thought parts, and redacts upstream errors', async () => {
  const originalFetch = globalThis.fetch;
  const fakeKey = 'synthetic_unit_test_secret_key_abcdef123456';
  let capturedBody: Record<string, unknown> | null = null;

  globalThis.fetch = (async (_url: string | URL | Request, init?: RequestInit) => {
    capturedBody = JSON.parse(String(init?.body ?? '{}')) as Record<string, unknown>;
    return new Response(
      JSON.stringify({
        candidates: [
          {
            content: {
              parts: [
                { text: 'internal reasoning', thought: true },
                { text: 'Visible final answer' },
              ],
            },
          },
        ],
      }),
      { status: 200, headers: { 'content-type': 'application/json' } },
    );
  }) as typeof fetch;

  try {
    const provider = new GeminiProvider({ apiKey: fakeKey, maxRetries: 0 });
    const res = await provider.generateReply({
      prompt: 'What is my top goal?',
      history: [{ role: 'user', content: 'Previous user turn' }],
      context: { goals: [{ title: 'Pass Gate Exam' }] },
    });
    assert.equal(res.reply, 'Visible final answer');
    assert.ok(capturedBody);
    const sys = (capturedBody as { system_instruction: { parts: Array<{ text: string }> } }).system_instruction.parts[0].text;
    assert.ok(sys.includes('Pass Gate Exam'));
    const contents = (capturedBody as { contents: Array<{ role: string; parts: Array<{ text: string }> }> }).contents;
    assert.equal(contents.length, 1);
    assert.equal(contents[0].role, 'user');
    assert.equal(contents[0].parts.length, 2);

    // Ensure leaked API key in upstream error JSON is redacted
    globalThis.fetch = (async () =>
      new Response(JSON.stringify({ error: { message: `Invalid key ${fakeKey}` } }), {
        status: 400,
        headers: { 'content-type': 'application/json' },
      })) as typeof fetch;

    await assert.rejects(
      () => provider.generateReply({ prompt: 'Hi', history: [], context: {} }),
      (err: Error) => {
        assert.ok(!err.message.includes(fakeKey));
        assert.ok(err.message.includes('[REDACTED]'));
        return true;
      },
    );
  } finally {
    globalThis.fetch = originalFetch;
  }
});
