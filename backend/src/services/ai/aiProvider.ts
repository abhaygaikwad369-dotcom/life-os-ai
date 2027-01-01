export type AiHealthState =
  | 'unconfigured'
  | 'configured_unverified'
  | 'verified'
  | 'error';

export interface AiStatus {
  configured: boolean;
  verified: boolean;
  state: AiHealthState;
  provider: string;
  model: string;
  message: string;
}

export interface AiChatRequest {
  prompt: string;
  history: Array<{ role: 'user' | 'assistant'; content: string }>;
  context: Record<string, unknown>;
}

export interface AiProvider {
  getStatus(): AiStatus;
  verifyConnection(): Promise<AiStatus>;
  generateReply(req: AiChatRequest): Promise<{ reply: string; usage?: Record<string, unknown> }>;
}

export class AiNotConfiguredError extends Error {
  readonly code = 'AI_NOT_CONFIGURED';
  readonly statusCode = 503;

  constructor(message = 'AI services are not configured yet. Please configure your AI provider to activate the assistant.') {
    super(message);
    this.name = 'AiNotConfiguredError';
  }
}

export class AiUpstreamError extends Error {
  readonly code: string;
  readonly statusCode: number;

  constructor(code: string, message: string, statusCode = 502) {
    super(message);
    this.code = code;
    this.statusCode = statusCode;
    this.name = 'AiUpstreamError';
  }
}
