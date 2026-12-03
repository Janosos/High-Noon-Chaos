import { getSupabaseAnonKey, getSupabaseUrl } from '../supabase/env.js';
import { sendErrorCode, sendJson } from '../supabase/server.js';

export default async function handler(req, res) {
  if (req.method !== 'GET') {
    return sendErrorCode(res, 405, 'HNC-REQ-405');
  }

  const supabaseUrl = getSupabaseUrl();
  const supabaseAnonKey = getSupabaseAnonKey();

  return sendJson(res, 200, {
    configured: Boolean(supabaseUrl && supabaseAnonKey),
    supabaseUrl,
    supabaseAnonKey,
  });
}
