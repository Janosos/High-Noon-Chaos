import {
  createSupabaseServerClient,
  sendErrorCode,
  sendJson,
} from '../../supabase/server.js';

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    return sendErrorCode(res, 405, 'HNC-REQ-405');
  }

  try {
    const ssrClient = createSupabaseServerClient(req, res);
    await ssrClient.auth.signOut();
  } catch {
    // Ignore if already signed out
  }

  return sendJson(res, 200, { ok: true });
}
