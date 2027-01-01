export interface AppConfig {
  port: number;
  nodeEnv: string;
  corsOrigins: string[];
  jwtSecret: string;
  storageMode: 'postgres' | 'memory';
  databaseUrl: string;
  geminiApiKey: string;
  geminiModel: string;
  rateLimitMaxPerMin: number;
  aiDailyLimitPerUser: number;
}

export function loadConfig(overrides: Partial<AppConfig> = {}): AppConfig {
  const nodeEnv = overrides.nodeEnv ?? process.env.NODE_ENV ?? 'development';
  const jwtSecret = overrides.jwtSecret ?? process.env.JWT_SECRET ?? '';
  if (nodeEnv === 'production' && jwtSecret.length < 32) {
    throw new Error('JWT_SECRET must be set to at least 32 characters in production.');
  }
  const storageRaw = (overrides.storageMode ?? process.env.STORAGE_MODE ?? 'postgres').toLowerCase();
  const storageMode: 'postgres' | 'memory' = storageRaw === 'memory' ? 'memory' : 'postgres';
  const corsRaw = process.env.CORS_ORIGIN ?? 'http://localhost:3000,http://localhost:8081';

  return {
    port: overrides.port ?? Number(process.env.PORT ?? 8080),
    nodeEnv,
    corsOrigins: overrides.corsOrigins ?? corsRaw.split(',').map((s) => s.trim()).filter(Boolean),
    jwtSecret: jwtSecret || 'dev-only-ephemeral-secret-do-not-use-in-prod-0000',
    storageMode,
    databaseUrl: overrides.databaseUrl ?? process.env.DATABASE_URL ?? '',
    geminiApiKey: overrides.geminiApiKey ?? (process.env.GEMINI_API_KEY ?? '').trim(),
    geminiModel: overrides.geminiModel ?? (process.env.GEMINI_MODEL ?? 'gemini-2.5-flash').trim(),
    rateLimitMaxPerMin: overrides.rateLimitMaxPerMin ?? Number(process.env.RATE_LIMIT_MAX ?? 90),
    aiDailyLimitPerUser: overrides.aiDailyLimitPerUser ?? Number(process.env.AI_DAILY_LIMIT_PER_USER ?? 50),
  };
}
