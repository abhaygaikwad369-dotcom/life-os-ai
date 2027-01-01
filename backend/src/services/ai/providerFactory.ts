import { AppConfig } from '../../config/env.js';
import { AiProvider } from './aiProvider.js';
import { GeminiProvider } from './geminiProvider.js';

/**
 * Extensible AI provider factory.
 * Initial provider: Gemini. Additional providers can be registered here
 * without changing Flutter client code or non-AI modules.
 */
export function createAiProvider(config: AppConfig): AiProvider {
  const providerName = (process.env.AI_PROVIDER ?? 'gemini').trim().toLowerCase();
  switch (providerName) {
    case 'gemini':
      return new GeminiProvider({
        apiKey: config.geminiApiKey,
        model: config.geminiModel,
      });
    default:
      throw new Error(`Unsupported AI_PROVIDER "${providerName}". Supported providers: gemini.`);
  }
}
