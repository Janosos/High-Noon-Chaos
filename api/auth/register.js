import {
  createSupabaseServerClient,
  createSupabaseServiceRoleClient,
  readJsonBody,
  sendErrorCode,
  sendJson,
} from '../../supabase/server.js';

const USERNAME_REGEX = /^[A-Za-z0-9_.-]{3,24}$/;

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    return sendErrorCode(res, 405, 'HNC-REQ-405');
  }

  try {
    const body = await readJsonBody(req);
    const username = String(body.username ?? '').trim();
    const email = String(body.email ?? '').trim().toLowerCase();
    const password = String(body.password ?? '');

    if (!USERNAME_REGEX.test(username)) {
      return sendErrorCode(res, 400, 'HNC-AUTH-001');
    }
    if (!email || !email.includes('@') || !email.includes('.')) {
      return sendErrorCode(res, 400, 'HNC-AUTH-002');
    }
    if (password.length < 6) {
      return sendErrorCode(res, 400, 'HNC-AUTH-003');
    }

    const adminClient = createSupabaseServiceRoleClient();
    const ssrClient = createSupabaseServerClient(req, res);

    // 1. Strict case-insensitive duplicate username check
    const { data: existingProfile } = await adminClient
      .from('profiles')
      .select('id, username')
      .ilike('username', username)
      .maybeSingle();

    if (existingProfile) {
      return sendErrorCode(res, 409, 'HNC-AUTH-004');
    }

    // 2. Create user with username metadata (DB trigger also enforces HNC-AUTH-004)
    const { data: created, error: createError } =
      await adminClient.auth.admin.createUser({
        email,
        password,
        email_confirm: true,
        user_metadata: { username },
      });

    if (createError || !created?.user) {
      const msg = createError?.message ?? '';
      if (/HNC-AUTH-004|profiles_username/i.test(msg)) {
        return sendErrorCode(res, 409, 'HNC-AUTH-004');
      }
      if (/already|exists|registered/i.test(msg)) {
        return sendErrorCode(res, 409, 'HNC-AUTH-005');
      }
      return sendErrorCode(res, 400, 'HNC-AUTH-500');
    }

    // Ensure profile row exists with exact chosen username (never overwriting another user's username)
    const { error: upsertErr } = await adminClient.from('profiles').upsert(
      {
        id: created.user.id,
        username,
      },
      { onConflict: 'id' },
    );

    if (upsertErr) {
      await adminClient.auth.admin.deleteUser(created.user.id);
      return sendErrorCode(res, 409, 'HNC-AUTH-004');
    }

    const { data: signInData, error: signInError } =
      await ssrClient.auth.signInWithPassword({ email, password });

    if (signInError || !signInData?.session) {
      return sendJson(res, 200, {
        requiresLogin: true,
        user: {
          id: created.user.id,
          email: created.user.email,
          username,
        },
      });
    }

    const { data: profile } = await adminClient
      .from('profiles')
      .select('*')
      .eq('id', created.user.id)
      .maybeSingle();

    return sendJson(res, 200, {
      user: {
        id: created.user.id,
        email: created.user.email,
        username: profile?.username ?? username,
      },
      profile: profile ?? null,
      accessToken: signInData.session.access_token,
      refreshToken: signInData.session.refresh_token,
      expiresAt: signInData.session.expires_at,
    });
  } catch (err) {
    return sendErrorCode(
      res,
      err?.code === 'HNC-CFG-001' ? 503 : 500,
      err?.code || 'HNC-AUTH-500',
    );
  }
}
