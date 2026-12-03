import { createServerClient, parseCookieHeader, serializeCookieHeader } from '@supabase/ssr';
import { createClient } from '@supabase/supabase-js';
import {
  getSupabaseAnonKey,
  getSupabaseServiceRoleKey,
  getSupabaseUrl,
} from './env.js';

export function createSupabaseServerClient(req, res) {
  const supabaseUrl = getSupabaseUrl();
  const supabaseAnonKey = getSupabaseAnonKey();

  if (!supabaseUrl || !supabaseAnonKey) {
    const err = new Error('HNC-CFG-001');
    err.code = 'HNC-CFG-001';
    throw err;
  }

  return createServerClient(supabaseUrl, supabaseAnonKey, {
    cookies: {
      getAll() {
        return parseCookieHeader(req?.headers?.cookie ?? '');
      },
      setAll(cookiesToSet) {
        if (!res || typeof res.setHeader !== 'function') return;
        const existing = res.getHeader('Set-Cookie');
        const currentList = Array.isArray(existing)
          ? [...existing]
          : existing
            ? [String(existing)]
            : [];
        for (const { name, value, options } of cookiesToSet) {
          currentList.push(serializeCookieHeader(name, value, options));
        }
        if (currentList.length > 0) {
          res.setHeader('Set-Cookie', currentList);
        }
      },
    },
  });
}

export function createSupabaseServiceRoleClient() {
  const supabaseUrl = getSupabaseUrl();
  const serviceRoleKey = getSupabaseServiceRoleKey();

  if (!supabaseUrl || !serviceRoleKey) {
    const err = new Error('HNC-CFG-001');
    err.code = 'HNC-CFG-001';
    throw err;
  }

  return createClient(supabaseUrl, serviceRoleKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });
}

export async function resolveAuthenticatedUser(req, res) {
  const authHeader = req?.headers?.authorization || req?.headers?.Authorization || '';
  const bearerMatch = /^Bearer\s+(.+)$/i.exec(String(authHeader).trim());
  const ssrClient = createSupabaseServerClient(req, res);

  if (bearerMatch && bearerMatch[1]) {
    const token = bearerMatch[1].trim();
    const { data, error } = await ssrClient.auth.getUser(token);
    if (!error && data?.user) {
      return { user: data.user, accessToken: token };
    }
  }

  const { data, error } = await ssrClient.auth.getUser();
  if (!error && data?.user) {
    return { user: data.user, accessToken: null };
  }

  return { user: null, accessToken: null };
}

export function readJsonBody(req) {
  if (!req) return Promise.resolve({});
  if (req.body && typeof req.body === 'object') {
    return Promise.resolve(req.body);
  }
  if (typeof req.body === 'string' && req.body.trim()) {
    try {
      return Promise.resolve(JSON.parse(req.body));
    } catch {
      return Promise.resolve({});
    }
  }
  return new Promise((resolve) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 128 * 1024) {
        req.destroy();
      }
    });
    req.on('end', () => {
      if (!raw.trim()) {
        resolve({});
        return;
      }
      try {
        resolve(JSON.parse(raw));
      } catch {
        resolve({});
      }
    });
    req.on('error', () => resolve({}));
  });
}

export function sendJson(res, statusCode, payload) {
  res.statusCode = statusCode;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  res.end(JSON.stringify(payload));
}

export function sendErrorCode(res, statusCode, code) {
  return sendJson(res, statusCode, { code, error: code });
}
