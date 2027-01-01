import fs from 'node:fs';
import path from 'node:path';

/**
 * Minimal, dependency-free .env loader.
 * - Never overwrites variables already present in process.env.
 * - Never logs secret values.
 */
export function loadDotEnv(filePath?: string): { loaded: boolean; path: string } {
  const candidates = filePath
    ? [filePath]
    : [
        path.resolve(process.cwd(), '.env'),
        path.resolve(process.cwd(), '../.env'),
      ];

  for (const candidate of candidates) {
    if (!fs.existsSync(candidate)) continue;
    const content = fs.readFileSync(candidate, 'utf8');
    for (const rawLine of content.split(/\r?\n/)) {
      const line = rawLine.trim();
      if (!line || line.startsWith('#')) continue;
      const eq = line.indexOf('=');
      if (eq <= 0) continue;
      const key = line.slice(0, eq).trim();
      if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(key)) continue;
      if (Object.prototype.hasOwnProperty.call(process.env, key)) continue;
      let val = line.slice(eq + 1).trim();
      if (
        (val.startsWith('"') && val.endsWith('"')) ||
        (val.startsWith("'") && val.endsWith("'"))
      ) {
        val = val.slice(1, -1);
      }
      process.env[key] = val;
    }
    return { loaded: true, path: candidate };
  }
  return { loaded: false, path: candidates[0] };
}
