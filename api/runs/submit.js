import {
  createSupabaseServiceRoleClient,
  readJsonBody,
  resolveAuthenticatedUser,
  sendErrorCode,
  sendJson,
} from '../../supabase/server.js';

const MAX_SURVIVAL_SECONDS = 7200;

function clampInt(value, min, max) {
  const num = Number(value);
  if (!Number.isFinite(num)) return min;
  return Math.max(min, Math.min(max, Math.round(num)));
}

function clampFloat(value, min, max) {
  const num = Number(value);
  if (!Number.isFinite(num)) return min;
  return Math.max(min, Math.min(max, Math.round(num * 100) / 100));
}

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    return sendErrorCode(res, 405, 'HNC-REQ-405');
  }

  try {
    const { user } = await resolveAuthenticatedUser(req, res);
    if (!user) {
      return sendErrorCode(res, 401, 'HNC-RUN-001');
    }

    const body = await readJsonBody(req);
    const survivalSeconds = clampFloat(
      body.survivalSeconds,
      0,
      MAX_SURVIVAL_SECONDS,
    );

    const maxPlausibleKills = Math.max(40, Math.ceil(survivalSeconds * 28) + 150);
    const maxPlausibleGold = Math.max(100, Math.ceil(survivalSeconds * 45) + 1000);
    const maxPlausibleTokens = Math.max(10, Math.ceil(survivalSeconds / 15) + 40);
    const maxPlausibleBosses = Math.max(1, Math.floor(survivalSeconds / 60) + 4);
    const maxPlausibleLevel = Math.max(5, Math.ceil(survivalSeconds / 2) + 20);

    const characterId =
      String(body.characterId ?? 'arturo_morgan')
        .trim()
        .replace(/[^a-z0-9_]/gi, '')
        .slice(0, 48) || 'arturo_morgan';
    const characterName =
      String(body.characterName ?? 'Arthur Morgan').trim().slice(0, 48) ||
      'Arthur Morgan';

    const kills = clampInt(body.kills, 0, maxPlausibleKills);
    const playerLevel = clampInt(body.playerLevel, 1, maxPlausibleLevel);
    const goldEarned = clampInt(body.goldEarned, 0, maxPlausibleGold);
    const tokensEarned = clampInt(body.tokensEarned, 0, maxPlausibleTokens);
    const bossesDefeated = clampInt(body.bossesDefeated, 0, maxPlausibleBosses);
    const weaponsEvolved = clampInt(body.weaponsEvolved, 0, 8);
    const victory = Boolean(body.victory) && survivalSeconds >= 30;
    const voluntaryRetreat = Boolean(body.voluntaryRetreat);
    const unlockedCharactersCount = clampInt(
      body.unlockedCharactersCount,
      1,
      29,
    );
    const achievementsUnlockedCount = clampInt(
      body.achievementsUnlockedCount,
      0,
      30,
    );
    const totalWalletCoins = clampInt(body.totalWalletCoins, 0, 999999999);
    const cloudSaveData =
      body.cloudSaveData && typeof body.cloudSaveData === 'object'
        ? body.cloudSaveData
        : null;

    const adminClient = createSupabaseServiceRoleClient();

    const { data: rpcResult, error: rpcError } = await adminClient.rpc(
      'record_verified_run',
      {
        p_user_id: user.id,
        p_character_id: characterId,
        p_character_name: characterName,
        p_survival_seconds: survivalSeconds,
        p_kills: kills,
        p_player_level: playerLevel,
        p_gold_earned: goldEarned,
        p_tokens_earned: tokensEarned,
        p_bosses_defeated: bossesDefeated,
        p_weapons_evolved: weaponsEvolved,
        p_victory: victory,
        p_voluntary_retreat: voluntaryRetreat,
        p_unlocked_characters_count: unlockedCharactersCount,
        p_achievements_unlocked_count: achievementsUnlockedCount,
        p_total_wallet_coins: totalWalletCoins,
        p_cloud_save_data: cloudSaveData,
      },
    );

    if (!rpcError && rpcResult) {
      return sendJson(res, 200, {
        ok: true,
        runId: rpcResult.run_id,
        globalRank: Number(rpcResult.global_rank ?? 1),
        profile: rpcResult.profile ?? null,
      });
    }

    // Fallback direct write via service_role if RPC signature was not updated yet
    const { data: existingProfile } = await adminClient
      .from('profiles')
      .select('*')
      .eq('id', user.id)
      .maybeSingle();

    const { data: insertedRun, error: runErr } = await adminClient
      .from('match_runs')
      .insert({
        user_id: user.id,
        character_id: characterId,
        character_name: characterName,
        survival_seconds: survivalSeconds,
        kills,
        player_level: playerLevel,
        gold_earned: goldEarned,
        tokens_earned: tokensEarned,
        bosses_defeated: bossesDefeated,
        weapons_evolved: weaponsEvolved,
        victory,
        voluntary_retreat: voluntaryRetreat,
      })
      .select('id')
      .single();

    if (runErr) {
      return sendErrorCode(res, 500, 'HNC-RUN-500');
    }

    const prevBestSurv = Number(existingProfile?.best_survival_seconds ?? 0);
    const isNewSurvBest = survivalSeconds >= prevBestSurv;

    const updatedPayload = {
      id: user.id,
      username:
          existingProfile?.username ||
          user.user_metadata?.username ||
          `vaquero_${String(user.id).replace(/-/g, '').slice(0, 8)}`,
      favorite_character_id: characterId,
      favorite_character_name: characterName,
      survival_character_id: isNewSurvBest
        ? characterId
        : (existingProfile?.survival_character_id || characterId),
      survival_character_name: isNewSurvBest
        ? characterName
        : (existingProfile?.survival_character_name || characterName),
      survival_run_max_level: isNewSurvBest
        ? playerLevel
        : Number(existingProfile?.survival_run_max_level ?? playerLevel),
      best_survival_seconds: Math.max(prevBestSurv, survivalSeconds),
      best_run_kills: Math.max(
        Number(existingProfile?.best_run_kills ?? 0),
        kills,
      ),
      best_player_level: Math.max(
        Number(existingProfile?.best_player_level ?? 1),
        playerLevel,
      ),
      total_kills: Number(existingProfile?.total_kills ?? 0) + kills,
      total_runs: Number(existingProfile?.total_runs ?? 0) + 1,
      total_victories:
        Number(existingProfile?.total_victories ?? 0) + (victory ? 1 : 0),
      total_gold_earned:
        Number(existingProfile?.total_gold_earned ?? 0) + goldEarned,
      total_coins: Math.max(
        Number(existingProfile?.total_coins ?? 0) + goldEarned,
        totalWalletCoins,
        Number(existingProfile?.total_gold_earned ?? 0) + goldEarned,
      ),
      total_tokens_earned:
        Number(existingProfile?.total_tokens_earned ?? 0) + tokensEarned,
      total_bosses_defeated:
        Number(existingProfile?.total_bosses_defeated ?? 0) + bossesDefeated,
      total_weapons_evolved:
        Number(existingProfile?.total_weapons_evolved ?? 0) + weaponsEvolved,
      unlocked_characters_count: Math.max(
        Number(existingProfile?.unlocked_characters_count ?? 1),
        unlockedCharactersCount,
      ),
      achievements_unlocked_count: Math.max(
        Number(existingProfile?.achievements_unlocked_count ?? 0),
        achievementsUnlockedCount,
      ),
      ...(cloudSaveData ? { cloud_save_data: cloudSaveData } : {}),
    };

    const { data: savedProfile, error: profErr } = await adminClient
      .from('profiles')
      .upsert(updatedPayload, { onConflict: 'id' })
      .select('*')
      .single();

    if (profErr) {
      return sendErrorCode(res, 500, 'HNC-RUN-500');
    }

    const { count } = await adminClient
      .from('profiles')
      .select('id', { count: 'exact', head: true })
      .gt('best_survival_seconds', savedProfile.best_survival_seconds);

    return sendJson(res, 200, {
      ok: true,
      runId: insertedRun?.id ?? null,
      globalRank: (count ?? 0) + 1,
      profile: savedProfile,
    });
  } catch (err) {
    return sendErrorCode(
      res,
      err?.code === 'HNC-CFG-001' ? 503 : 500,
      err?.code || 'HNC-RUN-500',
    );
  }
}
