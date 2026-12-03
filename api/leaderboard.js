import {
  createSupabaseServerClient,
  sendErrorCode,
  sendJson,
} from '../supabase/server.js';

/**
 * GET /api/leaderboard?sort=survival|kills|coins&limit=50
 * Reads the Global Top 50 Ranking for Supervivencia, Bajas, or Monedas.
 */
export default async function handler(req, res) {
  if (req.method !== 'GET') {
    return sendErrorCode(res, 405, 'HNC-REQ-405');
  }

  try {
    const urlObj = new URL(req.url || '/api/leaderboard', 'http://localhost');
    const sortParam = (urlObj.searchParams.get('sort') || 'survival').toLowerCase();
    const rawLimit = Number(urlObj.searchParams.get('limit') || 50);
    const limit = Number.isFinite(rawLimit)
      ? Math.max(1, Math.min(50, Math.round(rawLimit)))
      : 50;

    const supabase = createSupabaseServerClient(req, res);

    let query = supabase
      .from('profiles')
      .select(
        [
          'id',
          'username',
          'favorite_character_id',
          'favorite_character_name',
          'survival_character_id',
          'survival_character_name',
          'survival_run_max_level',
          'best_survival_seconds',
          'best_run_kills',
          'best_player_level',
          'total_kills',
          'total_coins',
          'total_gold_earned',
          'total_runs',
          'total_victories',
          'unlocked_characters_count',
          'achievements_unlocked_count',
          'updated_at',
        ].join(','),
      );

    if (sortParam === 'kills') {
      query = query
        .order('total_kills', { ascending: false })
        .order('best_survival_seconds', { ascending: false });
    } else if (sortParam === 'coins') {
      query = query
        .order('total_coins', { ascending: false })
        .order('total_gold_earned', { ascending: false });
    } else {
      query = query
        .order('best_survival_seconds', { ascending: false })
        .order('survival_run_max_level', { ascending: false })
        .order('total_kills', { ascending: false });
    }

    const { data, error } = await query.limit(limit);

    if (error) {
      return sendErrorCode(res, 500, 'HNC-RANK-500');
    }

    const entries = (data ?? []).map((row, idx) => {
      const coinsVal = Math.max(
        Number(row.total_coins ?? 0),
        Number(row.total_gold_earned ?? 0),
      );
      return {
        rank: idx + 1,
        userId: row.id,
        username: row.username,
        favoriteCharacterId: row.favorite_character_id || 'arturo_morgan',
        favoriteCharacterName: row.favorite_character_name || 'Arthur Morgan',
        survivalCharacterId:
            row.survival_character_id ||
            row.favorite_character_id ||
            'arturo_morgan',
        survivalCharacterName:
            row.survival_character_name ||
            row.favorite_character_name ||
            'Arthur Morgan',
        survivalRunMaxLevel: Number(
          row.survival_run_max_level ?? row.best_player_level ?? 1,
        ),
        bestSurvivalSeconds: Number(row.best_survival_seconds ?? 0),
        bestRunKills: Number(row.best_run_kills ?? 0),
        bestPlayerLevel: Number(row.best_player_level ?? 1),
        totalKills: Number(row.total_kills ?? 0),
        totalCoins: coinsVal,
        totalRuns: Number(row.total_runs ?? 0),
        totalVictories: Number(row.total_victories ?? 0),
        unlockedCharactersCount: Number(row.unlocked_characters_count ?? 1),
        achievementsUnlockedCount: Number(row.achievements_unlocked_count ?? 0),
        updatedAt: row.updated_at ?? null,
      };
    });

    return sendJson(res, 200, {
      sort: sortParam,
      entries,
    });
  } catch (err) {
    return sendErrorCode(
      res,
      err?.code === 'HNC-CFG-001' ? 503 : 500,
      err?.code || 'HNC-RANK-500',
    );
  }
}
