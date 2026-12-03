import {
  createSupabaseServerClient,
  createSupabaseServiceRoleClient,
  readJsonBody,
  sendErrorCode,
  sendJson,
} from '../../supabase/server.js';

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    return sendErrorCode(res, 405, 'HNC-REQ-405');
  }

  try {
    const body = await readJsonBody(req);
    const identifier = String(body.email ?? body.identifier ?? '').trim();
    const password = String(body.password ?? '');

    if (!identifier || !password) {
      return sendErrorCode(res, 400, 'HNC-AUTH-008');
    }

    const ssrClient = createSupabaseServerClient(req, res);
    let adminClient = null;
    try {
      adminClient = createSupabaseServiceRoleClient();
    } catch {
      adminClient = null;
    }

    let resolvedEmail = identifier;
    if (!identifier.includes('@')) {
      if (!adminClient) {
        return sendErrorCode(res, 400, 'HNC-AUTH-002');
      }
      const { data: matchedProfile } = await adminClient
        .from('profiles')
        .select('id, username')
        .ilike('username', identifier)
        .maybeSingle();

      if (!matchedProfile?.id) {
        return sendErrorCode(res, 401, 'HNC-AUTH-006');
      }
      const { data: userLookup } = await adminClient.auth.admin.getUserById(
        matchedProfile.id,
      );
      if (!userLookup?.user?.email) {
        return sendErrorCode(res, 401, 'HNC-AUTH-006');
      }
      resolvedEmail = userLookup.user.email;
    }

    const { data, error } = await ssrClient.auth.signInWithPassword({
      email: resolvedEmail.toLowerCase(),
      password,
    });

    if (error || !data?.session || !data?.user) {
      return sendErrorCode(res, 401, 'HNC-AUTH-006');
    }

    const reader = adminClient ?? ssrClient;
    const { data: profile } = await reader
      .from('profiles')
      .select('*')
      .eq('id', data.user.id)
      .maybeSingle();

    const fallbackUsername =
      profile?.username ||
      data.user.user_metadata?.username ||
      (data.user.email ? data.user.email.split('@')[0] : 'forajido');

    return sendJson(res, 200, {
      user: {
        id: data.user.id,
        email: data.user.email,
        username: fallbackUsername,
      },
      profile: profile ?? null,
      accessToken: data.session.access_token,
      refreshToken: data.session.refresh_token,
      expiresAt: data.session.expires_at,
    });
  } catch (err) {
    return sendErrorCode(
      res,
      err?.code === 'HNC-CFG-001' ? 503 : 500,
      err?.code || 'HNC-AUTH-500',
    );
  }
}
