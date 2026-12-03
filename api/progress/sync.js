import {
  createSupabaseServiceRoleClient,
  readJsonBody,
  resolveAuthenticatedUser,
  sendErrorCode,
  sendJson,
} from '../../supabase/server.js';

function clampInt(value, min, max) {
  const num = Number(value);
  if (!Number.isFinite(num)) return min;
  return Math.max(min, Math.min(max, Math.round(num)));
}

/**
 * POST /api/progress/sync
 * Saves cross-platform player progression (`cloud_save_data` + `total_coins` +
 * unlocked counts) safely on the server using `SUPABASE_SERVICE_ROLE_KEY`.
 */
export default async function handler(req, res) {
  if (req.method !== 'POST') {
    return sendErrorCode(res, 405, 'HNC-REQ-405');
  }

  try {
    const { user } = await resolveAuthenticatedUser(req, res);
    if (!user) {
      return sendErrorCode(res, 401, 'HNC-SAVE-001');
    }

    const body = await readJsonBody(req);
    const rawSave =
      body.cloudSaveData && typeof body.cloudSaveData === 'object'
        ? body.cloudSaveData
        : {};

    const totalGold = clampInt(rawSave.totalGold, 0, 999999999);
    const unlockedList = Array.isArray(rawSave.unlockedCharacters)
      ? rawSave.unlockedCharacters.map(String).slice(0, 29)
      : ['arturo_morgan'];
    const achievementsList = Array.isArray(rawSave.unlockedAchievements)
      ? rawSave.unlockedAchievements.map(String).slice(0, 40)
      : [];
    const selectedCharId =
      String(rawSave.selectedCharacter ?? 'arturo_morgan')
        .trim()
        .replace(/[^a-z0-9_]/gi, '')
        .slice(0, 48) || 'arturo_morgan';

    const adminClient = createSupabaseServiceRoleClient();
    const { data: existingProfile } = await adminClient
      .from('profiles')
      .select('*')
      .eq('id', user.id)
      .maybeSingle();

    const nextTotalCoins = Math.max(
      Number(existingProfile?.total_coins ?? 0),
      Number(existingProfile?.total_gold_earned ?? 0),
      totalGold,
    );

    const { data: updated, error } = await adminClient
      .from('profiles')
      .update({
        favorite_character_id: selectedCharId,
        total_coins: nextTotalCoins,
        unlocked_characters_count: Math.max(
          Number(existingProfile?.unlocked_characters_count ?? 1),
          Math.max(1, Math.min(29, unlockedList.length)),
        ),
        achievements_unlocked_count: Math.max(
          Number(existingProfile?.achievements_unlocked_count ?? 0),
          achievementsList.length,
        ),
        cloud_save_data: rawSave,
      })
      .eq('id', user.id)
      .select('*')
      .maybeSingle();

    if (error) {
      return sendErrorCode(res, 500, 'HNC-SAVE-500');
    }

    return sendJson(res, 200, {
      ok: true,
      savedAt: new Date().toISOString(),
      profile: updated ?? null,
    });
  } catch (err) {
    return sendErrorCode(
      res,
      err?.code === 'HNC-CFG-001' ? 503 : 500,
      err?.code || 'HNC-SAVE-500',
    );
  }
}
