import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../services/supabase_ranking_service.dart';
import '../theme/western_cartoon_theme.dart';

/// Global Top 50 Leaderboard overlay (`HighNoonOverlays.leaderboard`) supporting
/// `Supervivencia`, `Bajas`, and `Monedas` rankings.
class LeaderboardOverlay extends StatefulWidget {
  const LeaderboardOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<LeaderboardOverlay> createState() => _LeaderboardOverlayState();
}

class _LeaderboardOverlayState extends State<LeaderboardOverlay> {
  @override
  void initState() {
    super.initState();
    final service = widget.game.rankingService;
    service.initialize().then((_) {
      if (mounted) {
        service.fetchTop50();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.game.rankingService;

    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.biggest.shortestSide >= 600;
            final isShort = constraints.maxHeight < 480;
            final compact = isShort || constraints.maxWidth < 460;

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                const Positioned.fill(
                  child: WesternAssetImage(
                    assetPath: AssetPaths.menuDesertBg,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(
                  child: ColoredBox(
                    color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.86),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : (isTablet ? 24 : 18),
                      vertical: compact ? 6 : 12,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          children: <Widget>[
                            _buildHeader(service: service, compact: compact),
                            SizedBox(height: compact ? 6 : 8),
                            _buildControlsBar(
                              service: service,
                              compact: compact,
                            ),
                            SizedBox(height: compact ? 6 : 10),
                            Expanded(
                              child: _buildLeaderboardBody(
                                service: service,
                                compact: compact,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHeader({
    required SupabaseRankingService service,
    required bool compact,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 7 : 10,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 16),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.leaderboard_rounded,
            color: WesternCartoonTheme.sheriffGold,
            size: compact ? 20 : 26,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              compact ? 'RANKING TOP 50' : 'RANKING MUNDIAL • TOP 50',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WesternCartoonTheme.outlinedDisplayStyle(
                fontSize: compact ? 15.5 : 22,
                color: WesternCartoonTheme.sheriffGold,
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: service.isLoadingLeaderboard
                ? null
                : () {
                    WesternAudioService.instance.playButtonTap();
                    service.fetchTop50();
                  },
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: WesternCartoonTheme.saloonWoodMid,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: WesternCartoonTheme.inkBlack,
                  width: 2.0,
                ),
              ),
              child: Icon(
                Icons.refresh_rounded,
                size: compact ? 17 : 20,
                color: WesternCartoonTheme.sheriffGold,
              ),
            ),
          ),
          const SizedBox(width: 6),
          WesternPlankButton(
            label: 'VOLVER',
            icon: Icons.arrow_back_rounded,
            fillColor: WesternCartoonTheme.saloonWoodMid,
            compact: true,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            onPressed: widget.game.showMainMenu,
          ),
        ],
      ),
    );
  }

  Widget _buildControlsBar({
    required SupabaseRankingService service,
    required bool compact,
  }) {
    final user = service.currentUser;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 6 : 8,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(
        fillColor: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.90),
        borderRadius: 14,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: <Widget>[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final mode in LeaderboardSortBy.values)
                _SortPill(
                  label: mode.label.toUpperCase(),
                  selected: service.sortBy == mode,
                  compact: compact,
                  onTap: () {
                    WesternAudioService.instance.playButtonTap();
                    service.fetchTop50(sortBy: mode);
                  },
                ),
            ],
          ),
          GestureDetector(
            onTap: () {
              WesternAudioService.instance.playButtonTap();
              widget.game.openAuth(returnOverlay: HighNoonOverlays.leaderboard);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: user != null
                    ? WesternCartoonTheme.cactusGreen
                    : WesternCartoonTheme.sunsetOrange,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: WesternCartoonTheme.inkBlack,
                  width: 2.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    user != null ? Icons.verified_rounded : Icons.login_rounded,
                    size: 14,
                    color: WesternCartoonTheme.parchmentCream,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    user != null ? '@${user.username}' : 'INICIAR SESIÓN',
                    style: WesternCartoonTheme.outlinedLabelStyle(
                      fontSize: compact ? 10.5 : 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardBody({
    required SupabaseRankingService service,
    required bool compact,
  }) {
    if (service.isLoadingLeaderboard && service.top50.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: WesternCartoonTheme.saloonPanelDecoration(
            borderRadius: 16,
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(color: WesternCartoonTheme.sheriffGold),
              SizedBox(height: 12),
              Text(
                'Cargando Top 50...',
                style: TextStyle(
                  color: WesternCartoonTheme.parchmentCream,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (service.leaderboardError != null && service.top50.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: WesternCartoonTheme.wantedPosterDecoration(
              borderRadius: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 36,
                  color: WesternCartoonTheme.saloonWoodMid,
                ),
                const SizedBox(height: 8),
                Text(
                  service.leaderboardError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: WesternCartoonTheme.banditCrimson,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                WesternPlankButton(
                  label: 'REINTENTAR',
                  icon: Icons.refresh_rounded,
                  fillColor: WesternCartoonTheme.cactusGreen,
                  compact: true,
                  onPressed: service.fetchTop50,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (service.top50.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: WesternCartoonTheme.wantedPosterDecoration(
              borderRadius: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.emoji_events_outlined,
                  size: 40,
                  color: WesternCartoonTheme.saloonWoodMid,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sin registros en esta categoría todavía.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: WesternCartoonTheme.inkBlack,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                if (!service.isAuthenticated) ...<Widget>[
                  const SizedBox(height: 12),
                  WesternPlankButton(
                    label: 'INICIAR SESIÓN',
                    icon: Icons.login_rounded,
                    fillColor: WesternCartoonTheme.cactusGreen,
                    compact: true,
                    onPressed: () => widget.game.openAuth(
                      returnOverlay: HighNoonOverlays.leaderboard,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final currentUid = service.currentUser?.id;

    return Container(
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 18),
      padding: EdgeInsets.all(compact ? 8 : 12),
      child: ListView.separated(
        itemCount: service.top50.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final entry = service.top50[index];
          final isMe = currentUid != null && entry.userId == currentUid;
          return _LeaderboardRow(
            entry: entry,
            sortMode: service.sortBy,
            isCurrentUser: isMe,
            compact: compact,
          );
        },
      ),
    );
  }
}

class _SortPill extends StatelessWidget {
  const _SortPill({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 9 : 12,
          vertical: compact ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: selected
              ? WesternCartoonTheme.sheriffGold
              : WesternCartoonTheme.saloonWoodMid,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: WesternCartoonTheme.inkBlack, width: 1.8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? WesternCartoonTheme.inkBlack
                : WesternCartoonTheme.parchmentCream,
            fontWeight: FontWeight.w900,
            fontSize: compact ? 10.5 : 11.5,
          ),
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.entry,
    required this.sortMode,
    required this.isCurrentUser,
    required this.compact,
  });

  final LeaderboardEntry entry;
  final LeaderboardSortBy sortMode;
  final bool isCurrentUser;
  final bool compact;

  Color _rankBadgeColor(int rank) {
    if (rank == 1) return WesternCartoonTheme.sheriffGold;
    if (rank == 2) return const Color(0xFFD8DEE9);
    if (rank == 3) return const Color(0xFFD98A4E);
    return WesternCartoonTheme.saloonWoodMid;
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _rankBadgeColor(entry.rank);
    final isTop3 = entry.rank <= 3;
    final isSurvivalMode = sortMode == LeaderboardSortBy.survival;
    final charIdForPortrait = isSurvivalMode
        ? entry.survivalCharacterId
        : entry.favoriteCharacterId;
    final portraitPath = AssetPaths.portraitForCharacter(charIdForPortrait);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 7 : 9,
      ),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? WesternCartoonTheme.sheriffGold.withValues(alpha: 0.28)
            : WesternCartoonTheme.parchmentCream.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrentUser
              ? WesternCartoonTheme.cactusGreen
              : WesternCartoonTheme.inkBlack,
          width: isCurrentUser ? 2.6 : 2.0,
        ),
      ),
      child: Row(
        children: <Widget>[
          // Rank Badge
          Container(
            width: compact ? 32 : 38,
            height: compact ? 32 : 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: WesternCartoonTheme.inkBlack,
                width: 2.0,
              ),
            ),
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                color: isTop3
                    ? WesternCartoonTheme.inkBlack
                    : WesternCartoonTheme.parchmentCream,
                fontWeight: FontWeight.w900,
                fontSize: compact ? 11.5 : 13,
              ),
            ),
          ),
          SizedBox(width: compact ? 7 : 10),

          // Character Portrait Thumbnail
          Container(
            width: compact ? 34 : 40,
            height: compact ? 34 : 40,
            decoration: BoxDecoration(
              color: WesternCartoonTheme.desertSandLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: WesternCartoonTheme.inkBlack,
                width: 1.8,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: WesternAssetImage(
                assetPath: portraitPath,
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(width: compact ? 8 : 10),

          // Player Name (+ Character Name & Max Level ONLY in Survival mode)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        entry.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: WesternCartoonTheme.inkBlack,
                          fontWeight: FontWeight.w900,
                          fontSize: compact ? 13 : 15,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...<Widget>[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: WesternCartoonTheme.cactusGreen,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'TÚ',
                          style: TextStyle(
                            color: WesternCartoonTheme.parchmentCream,
                            fontWeight: FontWeight.w900,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (isSurvivalMode)
                  Text(
                    '${entry.survivalCharacterName} • Nivel máx. ${entry.survivalRunMaxLevel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: WesternCartoonTheme.saloonWoodMid,
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 10.5 : 12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),

          // Mode-specific Primary Value Badge
          _buildPrimaryMetricBadge(compact: compact),
        ],
      ),
    );
  }

  Widget _buildPrimaryMetricBadge({required bool compact}) {
    final (String? assetIcon, IconData? icon, String valueText) =
        switch (sortMode) {
          LeaderboardSortBy.survival => (
            null,
            Icons.timer_rounded,
            entry.formattedBestTime,
          ),
          LeaderboardSortBy.kills => (
            AssetPaths.iconSkullKill,
            null,
            '${entry.totalKills}',
          ),
          LeaderboardSortBy.coins => (
            AssetPaths.iconGoldCoin,
            null,
            '${entry.totalCoins}',
          ),
        };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 1.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (assetIcon != null) ...<Widget>[
            WesternAssetImage(assetPath: assetIcon, width: 15, height: 15),
            const SizedBox(width: 5),
          ] else if (icon != null) ...<Widget>[
            Icon(icon, size: 15, color: WesternCartoonTheme.sheriffGold),
            const SizedBox(width: 4),
          ],
          Text(
            valueText,
            style: TextStyle(
              color: WesternCartoonTheme.sheriffGold,
              fontWeight: FontWeight.w900,
              fontSize: compact ? 12.5 : 14.5,
            ),
          ),
        ],
      ),
    );
  }
}
