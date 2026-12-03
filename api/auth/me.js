import {
  createSupabaseServerClient,
  resolveAuthenticatedUser,
  sendErrorCode,
  sendJson,
} from '../../supabase/server.js';

export default async function handler(req, res) {
  if (req.method !== 'GET') {
    return sendErrorCode(res, 405, 'HNC-REQ-405');
  }

  try {
    const { user } = await resolveAuthenticatedUser(req, res);
    if (!user) {
      return sendErrorCode(res, 401, 'HNC-AUTH-007');
    }

    const ssrClient = createSupabaseServerClient(req, res);
    const { data: profile } = await ssrClient
      .from('profiles')
      .select('*')
      .eq('id', user.id)
      .maybeSingle();

    let globalRank = null;
    if (profile && Number(profile.best_survival_seconds ?? 0) > 0) {
      const { count } = await ssrClient
        .from('profiles')
        .select('id', { count: 'exact', head: true })
        .gt('best_survival_seconds', profile.best_survival_seconds);
      globalRank = (count ?? 0) + 1;
    }

    const username =
      profile?.username ||
      user.user_metadata?.username ||
      (user.email ? user.email.split('@')[0] : 'forajido');

    return sendJson(res, 200, {
      user: {
        id: user.id,
        email: user.email,
        username,
      },
      profile: profile ?? null,
      globalRank,
    });
  } catch (err) {
    return sendErrorCode(
      res,
      err?.code === 'HNC-CFG-001' ? 503 : 500,
      err?.code || 'HNC-AUTH-500',
    );
  }
}
