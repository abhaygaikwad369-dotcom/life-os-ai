import {
  AiChatRequest,
  AiNotConfiguredError,
  AiProvider,
  AiStatus,
  AiUpstreamError,
} from './aiProvider.js';

const UNCONFIGURED_MSG =
  'AI services are not configured yet. Please configure your AI provider to activate the assistant.';

const PLACEHOLDER_PATTERNS = [
  'PASTE_YOUR_REAL_API_KEY',
  'YOUR_ACTUAL_API_KEY',
  'REPLACE_WITH',
  'YOUR_API_KEY',
  'CHANGEME',
  'PLACEHOLDER',
];

export function isUsableApiKey(raw: string): boolean {
  const key = raw.trim();
  if (key.length < 16) return false;
  const upper = key.toUpperCase();
  if (PLACEHOLDER_PATTERNS.some((p) => upper.includes(p))) return false;
  if (key.includes('<') || key.includes('>')) return false;
  return true;
}

const SYSTEM_INSTRUCTION = `You are LIFE OS AI, a personal productivity and life management assistant.
STRICT RULES:
1. Never fabricate user progress, habit counts, goals, dates, or financial numbers.
2. Only cite metrics explicitly present in the AUTHORIZED_USER_CONTEXT JSON.
3. Clearly distinguish between (a) recorded data, (b) calculated results, and (c) AI recommendations.
4. Provide general wellness suggestions only — never medical diagnoses.
5. Never promise guaranteed financial returns or outcomes.
6. If data required to answer a question is missing from the context, state clearly what is missing.`;

export class GeminiProvider implements AiProvider {
  private readonly apiKey: string;
  private readonly model: string;
  private readonly timeoutMs: number;
  private readonly maxRetries: number;
  private lastVerified = false;
  private lastError: string | null = null;

  constructor(options: { apiKey: string; model?: string; timeoutMs?: number; maxRetries?: number }) {
    const trimmed = options.apiKey.trim();
    this.apiKey = isUsableApiKey(trimmed) ? trimmed : '';
    this.model = (options.model ?? 'gemini-2.5-flash').trim();
    this.timeoutMs = options.timeoutMs ?? 25_000;
    this.maxRetries = options.maxRetries ?? 2;
  }

  getStatus(): AiStatus {
    if (!this.apiKey) {
      return {
        configured: false,
        verified: false,
        state: 'unconfigured',
        provider: 'gemini',
        model: this.model,
        message: UNCONFIGURED_MSG,
      };
    }
    if (this.lastError) {
      return {
        configured: true,
        verified: false,
        state: 'error',
        provider: 'gemini',
        model: this.model,
        message: this.lastError,
      };
    }
    if (this.lastVerified) {
      return {
        configured: true,
        verified: true,
        state: 'verified',
        provider: 'gemini',
        model: this.model,
        message: `Gemini API connected and verified (${this.model}).`,
      };
    }
    return {
      configured: true,
      verified: false,
      state: 'configured_unverified',
      provider: 'gemini',
      model: this.model,
      message: `GEMINI_API_KEY is present on the backend (${this.model}), but live connectivity has not been verified yet. Run Verify Connection to confirm.`,
    };
  }

  async verifyConnection(): Promise<AiStatus> {
    if (!this.apiKey) {
      return this.getStatus();
    }
    try {
      await this.generateReply({
        prompt: 'Reply with the single word OK.',
        history: [],
        context: { purpose: 'connectivity_verification' },
      });
      this.lastVerified = true;
      this.lastError = null;
      return this.getStatus();
    } catch (err) {
      this.lastVerified = false;
      this.lastError =
        err instanceof Error
          ? `Gemini verification failed: ${err.message}`
          : 'Gemini verification failed.';
      return this.getStatus();
    }
  }

  async generateReply(req: AiChatRequest): Promise<{ reply: string; usage?: Record<string, unknown> }> {
    if (!this.apiKey) {
      throw new AiNotConfiguredError(UNCONFIGURED_MSG);
    }

    const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(this.model)}:generateContent`;
    const systemText = `${SYSTEM_INSTRUCTION}\n\nAUTHORIZED_USER_CONTEXT (recorded data only):\n${JSON.stringify(req.context ?? {})}`;

    const rawTurns: Array<{ role: 'user' | 'model'; text: string }> = [
      ...req.history.slice(-12).map((m) => ({
        role: (m.role === 'assistant' ? 'model' : 'user') as 'user' | 'model',
        text: m.content.slice(0, 4000),
      })),
      { role: 'user', text: req.prompt.slice(0, 4000) },
    ];

    // Ensure strict alternating roles starting with a user turn.
    const contents: Array<{ role: 'user' | 'model'; parts: Array<{ text: string }> }> = [];
    for (const turn of rawTurns) {
      if (!turn.text.trim()) continue;
      if (contents.length === 0 && turn.role !== 'user') continue;
      const prev = contents[contents.length - 1];
      if (prev && prev.role === turn.role) {
        prev.parts.push({ text: turn.text });
      } else {
        contents.push({ role: turn.role, parts: [{ text: turn.text }] });
      }
    }

    const body = JSON.stringify({
      system_instruction: { parts: [{ text: systemText }] },
      contents,
      generationConfig: {
        temperature: 0.4,
        maxOutputTokens: 1200,
      },
    });

    let lastErr: unknown;
    for (let attempt = 0; attempt <= this.maxRetries; attempt++) {
      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), this.timeoutMs);
      try {
        const res = await fetch(endpoint, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': this.apiKey,
          },
          body,
          signal: controller.signal,
        });
        clearTimeout(timer);

        if (res.status === 429 || res.status >= 500) {
          lastErr = new AiUpstreamError('AI_UPSTREAM_RETRYABLE', `Gemini returned HTTP ${res.status}`, 502);
          if (attempt < this.maxRetries) {
            await new Promise((r) => setTimeout(r, 400 * (attempt + 1)));
            continue;
          }
          this.lastVerified = false;
          this.lastError = `Gemini temporarily unavailable (HTTP ${res.status}).`;
          throw lastErr;
        }
        if (!res.ok) {
          let detail = '';
          try {
            const errJson = (await res.json()) as { error?: { message?: string } };
            const rawMsg = errJson?.error?.message?.trim() ?? '';
            if (rawMsg) {
              const redacted = this.apiKey ? rawMsg.split(this.apiKey).join('[REDACTED]') : rawMsg;
              detail = `: ${redacted.slice(0, 200)}`;
            }
          } catch {
            // Non-JSON upstream error body; fall back to HTTP status only.
          }
          this.lastVerified = false;
          this.lastError = `Gemini rejected the request (HTTP ${res.status})${detail}. Verify GEMINI_API_KEY and model name.`;
          throw new AiUpstreamError('AI_REQUEST_FAILED', this.lastError, 502);
        }

        const json = (await res.json()) as {
          candidates?: Array<{ content?: { parts?: Array<{ text?: string; thought?: boolean }> } }>;
          usageMetadata?: Record<string, unknown>;
        };
        const replyText =
          json.candidates?.[0]?.content?.parts
            ?.filter((p) => !p.thought)
            .map((p) => p.text ?? '')
            .join('')
            .trim() ?? '';
        if (!replyText) {
          throw new AiUpstreamError('AI_EMPTY_RESPONSE', 'Gemini returned an empty response.', 502);
        }
        this.lastVerified = true;
        this.lastError = null;
        return { reply: replyText, usage: json.usageMetadata };
      } catch (err) {
        clearTimeout(timer);
        if (err instanceof AiUpstreamError || err instanceof AiNotConfiguredError) {
          lastErr = err;
          if (
            attempt === this.maxRetries ||
            !(err instanceof AiUpstreamError) ||
            err.code !== 'AI_UPSTREAM_RETRYABLE'
          ) {
            throw err;
          }
        } else if ((err as { name?: string })?.name === 'AbortError') {
          this.lastError = 'Gemini API request timed out.';
          lastErr = new AiUpstreamError('AI_TIMEOUT', this.lastError, 504);
          if (attempt === this.maxRetries) throw lastErr;
        } else {
          this.lastVerified = false;
          this.lastError = 'Unable to reach Gemini API.';
          throw new AiUpstreamError('AI_NETWORK_ERROR', this.lastError, 502);
        }
      }
    }
    throw lastErr ?? new AiUpstreamError('AI_UNKNOWN', 'AI request failed.', 502);
  }
}
