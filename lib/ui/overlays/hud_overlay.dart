import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../game/high_noon_game.dart';
import '../../models/game_session_state.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';

/// In-run Heads-Up Display overlay.
///
/// Uses `IgnorePointer` on all visual readouts so free areas never block Flame's
/// `WesternVirtualJoystick` touch gestures; only the Pause button intercepts taps.
class HudOverlay extends StatelessWidget {
  const HudOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    final state = game.sessionState;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 620;
          final isShort = constraints.maxHeight < 460;
          final isTablet = constraints.biggest.shortestSide >= 600;
          final compact = isNarrow || isShort;
          final pad = compact ? 8.0 : (isTablet ? 16.0 : 14.0);
          final xpBarHeight = compact ? 24.0 : (isTablet ? 32.0 : 30.0);
          final pauseTopOffset = pad + xpBarHeight + (compact ? 6.0 : 8.0);
          final narrowSlotSize = ((constraints.maxWidth - pad * 2 - 34) / 6.0)
              .clamp(24.0, 31.0);
          final wideSlotSize = isShort ? 32.0 : (isTablet ? 42.0 : 40.0);

          return Stack(
            children: <Widget>[
              // 1. Non-interactive HUD Layer (100% pointer pass-through to Flame)
              Positioned.fill(
                child: IgnorePointer(
                  child: Padding(
                    padding: EdgeInsets.all(pad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // Top Railroad / Bullet-Belt XP Bar
                        AnimatedBuilder(
                          animation: Listenable.merge(<Listenable>[
                            state.playerLevel,
                            state.currentXp,
                            state.xpToNextLevel,
                          ]),
                          builder: (context, _) {
                            return WesternXpRailBar(
                              level: state.playerLevel.value,
                              currentXp: state.currentXp.value,
                              xpToNextLevel: state.xpToNextLevel.value,
                              compact: compact,
                            );
                          },
                        ),
                        SizedBox(height: compact ? 6 : 8),

                        // Responsive Top Stats Bar (HP, Clock, Kills, Gold, Focus)
                        if (isNarrow)
                          _buildPortraitHudHeader(state: state, compact: true)
                        else
                          _buildLandscapeHudHeader(
                            state: state,
                            compact: isShort,
                          ),

                        // Reactive Boss Banner & Boss Health Bar
                        AnimatedBuilder(
                          animation: Listenable.merge(<Listenable>[
                            state.activeBossName,
                            state.activeBossHpRatio,
                          ]),
                          builder: (context, _) {
                            final bossName = state.activeBossName.value;
                            if (bossName == null || bossName.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: EdgeInsets.only(top: compact ? 6 : 8),
                              child: Center(
                                child: _BossAlertBanner(
                                  bossName: bossName,
                                  hpRatio: state.activeBossHpRatio.value,
                                  compact: compact,
                                ),
                              ),
                            );
                          },
                        ),

                        if (isNarrow) ...<Widget>[
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _EquippedArsenalRack(
                              state: state,
                              slotSize: narrowSlotSize,
                            ),
                          ),
                        ] else ...<Widget>[
                          const Spacer(),
                          // Bottom-right 6+6 Arsenal Rack (keeps bottom-left free for Joystick)
                          Align(
                            alignment: Alignment.bottomRight,
                            child: _EquippedArsenalRack(
                              state: state,
                              slotSize: wideSlotSize,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // 2. Interactive HUD Controls: Active Group Switch + Pause Button
              Positioned(
                top: pauseTopOffset,
                right: pad,
                child: AnimatedBuilder(
                  animation: Listenable.merge(<Listenable>[
                    state.phase,
                    state.currentHp,
                    state.activeSkillGroup,
                  ]),
                  builder: (context, _) {
                    final canInteract =
                        state.phase.value == GameRunPhase.playing &&
                        !(game.playerComponent?.isDead ?? false);
                    final activeGrp = state.activeSkillGroup.value;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        WesternPlankButton(
                          label: 'G${activeGrp + 1}',
                          icon: Icons.swap_horiz_rounded,
                          fillColor: WesternCartoonTheme.evolvedViolet,
                          compact: true,
                          fontSize: compact ? 11.5 : 13.5,
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 8 : 10,
                            vertical: compact ? 6 : 8,
                          ),
                          onPressed: canInteract ? game.switchSkillGroup : null,
                        ),
                        const SizedBox(width: 6),
                        WesternPlankButton(
                          label: 'PAUSA',
                          icon: Icons.pause_rounded,
                          compact: true,
                          fontSize: compact ? 12.5 : 14.5,
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 10 : 14,
                            vertical: compact ? 6 : 8,
                          ),
                          onPressed: canInteract ? game.pauseRun : null,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLandscapeHudHeader({
    required GameSessionState state,
    required bool compact,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Left: HP Bar + "Mirada de Acero x2" indicator
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[
                state.currentHp,
                state.maxHp,
              ]),
              builder: (context, _) {
                return WesternHpBar(
                  currentHp: state.currentHp.value,
                  maxHp: state.maxHp.value,
                  width: compact ? 175 : 220,
                  height: compact ? 28 : 34,
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: state.stationaryFocusActive,
              builder: (context, active, _) {
                if (!active) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _StationaryFocusBadge(compact: compact),
                );
              },
            ),
          ],
        ),
        const SizedBox(width: 8),

        // Center: Survival Clock MM:SS + Kill Counter + Gold Counter
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              _SurvivalClockPlaque(state: state, compact: compact),
              ValueListenableBuilder<int>(
                valueListenable: state.runKills,
                builder: (context, kills, _) {
                  return WesternStatPill(
                    assetIcon: AssetPaths.iconSkullKill,
                    value: '$kills',
                    accentColor: WesternCartoonTheme.parchmentCream,
                    compact: compact,
                  );
                },
              ),
              ValueListenableBuilder<int>(
                valueListenable: state.runGold,
                builder: (context, gold, _) {
                  return WesternGoldBadge(gold: gold, compact: compact);
                },
              ),
              ValueListenableBuilder<int>(
                valueListenable: state.runTokens,
                builder: (context, tokens, _) {
                  if (tokens <= 0) {
                    return const SizedBox.shrink();
                  }
                  return WesternStatPill(
                    assetIcon: AssetPaths.iconCasinoToken,
                    value: '$tokens',
                    accentColor: WesternCartoonTheme.sheriffGold,
                    compact: compact,
                  );
                },
              ),
            ],
          ),
        ),

        // Right spacer matching G1/G2 + Pause buttons footprint so nothing hides beneath it
        SizedBox(width: compact ? 148 : 176),
      ],
    );
  }

  Widget _buildPortraitHudHeader({
    required GameSessionState state,
    required bool compact,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[
                state.currentHp,
                state.maxHp,
              ]),
              builder: (context, _) {
                return WesternHpBar(
                  currentHp: state.currentHp.value,
                  maxHp: state.maxHp.value,
                  width: 164,
                  height: 28,
                );
              },
            ),
            const Spacer(),
            const SizedBox(width: 148),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            _SurvivalClockPlaque(state: state, compact: compact),
            ValueListenableBuilder<int>(
              valueListenable: state.runKills,
              builder: (context, kills, _) {
                return WesternStatPill(
                  assetIcon: AssetPaths.iconSkullKill,
                  value: '$kills',
                  compact: true,
                );
              },
            ),
            ValueListenableBuilder<int>(
              valueListenable: state.runGold,
              builder: (context, gold, _) {
                return WesternGoldBadge(gold: gold, compact: true);
              },
            ),
            ValueListenableBuilder<int>(
              valueListenable: state.runTokens,
              builder: (context, tokens, _) {
                if (tokens <= 0) {
                  return const SizedBox.shrink();
                }
                return WesternStatPill(
                  assetIcon: AssetPaths.iconCasinoToken,
                  value: '$tokens',
                  accentColor: WesternCartoonTheme.sheriffGold,
                  compact: true,
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: state.stationaryFocusActive,
              builder: (context, active, _) {
                if (!active) {
                  return const SizedBox.shrink();
                }
                return const _StationaryFocusBadge(compact: true);
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _SurvivalClockPlaque extends StatelessWidget {
  const _SurvivalClockPlaque({required this.state, required this.compact});

  final GameSessionState state;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: state.elapsedWholeSeconds,
      builder: (context, _, _) {
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 16,
            vertical: compact ? 3 : 5,
          ),
          decoration: WesternCartoonTheme.woodPlankDecoration(
            fillColor: WesternCartoonTheme.saloonWoodDark,
            borderRadius: 12,
            borderWidth: 2.6,
            compactShadow: true,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.access_time_filled_rounded,
                size: compact ? 15 : 18,
                color: WesternCartoonTheme.sheriffGold,
              ),
              const SizedBox(width: 5),
              Text(
                state.formattedClock,
                style: WesternCartoonTheme.outlinedDisplayStyle(
                  fontSize: compact ? 16 : 21,
                  color: WesternCartoonTheme.parchmentCream,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StationaryFocusBadge extends StatelessWidget {
  const _StationaryFocusBadge({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[
            WesternCartoonTheme.sunsetOrange,
            WesternCartoonTheme.sheriffGold,
          ],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
        boxShadow: WesternCartoonTheme.compactCartoonShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.gps_fixed_rounded,
            size: compact ? 12 : 14,
            color: WesternCartoonTheme.inkBlack,
          ),
          const SizedBox(width: 4),
          Text(
            'MIRADA DE ACERO x2',
            style: TextStyle(
              color: WesternCartoonTheme.inkBlack,
              fontWeight: FontWeight.w900,
              fontSize: compact ? 10 : 11,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _BossAlertBanner extends StatelessWidget {
  const _BossAlertBanner({
    required this.bossName,
    required this.hpRatio,
    required this.compact,
  });

  final String bossName;
  final double hpRatio;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final clamped = hpRatio.clamp(0.0, 1.0);
    final pct = (clamped * 100).ceil();

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: compact ? 320 : 420),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 5 : 7,
        ),
        decoration: BoxDecoration(
          color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: WesternCartoonTheme.banditCrimson,
            width: 2.8,
          ),
          boxShadow: WesternCartoonTheme.compactCartoonShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const WesternAssetImage(
                  assetPath: AssetPaths.iconSkullKill,
                  width: 18,
                  height: 18,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'JEFE: ${bossName.toUpperCase()} ($pct%)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WesternCartoonTheme.outlinedLabelStyle(
                      fontSize: compact ? 11.5 : 13.5,
                      color: WesternCartoonTheme.sheriffGold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: compact ? 10 : 13,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ColoredBox(
                      color: WesternCartoonTheme.saloonWoodDark.withValues(
                        alpha: 0.9,
                      ),
                    ),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: clamped,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: <Color>[
                              WesternCartoonTheme.banditCrimson,
                              WesternCartoonTheme.sunsetOrange,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact multi-group x 4-slot HUD rack displaying all unlocked groups
/// (`Grupo 1`..`Grupo 4`, 4 slots each), highlighting whichever group is active.
class _EquippedArsenalRack extends StatelessWidget {
  const _EquippedArsenalRack({
    required this.state,
    required this.slotSize,
  });

  final GameSessionState state;
  final double slotSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        state.skillGroups,
        state.activeSkillGroup,
      ]),
      builder: (context, _) {
        final groups = state.skillGroups.value;
        final groupCount = groups.length.clamp(
          WeaponCatalog.baseSkillGroupCount,
          WeaponCatalog.maxSkillGroupCount,
        );
        final activeIdx = state.activeSkillGroup.value;
        final effectiveSlotSize = groupCount > 2
            ? (slotSize > 30
                  ? (slotSize * 0.80).clamp(24.0, 33.0)
                  : slotSize.clamp(22.0, 27.0))
            : slotSize;
        final rowGap = groupCount > 2 ? 2.5 : 4.0;

        return Container(
          padding: EdgeInsets.all(groupCount > 2 ? 4 : 5),
          decoration: BoxDecoration(
            color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.56),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.9),
              width: 2.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var idx = 0; idx < groupCount; idx++) ...<Widget>[
                if (idx > 0) SizedBox(height: rowGap),
                _buildGroupRow(
                  groupNumber: idx + 1,
                  slots: idx < groups.length
                      ? groups[idx]
                      : const <EquippedSlotInfo>[],
                  isActive: activeIdx == idx,
                  effectiveSlotSize: effectiveSlotSize,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildGroupRow({
    required int groupNumber,
    required List<EquippedSlotInfo> slots,
    required bool isActive,
    required double effectiveSlotSize,
  }) {
    return Opacity(
      opacity: isActive ? 1.0 : 0.58,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: isActive
              ? WesternCartoonTheme.sheriffGold.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive
                ? WesternCartoonTheme.sheriffGold
                : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 20,
              child: Text(
                'G$groupNumber',
                style: TextStyle(
                  color: isActive
                      ? WesternCartoonTheme.sheriffGold
                      : WesternCartoonTheme.parchmentAged,
                  fontWeight: FontWeight.w900,
                  fontSize: effectiveSlotSize < 32 ? 9.5 : 10.5,
                ),
              ),
            ),
            for (var i = 0; i < WeaponCatalog.slotsPerSkillGroup; i++) ...<
              Widget
            >[
              if (i > 0) const SizedBox(width: 4),
              _buildSingleSlot(
                slot: i < slots.length ? slots[i] : null,
                emptyIcon: Icons.grid_view_rounded,
                effectiveSlotSize: effectiveSlotSize,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSingleSlot({
    required EquippedSlotInfo? slot,
    required IconData emptyIcon,
    required double effectiveSlotSize,
  }) {
    if (slot == null) {
      return Container(
        width: effectiveSlotSize,
        height: effectiveSlotSize,
        decoration: WesternCartoonTheme.slotBoxDecoration(isEmpty: true),
        child: Center(
          child: Icon(
            emptyIcon,
            size: effectiveSlotSize * 0.42,
            color: WesternCartoonTheme.parchmentAged.withValues(alpha: 0.25),
          ),
        ),
      );
    }

    return Container(
      width: effectiveSlotSize,
      height: effectiveSlotSize,
      decoration: WesternCartoonTheme.slotBoxDecoration(
        isEvolved: slot.isEvolved,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(3),
            child: Image.asset(
              slot.iconFlutterPath,
              fit: BoxFit.contain,
            ),
          ),
          Positioned(
            right: 1,
            bottom: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0.5),
              decoration: BoxDecoration(
                color: slot.isEvolved
                    ? WesternCartoonTheme.evolvedViolet
                    : WesternCartoonTheme.inkBlack.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: slot.isEvolved
                      ? WesternCartoonTheme.sheriffGold
                      : WesternCartoonTheme.parchmentAged,
                  width: 1.0,
                ),
              ),
              child: Text(
                slot.isEvolved ? '★' : '${slot.level}',
                style: TextStyle(
                  color: slot.isEvolved
                      ? WesternCartoonTheme.sheriffGold
                      : WesternCartoonTheme.parchmentCream,
                  fontSize: effectiveSlotSize < 34 ? 8.5 : 9.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
