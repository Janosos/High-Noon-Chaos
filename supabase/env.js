import fs from 'node:fs';
import path from 'node:path';

let localEnvLoaded = false;

/**
 * Loads `.env.local` in local Node development if variables are not already
 * injected by Vercel runtime. Never overrides real runtime environment variables.
 */
export function ensureLocalEnvLoaded() {
  if (localEnvLoaded) return;
  localEnvLoaded = true;
  try {
    const envPath = path.resolve(process.cwd(), '.env.local');
    if (!fs.existsSync(envPath)) return;
    const raw = fs.readFileSync(envPath, 'utf8');
    for (const line of raw.split(/\r?\n/)) {
      const trimmed = line.trim();
      if (!trimmed || trimmed.startsWith('#')) continue;
      const eqIdx = trimmed.indexOf('=');
      if (eqIdx <= 0) continue;
      const key = trimmed.slice(0, eqIdx).trim();
      let val = trimmed.slice(eqIdx + 1).trim();
      if (
        (val.startsWith('"') && val.endsWith('"')) ||
        (val.startsWith("'") && val.endsWith("'"))
      ) {
        val = val.slice(1, -1);
      }
      if (!process.env[key] && val && val !== '[SENSITIVE]') {
        process.env[key] = val;
      }
    }
  } catch {
    // Ignore file-system errors in restricted serverless sandboxes
  }
}

function cleanEnvValue(value) {
  if (!value || typeof value !== 'string') return '';
  const trimmed = value.trim();
  if (!trimmed || trimmed === '[SENSITIVE]') return '';
  return trimmed;
}

function firstValidEnv(keys) {
  ensureLocalEnvLoaded();
  for (const key of keys) {
    const val = cleanEnvValue(process.env[key]);
    if (val) return val;
  }
  return '';
}

/**
 * Public Supabase URL from `.env.local` / Vercel Supabase integration:
 * checks `NEXT_PUBLIC_SUPABASE_URL` and `SUPABASE_URL`.
 */
export function getSupabaseUrl() {
  return firstValidEnv(['NEXT_PUBLIC_SUPABASE_URL', 'SUPABASE_URL']);
}

/**
 * Public Supabase Anon / Publishable key from `.env.local` / Vercel:
 * checks `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `SUPABASE_ANON_KEY`,
 * `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, and `SUPABASE_PUBLISHABLE_KEY`.
 */
export function getSupabaseAnonKey() {
  return firstValidEnv([
    'NEXT_PUBLIC_SUPABASE_ANON_KEY',
    'SUPABASE_ANON_KEY',
    'NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY',
    'SUPABASE_PUBLISHABLE_KEY',
  ]);
}

/**
 * Server-only Supabase Service Role key from `.env.local` / Vercel:
 * checks `SUPABASE_SERVICE_ROLE_KEY` and `SUPABASE_SECRET_KEY`.
 * NEVER expose this value to the client!
 */
export function getSupabaseServiceRoleKey() {
  return firstValidEnv(['SUPABASE_SERVICE_ROLE_KEY', 'SUPABASE_SECRET_KEY']);
}
