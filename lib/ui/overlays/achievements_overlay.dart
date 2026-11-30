import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/achievement_service.dart';
import '../theme/western_cartoon_theme.dart';

enum _AchievementFilter { all, unlocked, pending }

/// Saloon Trophy Room overlay (`HighNoonOverlays.achievements`) displaying all
/// Wild West achievements, completion progress bars, and filter pills across
/// Mobile, Tablet, and Desktop viewports.
class AchievementsOverlay extends StatefulWidget {
  const AchievementsOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<AchievementsOverlay> createState() => _AchievementsOverlayState();
}

class _AchievementsOverlayState extends State<AchievementsOverlay> {
  _AchievementFilter _filter = _AchievementFilter.all;

  @override
  Widget build(BuildContext context) {
    final ach = widget.game.achievementService;

    return AnimatedBuilder(
      animation: ach,
      builder: (context, _) {
        final visibleItems = AchievementService.catalog.where((def) {
          final done = ach.isUnlocked(def.id);
          switch (_filter) {
            case _AchievementFilter.all:
              return true;
            case _AchievementFilter.unlocked:
              return done;
            case _AchievementFilter.pending:
              return !done;
          }
        }).toList(growable: false);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.biggest.shortestSide >= 600;
            final isMultiCol = constraints.maxWidth >= 640;
            final isShort = constraints.maxHeight < 480;
            final compact = isShort || constraints.maxWidth < 450;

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
                        constraints: const BoxConstraints(maxWidth: 1020),
                        child: Column(
                          children: <Widget>[
                            _buildHeader(ach: ach, compact: compact),
                            SizedBox(height: compact ? 5 : 8),
                            _buildFilterRow(ach: ach, compact: compact),
                            SizedBox(height: compact ? 6 : 10),
                            Expanded(
                              child: visibleItems.isEmpty
                                  ? Center(
                                      child: Container(
                                        padding: const EdgeInsets.all(18),
                                        decoration: WesternCartoonTheme
                                            .saloonPanelDecoration(
                                              borderRadius: 16,
                                            ),
                                        child: const Text(
                                          'No hay logros en esta categoría todavía.',
                                          style: TextStyle(
                                            color: WesternCartoonTheme
                                                .parchmentCream,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    )
                                  : SingleChildScrollView(
                                      child: LayoutBuilder(
                                        builder: (context, inner) {
                                          final cols = inner.maxWidth >= 960
                                              ? 3
                                              : (isMultiCol ? 2 : 1);
                                          if (cols == 1) {
                                            return Column(
                                              children: <Widget>[
                                                for (final def in visibleItems)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          bottom: 8,
                                                        ),
                                                    child:
                                                        _buildAchievementCard(
                                                          def: def,
                                                          ach: ach,
                                                          compact: compact,
                                                        ),
                                                  ),
                                              ],
                                            );
                                          }
                                          final cardW =
                                              ((inner.maxWidth -
                                                          (cols - 1) * 12.0) /
                                                      cols)
                                                  .clamp(220.0, 520.0);
                                          return Wrap(
                                            spacing: 12,
                                            runSpacing: 10,
                                            children: <Widget>[
                                              for (final def in visibleItems)
                                                SizedBox(
                                                  width: cardW,
                                                  child: _buildAchievementCard(
                                                    def: def,
                                                    ach: ach,
                                                    compact: compact,
                                                  ),
                                                ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                            ),
                            SizedBox(height: compact ? 6 : 10),
                            WesternPlankButton(
                              label: 'VOLVER AL SALOON',
                              icon: Icons.arrow_back_rounded,
                              fillColor: WesternCartoonTheme.saloonWoodDark,
                              compact: compact,
                              onPressed: widget.game.showMainMenu,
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
    required AchievementService ach,
    required bool compact,
  }) {
    final pct = ach.totalCount <= 0
        ? 0
        : ((ach.unlockedCount / ach.totalCount) * 100).round();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 18,
        vertical: compact ? 7 : 10,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 16),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.emoji_events_rounded,
            color: WesternCartoonTheme.sheriffGold,
            size: compact ? 22 : 28,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'LOGROS DEL VIEJO OESTE',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WesternCartoonTheme.outlinedDisplayStyle(
                fontSize: compact ? 16.5 : 24,
              ),
            ),
          ),
          const SizedBox(width: 8),
          WesternStatPill(
            icon: Icons.military_tech_rounded,
            value: '${ach.unlockedCount}/${ach.totalCount} ($pct%)',
            accentColor: WesternCartoonTheme.sheriffGold,
            compact: true,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow({
    required AchievementService ach,
    required bool compact,
  }) {
    final pendingCount = ach.totalCount - ach.unlockedCount;
    final options = <(_AchievementFilter, String)>[
      (_AchievementFilter.all, 'Todos (${ach.totalCount})'),
      (_AchievementFilter.unlocked, 'Completados (${ach.unlockedCount})'),
      (_AchievementFilter.pending, 'Pendientes ($pendingCount)'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (final (mode, label) in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () {
                  WesternAudioService.instance.playButtonTap();
                  setState(() => _filter = mode);
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 10 : 14,
                    vertical: compact ? 4 : 6,
                  ),
                  decoration: BoxDecoration(
                    color: _filter == mode
                        ? WesternCartoonTheme.sheriffGold
                        : WesternCartoonTheme.saloonWoodDark,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: WesternCartoonTheme.inkBlack,
                      width: 2.0,
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: _filter == mode
                          ? WesternCartoonTheme.inkBlack
                          : WesternCartoonTheme.parchmentCream,
                      fontWeight: FontWeight.w900,
                      fontSize: compact ? 11.5 : 12.5,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAchievementCard({
    required AchievementDefinition def,
    required AchievementService ach,
    required bool compact,
  }) {
    final unlocked = ach.isUnlocked(def.id);
    final current = ach.currentProgressFor(def);
    final ratio = def.targetValue <= 0
        ? 1.0
        : (current / def.targetValue).clamp(0.0, 1.0);

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: unlocked
              ? const <Color>[
                  WesternCartoonTheme.parchmentCream,
                  WesternCartoonTheme.desertSandLight,
                ]
              : <Color>[
                  WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.92),
                  const Color(0xFF331B0D),
                ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: unlocked
              ? WesternCartoonTheme.sheriffGold
              : WesternCartoonTheme.inkBlack,
          width: unlocked ? 2.8 : 2.2,
        ),
        boxShadow: WesternCartoonTheme.compactCartoonShadow,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: compact ? 42 : 50,
            height: compact ? 42 : 50,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: unlocked
                  ? WesternCartoonTheme.saloonWoodDark
                  : WesternCartoonTheme.inkBlack.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: unlocked
                    ? WesternCartoonTheme.sheriffGold
                    : WesternCartoonTheme.saloonWoodMid,
                width: 2.0,
              ),
            ),
            child: Opacity(
              opacity: unlocked ? 1.0 : 0.55,
              child: WesternAssetImage(
                assetPath: def.iconAsset,
                fallbackIcon: Icons.emoji_events_rounded,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        def.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: unlocked
                              ? WesternCartoonTheme.inkBlack
                              : WesternCartoonTheme.parchmentCream,
                          fontWeight: FontWeight.w900,
                          fontSize: compact ? 13.5 : 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: unlocked
                            ? WesternCartoonTheme.cactusGreen
                            : WesternCartoonTheme.inkBlack.withValues(
                                alpha: 0.65,
                              ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        unlocked ? 'COMPLETADO' : '$current/${def.targetValue}',
                        style: TextStyle(
                          color: unlocked
                              ? WesternCartoonTheme.parchmentCream
                              : WesternCartoonTheme.sheriffGold,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  def.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: unlocked
                        ? WesternCartoonTheme.saloonWoodDark
                        : WesternCartoonTheme.parchmentAged,
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 11 : 12,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 6,
                    width: double.infinity,
                    child: ColoredBox(
                      color: WesternCartoonTheme.inkBlack.withValues(
                        alpha: 0.35,
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: ratio,
                        child: ColoredBox(
                          color: unlocked
                              ? WesternCartoonTheme.cactusGreen
                              : WesternCartoonTheme.sheriffGold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
