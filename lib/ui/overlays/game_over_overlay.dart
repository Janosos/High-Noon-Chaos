import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/game_session_state.dart';
import '../../services/supabase_ranking_service.dart';
import '../theme/western_cartoon_theme.dart';

/// End-of-run Summary Poster overlay (`GameOverOverlay`) handling both Defeat
/// and Victory states, displaying survival time (with new record alert), kills,
/// level reached, earned gold added to bank, final arsenal icons, and instant retry.
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    final state = game.sessionState;
    final meta = game.metaProgression;

    return ColoredBox(
      color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.86),
      child: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            meta,
            game.rankingService,
            state.phase,
            state.elapsedWholeSeconds,
            state.runKills,
            state.runGold,
            state.bankedRunGold,
            state.runTokens,
            state.bankedRunTokens,
            state.wasVoluntaryRetreat,
            state.playerLevel,
            state.equippedWeapons,
            state.equippedPassives,
            state.skillGroups,
          ]),
          builder: (context, _) {
            final victory = state.phase.value == GameRunPhase.victory;
            final voluntaryRetreat = state.wasVoluntaryRetreat.value;
            final bankedGold = state.bankedRunGold.value;
            final bankedTokens = state.bankedRunTokens.value;
            final isNewRecord =
                !voluntaryRetreat &&
                state.exactElapsedSeconds > 0.5 &&
                (state.exactElapsedSeconds + 0.05) >= meta.bestSurvivalSeconds;
            final portraitPath = AssetPaths.portraitForCharacter(
              state.activeCharacterId,
            );
            final bannerColor = victory
                ? WesternCartoonTheme.sheriffGold
                : (voluntaryRetreat
                      ? WesternCartoonTheme.sunsetOrange
                      : WesternCartoonTheme.banditCrimson);
            final bannerTitle = victory
                ? '¡LEYENDA DEL OESTE!'
                : (voluntaryRetreat
                      ? 'RETIRADA AL SALOON'
                      : 'CAÍSTE AL MEDIODÍA');

            return LayoutBuilder(
              builder: (context, constraints) {
                final isLandscape =
                    constraints.maxWidth > constraints.maxHeight;
                final isTablet = constraints.biggest.shortestSide >= 600;
                final isWide =
                    constraints.maxWidth >= 680 ||
                    (isLandscape && constraints.maxWidth >= 580);
                final isShort = constraints.maxHeight < 500;
                final compact = isShort || constraints.maxWidth < 440;

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(compact ? 10 : 20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isTablet ? 760 : 700,
                      ),
                      child: Container(
                        padding: EdgeInsets.all(compact ? 14 : 22),
                        decoration: WesternCartoonTheme.wantedPosterDecoration(
                          borderRadius: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            // Outcome Banner
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: compact ? 8 : 12,
                              ),
                              decoration: WesternCartoonTheme
                                  .saloonPanelDecoration(
                                    borderRadius: 16,
                                    borderColor: bannerColor,
                                  ),
                              child: Column(
                                children: <Widget>[
                                  Text(
                                    bannerTitle,
                                    textAlign: TextAlign.center,
                                    style: WesternCartoonTheme
                                        .outlinedDisplayStyle(
                                          fontSize: compact ? 22 : 32,
                                          color: bannerColor,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: WesternCartoonTheme
                                              .desertSandLight,
                                          borderRadius: BorderRadius.circular(
                                            7,
                                          ),
                                          border: Border.all(
                                            color:
                                                WesternCartoonTheme.sheriffGold,
                                            width: 1.8,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                          child: WesternAssetImage(
                                            assetPath: portraitPath,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          '${state.activeCharacterName} • Nivel ${state.playerLevel.value}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: WesternCartoonTheme
                                                .parchmentCream,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (voluntaryRetreat) ...<Widget>[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: WesternCartoonTheme.sunsetOrange,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: WesternCartoonTheme.inkBlack,
                                          width: 2.0,
                                        ),
                                      ),
                                      child: const Text(
                                        'RETIRADA VOLUNTARIA • OBTIENES 50% DE MONEDAS',
                                        style: TextStyle(
                                          color: WesternCartoonTheme.inkBlack,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (isNewRecord) ...<Widget>[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: WesternCartoonTheme.sheriffGold,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: WesternCartoonTheme.inkBlack,
                                          width: 2.0,
                                        ),
                                      ),
                                      child: const Text(
                                        '★ ¡NUEVO RÉCORD DE SUPERVIVENCIA! ★',
                                        style: TextStyle(
                                          color: WesternCartoonTheme.inkBlack,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            SizedBox(height: compact ? 10 : 14),

                            // Summary Metrics Grid
                            LayoutBuilder(
                              builder: (context, inner) {
                                final cols = inner.maxWidth >= 580
                                    ? 5
                                    : (inner.maxWidth >= 420 ? 3 : 2);
                                final tileW =
                                    ((inner.maxWidth - (cols - 1) * 8.0) / cols)
                                        .clamp(108.0, 168.0);
                                return Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: <Widget>[
                                    _SummaryStatTile(
                                      width: tileW,
                                      icon: Icons.timer_rounded,
                                      label: 'TIEMPO',
                                      value: state.formattedClock,
                                      subValue:
                                          'Mejor: ${meta.formattedBestTime}',
                                      compact: compact,
                                    ),
                                    _SummaryStatTile(
                                      width: tileW,
                                      assetIcon: AssetPaths.iconSkullKill,
                                      label: 'BAJAS',
                                      value: '${state.runKills.value}',
                                      subValue: 'Total: ${meta.totalKills}',
                                      compact: compact,
                                    ),
                                    _SummaryStatTile(
                                      width: tileW,
                                      icon: Icons.stars_rounded,
                                      label: 'NIVEL',
                                      value: 'NVL ${state.playerLevel.value}',
                                      subValue: 'Duelo #${meta.totalRuns}',
                                      compact: compact,
                                    ),
                                    _SummaryStatTile(
                                      width: tileW,
                                      assetIcon: AssetPaths.iconGoldCoin,
                                      label: 'BOTÍN DE ORO',
                                      value: '+$bankedGold',
                                      subValue: voluntaryRetreat
                                          ? '50% de ${state.runGold.value} • Banco: ${meta.totalGold}'
                                          : 'Banco: ${meta.totalGold}',
                                      highlightGold: true,
                                      compact: compact,
                                    ),
                                    _SummaryStatTile(
                                      width: tileW,
                                      assetIcon: AssetPaths.iconCasinoToken,
                                      label: 'FICHAS',
                                      value: '+$bankedTokens',
                                      subValue: 'Total: ${meta.casinoTokens}',
                                      highlightGold: bankedTokens > 0,
                                      compact: compact,
                                    ),
                                  ],
                                );
                              },
                            ),
                            SizedBox(height: compact ? 8 : 12),

                            // Global Ranking Sync Banner
                            _RankingSyncBanner(game: game, compact: compact),
                            SizedBox(height: compact ? 8 : 12),

                            // Final Arsenal Icons
                            Container(
                              padding: EdgeInsets.all(compact ? 8 : 12),
                              decoration: BoxDecoration(
                                color: WesternCartoonTheme.saloonWoodDark
                                    .withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: WesternCartoonTheme.inkBlack,
                                  width: 2.2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'ARSENAL FINAL DEL DUELO',
                                    style: TextStyle(
                                      color: WesternCartoonTheme.sheriffGold,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 11,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  if (state.skillGroups.value
                                      .expand((g) => g)
                                      .isEmpty)
                                    const Text(
                                      'Sin equipamiento adicional registrado.',
                                      style: TextStyle(
                                        color:
                                            WesternCartoonTheme.parchmentAged,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    )
                                  else
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: <Widget>[
                                        for (final slot
                                            in state.skillGroups.value.expand(
                                              (g) => g,
                                            ))
                                          _FinalArsenalIcon(slot: slot),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                            SizedBox(height: compact ? 10 : 16),

                            // Prominent Instant Retry & Saloon Return Buttons
                            if (isWide)
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: WesternPlankButton(
                                      label: 'VOLVER AL SALOON',
                                      icon: Icons.local_bar_rounded,
                                      fillColor:
                                          WesternCartoonTheme.saloonWoodMid,
                                      compact: compact,
                                      onPressed: game.showMainMenu,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: WesternPlankButton(
                                      label: 'REINTENTAR DUELO',
                                      icon: Icons.replay_rounded,
                                      fillColor:
                                          WesternCartoonTheme.cactusGreen,
                                      compact: compact,
                                      onPressed: game.restartRun,
                                    ),
                                  ),
                                ],
                              )
                            else ...<Widget>[
                              WesternPlankButton(
                                label: 'REINTENTAR DUELO',
                                icon: Icons.replay_rounded,
                                fillColor: WesternCartoonTheme.cactusGreen,
                                width: double.infinity,
                                compact: compact,
                                onPressed: game.restartRun,
                              ),
                              const SizedBox(height: 8),
                              WesternPlankButton(
                                label: 'VOLVER AL SALOON',
                                icon: Icons.local_bar_rounded,
                                fillColor: WesternCartoonTheme.saloonWoodMid,
                                width: double.infinity,
                                compact: compact,
                                onPressed: game.showMainMenu,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _SummaryStatTile extends StatelessWidget {
  const _SummaryStatTile({
    required this.width,
    required this.label,
    required this.value,
    required this.subValue,
    required this.compact,
    this.assetIcon,
    this.icon,
    this.highlightGold = false,
  });

  final double width;
  final String label;
  final String value;
  final String subValue;
  final bool compact;
  final String? assetIcon;
  final IconData? icon;
  final bool highlightGold;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: highlightGold
            ? WesternCartoonTheme.sheriffGold.withValues(alpha: 0.25)
            : WesternCartoonTheme.parchmentCream.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (assetIcon != null)
                WesternAssetImage(assetPath: assetIcon!, width: 16, height: 16)
              else if (icon != null)
                Icon(icon, size: 16, color: WesternCartoonTheme.saloonWoodDark),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WesternCartoonTheme.saloonWoodMid,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WesternCartoonTheme.inkBlack,
              fontWeight: FontWeight.w900,
              fontSize: compact ? 15 : 18,
            ),
          ),
          Text(
            subValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: WesternCartoonTheme.saloonWoodDark,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _FinalArsenalIcon extends StatelessWidget {
  const _FinalArsenalIcon({required this.slot});

  final EquippedSlotInfo slot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${slot.name} (Nvl ${slot.level})',
      child: Container(
        width: 38,
        height: 38,
        decoration: WesternCartoonTheme.slotBoxDecoration(
          isEvolved: slot.isEvolved,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(3),
              child: Image.asset(slot.iconFlutterPath, fit: BoxFit.contain),
            ),
            Positioned(
              right: 1,
              bottom: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  slot.isEvolved ? '★' : '${slot.level}',
                  style: TextStyle(
                    color: slot.isEvolved
                        ? WesternCartoonTheme.sheriffGold
                        : WesternCartoonTheme.parchmentCream,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RankingSyncBanner extends StatelessWidget {
  const _RankingSyncBanner({required this.game, required this.compact});

  final HighNoonGame game;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ranking = game.rankingService;
    final isSaved = ranking.runSyncStatus == RunSyncStatus.saved;
    final isSubmitting = ranking.runSyncStatus == RunSyncStatus.submitting;
    final isLoggedIn = ranking.isAuthenticated;

    final statusText = ranking.runSyncMessage ??
        (isLoggedIn
            ? 'Conectado como @${ranking.currentUser!.username}'
            : 'Inicia sesión para registrar tus récords en el Top 50');

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 7 : 9,
      ),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSaved
              ? WesternCartoonTheme.cactusGreen
              : WesternCartoonTheme.inkBlack,
          width: 2.0,
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                isSaved
                    ? Icons.cloud_done_rounded
                    : (isSubmitting
                          ? Icons.sync_rounded
                          : Icons.leaderboard_rounded),
                size: 16,
                color: isSaved
                    ? WesternCartoonTheme.cactusGreen
                    : WesternCartoonTheme.sheriffGold,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  statusText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WesternCartoonTheme.parchmentCream,
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 11 : 12,
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: <Widget>[
              if (!isLoggedIn)
                GestureDetector(
                  onTap: () {
                    WesternAudioService.instance.playButtonTap();
                    game.openAuth(returnOverlay: HighNoonOverlays.gameOver);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: WesternCartoonTheme.cactusGreen,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: WesternCartoonTheme.inkBlack,
                        width: 1.6,
                      ),
                    ),
                    child: const Text(
                      'LOGIN',
                      style: TextStyle(
                        color: WesternCartoonTheme.parchmentCream,
                        fontWeight: FontWeight.w900,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () {
                  WesternAudioService.instance.playButtonTap();
                  game.openLeaderboard();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: WesternCartoonTheme.sheriffGold,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: WesternCartoonTheme.inkBlack,
                      width: 1.6,
                    ),
                  ),
                  child: const Text(
                    'TOP 50',
                    style: TextStyle(
                      color: WesternCartoonTheme.inkBlack,
                      fontWeight: FontWeight.w900,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
