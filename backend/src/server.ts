import { createServer } from './app.js';
import { loadDotEnv } from './config/dotenv.js';
import { loadConfig } from './config/env.js';
import { InMemoryDataStore, PostgresDataStore } from './db/store.js';
import { createAiProvider } from './services/ai/providerFactory.js';

const envInfo = loadDotEnv();
const config = loadConfig();

const store =
  config.storageMode === 'memory'
    ? (() => {
        console.warn('[WARN] Running with STORAGE_MODE=memory (ephemeral dev mode — NOT persistent PostgreSQL).');
        return new InMemoryDataStore();
      })()
    : (() => {
        if (!config.databaseUrl) {
          throw new Error('DATABASE_URL must be set when STORAGE_MODE=postgres.');
        }
        return new PostgresDataStore(config.databaseUrl);
      })();

const aiProvider = createAiProvider(config);

const server = createServer({ config, store, aiProvider });
server.listen(config.port, async () => {
  const aiStatus = aiProvider.getStatus();
  const dbReady = await store.ping();
  // Safe startup summary — NEVER logs secret keys or database passwords.
  console.log(
    JSON.stringify({
      event: 'server_started',
      service: 'LIFE OS AI Backend',
      port: config.port,
      nodeEnv: config.nodeEnv,
      dotenvLoaded: envInfo.loaded,
      storageMode: config.storageMode,
      databaseReady: dbReady,
      aiConfigured: aiStatus.configured,
      aiVerified: aiStatus.verified,
      aiState: aiStatus.state,
      aiProvider: aiStatus.provider,
      aiModel: aiStatus.model,
      aiDailyLimitPerUser: config.aiDailyLimitPerUser,
    }),
  );
});

for (const sig of ['SIGINT', 'SIGTERM'] as const) {
  process.on(sig, async () => {
    server.close();
    await store.close();
    process.exit(0);
  });
}
