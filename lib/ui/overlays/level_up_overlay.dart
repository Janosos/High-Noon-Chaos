import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/game_session_state.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';

/// Poker-card upgrade draft modal (`LevelUpOverlay`) pausing Flame and
/// presenting 3 Wild West playing cards (`poker_card_frame.png` /
/// `poker_card_evolved.png`) with mouse/touch selection, `1`/`2`/`3` hotkeys,
/// and 4-slot Group assignment (`Grupo 1` / `Grupo 2`) when acquiring a new
/// weapon or passive that occupies a slot.
class LevelUpOverlay extends StatefulWidget {
  const LevelUpOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay> {
  static const List<(String, Color)> _pokerCornerPips = <(String, Color)>[
    ('A♠', WesternCartoonTheme.inkBlack),
    ('K♦', WesternCartoonTheme.banditCrimson),
    ('Q♣', WesternCartoonTheme.inkBlack),
    ('J♥', WesternCartoonTheme.banditCrimson),
  ];

  UpgradeChoice? _pendingGroupChoice;
  List<UpgradeChoice>? _lastObservedChoices;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleHardwareKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleHardwareKey);
    super.dispose();
  }

  void _onCardChosen(UpgradeChoice choice) {
    if (choice.isNewAcquisition) {
      final wm = widget.game.weaponManager;
      final groupCount = wm.unlockedGroupCount;
      final availableGroups = <int>[
        for (var g = 0; g < groupCount; g++)
          if (wm.canAssignNewItemToGroup(g)) g,
      ];
      if (availableGroups.length >= 2) {
        setState(() => _pendingGroupChoice = choice);
        return;
      }
      final autoGroup = availableGroups.isNotEmpty ? availableGroups.first : 0;
      widget.game.selectUpgradeChoice(choice, targetGroup: autoGroup);
      return;
    }
    widget.game.selectUpgradeChoice(choice);
  }

  void _confirmGroupSelection(int groupIndex) {
    final choice = _pendingGroupChoice;
    if (choice == null) return;
    if (!widget.game.weaponManager.canAssignNewItemToGroup(groupIndex)) {
      return;
    }
    WesternAudioService.instance.playButtonTap(heavyHaptic: true);
    setState(() => _pendingGroupChoice = null);
    widget.game.selectUpgradeChoice(choice, targetGroup: groupIndex);
  }

  bool _handleHardwareKey(KeyEvent event) {
    if (!mounted || event is! KeyDownEvent) {
      return false;
    }

    if (_pendingGroupChoice != null) {
      final groupCount = widget.game.weaponManager.unlockedGroupCount;
      if (event.logicalKey == LogicalKeyboardKey.digit1 ||
          event.logicalKey == LogicalKeyboardKey.numpad1) {
        _confirmGroupSelection(0);
        return true;
      }
      if (event.logicalKey == LogicalKeyboardKey.digit2 ||
          event.logicalKey == LogicalKeyboardKey.numpad2) {
        _confirmGroupSelection(1);
        return true;
      }
      if (groupCount >= 3 &&
          (event.logicalKey == LogicalKeyboardKey.digit3 ||
              event.logicalKey == LogicalKeyboardKey.numpad3)) {
        _confirmGroupSelection(2);
        return true;
      }
      if (groupCount >= 4 &&
          (event.logicalKey == LogicalKeyboardKey.digit4 ||
              event.logicalKey == LogicalKeyboardKey.numpad4)) {
        _confirmGroupSelection(3);
        return true;
      }
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        WesternAudioService.instance.playButtonTap();
        setState(() => _pendingGroupChoice = null);
        return true;
      }
      return false;
    }

    final choices = widget.game.sessionState.pendingUpgradeChoices.value;
    int? selectedIndex;
    if (event.logicalKey == LogicalKeyboardKey.digit1 ||
        event.logicalKey == LogicalKeyboardKey.numpad1) {
      selectedIndex = 0;
    } else if (event.logicalKey == LogicalKeyboardKey.digit2 ||
        event.logicalKey == LogicalKeyboardKey.numpad2) {
      selectedIndex = 1;
    } else if (event.logicalKey == LogicalKeyboardKey.digit3 ||
        event.logicalKey == LogicalKeyboardKey.numpad3) {
      selectedIndex = 2;
    }

    if (selectedIndex != null && selectedIndex < choices.length) {
      WesternAudioService.instance.playButtonTap(heavyHaptic: true);
      _onCardChosen(choices[selectedIndex]);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.game.sessionState;

    return ColoredBox(
      color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.82),
      child: SafeArea(
        child: ValueListenableBuilder<List<UpgradeChoice>>(
          valueListenable: state.pendingUpgradeChoices,
          builder: (context, choices, _) {
            if (!identical(_lastObservedChoices, choices)) {
              _lastObservedChoices = choices;
              _pendingGroupChoice = null;
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final isLandscape =
                    constraints.maxWidth > constraints.maxHeight;
                final isTablet = constraints.biggest.shortestSide >= 600;
                final isWide =
                    constraints.maxWidth >= 720 ||
                    (isLandscape && constraints.maxWidth >= 580);
                final isShort = constraints.maxHeight < 500;
                final compact = isShort || constraints.maxWidth < 440;

                if (_pendingGroupChoice != null) {
                  return _buildGroupPickerModal(
                    choice: _pendingGroupChoice!,
                    state: state,
                    compact: compact,
                  );
                }

                final double cardWidth;
                if (isWide) {
                  final maxCardCap = isTablet ? 304.0 : 286.0;
                  cardWidth = min(
                    maxCardCap,
                    (constraints.maxWidth - (compact ? 52.0 : 72.0)) /
                        max(1, choices.length),
                  ).clamp(172.0, maxCardCap);
                } else {
                  cardWidth = min(
                    isTablet ? 360.0 : 312.0,
                    constraints.maxWidth - 28.0,
                  ).clamp(200.0, 360.0);
                }

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : 20,
                      vertical: compact ? 8 : 16,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 980),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          // Level-Up Banner
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 14 : 24,
                              vertical: compact ? 6 : 10,
                            ),
                            decoration: WesternCartoonTheme
                                .saloonPanelDecoration(
                                  borderRadius: 16,
                                  borderColor: WesternCartoonTheme.sheriffGold,
                                ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  '¡SUBIDA DE NIVEL! ELIGE TU CARTA',
                                  textAlign: TextAlign.center,
                                  style: WesternCartoonTheme
                                      .outlinedDisplayStyle(
                                        fontSize: compact ? 18 : 28,
                                        color: WesternCartoonTheme.sheriffGold,
                                      ),
                                ),
                                const SizedBox(height: 3),
                                AnimatedBuilder(
                                  animation: Listenable.merge(<Listenable>[
                                    state.playerLevel,
                                    state.isBossChestReward,
                                  ]),
                                  builder: (context, _) {
                                    final chest = state.isBossChestReward.value;
                                    return Text(
                                      chest
                                          ? '★ RECOMPENSA DE JEFE • NIVEL ${state.playerLevel.value} ★'
                                          : 'NIVEL ALCANZADO: ${state.playerLevel.value} • Pulsa 1, 2 o 3 para elegir rápido',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: chest
                                            ? WesternCartoonTheme.sheriffGold
                                            : WesternCartoonTheme.parchmentAged,
                                        fontSize: compact ? 11 : 12.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: compact ? 10 : 18),

                          // 3 Poker Playing Cards
                          Wrap(
                            spacing: compact ? 10 : 18,
                            runSpacing: compact ? 10 : 14,
                            alignment: WrapAlignment.center,
                            children: <Widget>[
                              for (var i = 0; i < choices.length; i++)
                                SizedBox(
                                  width: cardWidth,
                                  child: _PokerUpgradeCard(
                                    choice: choices[i],
                                    cardIndex: i,
                                    pipLabel:
                                        _pokerCornerPips[i %
                                                _pokerCornerPips.length]
                                            .$1,
                                    pipColor:
                                        _pokerCornerPips[i %
                                                _pokerCornerPips.length]
                                            .$2,
                                    compact: compact,
                                    onSelect: () {
                                      WesternAudioService.instance
                                          .playButtonTap(heavyHaptic: true);
                                      _onCardChosen(choices[i]);
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ],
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

  Widget _buildGroupPickerModal({
    required UpgradeChoice choice,
    required GameSessionState state,
    required bool compact,
  }) {
    final groups = state.skillGroups.value;
    final activeIdx = state.activeSkillGroup.value;
    final wm = widget.game.weaponManager;
    final groupCount = max(groups.length, wm.unlockedGroupCount).clamp(
      WeaponCatalog.baseSkillGroupCount,
      WeaponCatalog.maxSkillGroupCount,
    );

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 10 : 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Container(
            padding: EdgeInsets.all(compact ? 14 : 20),
            decoration: WesternCartoonTheme.wantedPosterDecoration(
              borderRadius: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: compact ? 8 : 10,
                  ),
                  decoration: WesternCartoonTheme.saloonPanelDecoration(
                    borderRadius: 14,
                    borderColor: WesternCartoonTheme.sheriffGold,
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        'ELIGE EL GRUPO DE HABILIDAD',
                        textAlign: TextAlign.center,
                        style: WesternCartoonTheme.outlinedDisplayStyle(
                          fontSize: compact ? 17 : 22,
                          color: WesternCartoonTheme.sheriffGold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${choice.title} ocupará 1 espacio en el grupo elegido (máx. 4 por grupo)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: WesternCartoonTheme.parchmentCream,
                          fontWeight: FontWeight.w800,
                          fontSize: compact ? 11 : 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 10 : 14),
                for (var g = 0; g < groupCount; g++) ...<Widget>[
                  if (g > 0) SizedBox(height: compact ? 8 : 10),
                  _GroupOptionTile(
                    groupNumber: g + 1,
                    slots: g < groups.length
                        ? groups[g]
                        : const <EquippedSlotInfo>[],
                    isActiveInCombat: activeIdx == g,
                    enabled: wm.canAssignNewItemToGroup(g),
                    compact: compact,
                    onTap: () => _confirmGroupSelection(g),
                  ),
                ],
                SizedBox(height: compact ? 10 : 14),
                WesternPlankButton(
                  label: 'ELEGIR OTRA CARTA',
                  icon: Icons.arrow_back_rounded,
                  fillColor: WesternCartoonTheme.saloonWoodMid,
                  width: double.infinity,
                  compact: true,
                  onPressed: () {
                    WesternAudioService.instance.playButtonTap();
                    setState(() => _pendingGroupChoice = null);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupOptionTile extends StatelessWidget {
  const _GroupOptionTile({
    required this.groupNumber,
    required this.slots,
    required this.isActiveInCombat,
    required this.enabled,
    required this.compact,
    required this.onTap,
  });

  final int groupNumber;
  final List<EquippedSlotInfo> slots;
  final bool isActiveInCombat;
  final bool enabled;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('assign_skill_group_$groupNumber'),
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Container(
          padding: EdgeInsets.all(compact ? 10 : 12),
          decoration: BoxDecoration(
            color: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: enabled
                  ? WesternCartoonTheme.sheriffGold
                  : WesternCartoonTheme.inkBlack,
              width: 2.2,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          'GRUPO $groupNumber (${slots.length}/${WeaponCatalog.slotsPerSkillGroup})',
                          style: WesternCartoonTheme.outlinedDisplayStyle(
                            fontSize: compact ? 15 : 18,
                            color: WesternCartoonTheme.sheriffGold,
                          ),
                        ),
                        if (isActiveInCombat) ...<Widget>[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: WesternCartoonTheme.cactusGreen,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'ACTIVO',
                              style: TextStyle(
                                color: WesternCartoonTheme.parchmentCream,
                                fontWeight: FontWeight.w900,
                                fontSize: 9.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        for (
                          var i = 0;
                          i < WeaponCatalog.slotsPerSkillGroup;
                          i++
                        )
                          Container(
                            width: compact ? 30 : 34,
                            height: compact ? 30 : 34,
                            decoration: WesternCartoonTheme.slotBoxDecoration(
                              isEmpty: i >= slots.length,
                              isEvolved:
                                  i < slots.length && slots[i].isEvolved,
                            ),
                            child: i < slots.length
                                ? Padding(
                                    padding: const EdgeInsets.all(3),
                                    child: Image.asset(
                                      slots[i].iconFlutterPath,
                                      fit: BoxFit.contain,
                                    ),
                                  )
                                : const Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: WesternCartoonTheme.parchmentAged,
                                  ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: enabled
                      ? WesternCartoonTheme.cactusGreen
                      : WesternCartoonTheme.banditCrimson,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 2.0,
                  ),
                ),
                child: Text(
                  enabled ? 'ASIGNAR [$groupNumber]' : 'LLENO',
                  style: WesternCartoonTheme.outlinedLabelStyle(
                    fontSize: compact ? 11 : 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PokerUpgradeCard extends StatefulWidget {
  const _PokerUpgradeCard({
    required this.choice,
    required this.cardIndex,
    required this.pipLabel,
    required this.pipColor,
    required this.compact,
    required this.onSelect,
  });

  final UpgradeChoice choice;
  final int cardIndex;
  final String pipLabel;
  final Color pipColor;
  final bool compact;
  final VoidCallback onSelect;

  @override
  State<_PokerUpgradeCard> createState() => _PokerUpgradeCardState();
}

class _PokerUpgradeCardState extends State<_PokerUpgradeCard> {
  bool _hovered = false;
  bool _pressed = false;

  String _categoryTag(UpgradeChoice c) {
    if (c.isEvolution) {
      return '★ EVOLUCIÓN ★';
    }
    if (c.isFallbackReward) {
      return 'CARTA BÁSICA';
    }
    if (c.isNewAcquisition) {
      return c.isPassive ? '¡NUEVA PASIVA!' : '¡NUEVA ARMA!';
    }
    final prefix = c.isPassive ? 'PASIVA' : 'ARMA';
    return '$prefix NVL ${c.currentLevel} → ${c.nextLevel}';
  }

  @override
  Widget build(BuildContext context) {
    final choice = widget.choice;
    final isEvolved = choice.isEvolution;
    final compact = widget.compact;

    final scale = _pressed ? 0.97 : (_hovered ? 1.025 : 1.0);
    final frameAsset = isEvolved
        ? AssetPaths.pokerCardEvolved
        : AssetPaths.pokerCardFrame;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onSelect,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOutQuad,
          child: Container(
            constraints: BoxConstraints(minHeight: compact ? 255 : 365),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: _hovered
                  ? <BoxShadow>[
                      BoxShadow(
                        color: isEvolved
                            ? WesternCartoonTheme.evolvedViolet.withValues(
                                alpha: 0.65,
                              )
                            : WesternCartoonTheme.sheriffGold.withValues(
                                alpha: 0.55,
                              ),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                      ...WesternCartoonTheme.hardCartoonShadow,
                    ]
                  : WesternCartoonTheme.hardCartoonShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: WesternAssetImage(
                      assetPath: frameAsset,
                      fit: BoxFit.fill,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 14 : 18,
                      compact ? 12 : 16,
                      compact ? 14 : 18,
                      compact ? 14 : 18,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              widget.pipLabel,
                              style: TextStyle(
                                color: widget.pipColor,
                                fontWeight: FontWeight.w900,
                                fontSize: compact ? 15 : 18,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: WesternCartoonTheme.saloonWoodDark,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: WesternCartoonTheme.inkBlack,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                '[${widget.cardIndex + 1}]',
                                style: const TextStyle(
                                  color: WesternCartoonTheme.sheriffGold,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 4 : 8),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isEvolved
                                  ? WesternCartoonTheme.evolvedViolet
                                  : (choice.isNewAcquisition
                                        ? WesternCartoonTheme.cactusGreen
                                        : WesternCartoonTheme.saloonWoodMid),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: WesternCartoonTheme.inkBlack,
                                width: 1.8,
                              ),
                            ),
                            child: Text(
                              _categoryTag(choice),
                              style: WesternCartoonTheme.outlinedLabelStyle(
                                fontSize: compact ? 9.5 : 11,
                                color: isEvolved
                                    ? WesternCartoonTheme.sheriffGold
                                    : WesternCartoonTheme.parchmentCream,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 8 : 12),
                        Center(
                          child: Container(
                            width: compact ? 62 : 78,
                            height: compact ? 62 : 78,
                            padding: const EdgeInsets.all(8),
                            decoration: WesternCartoonTheme.slotBoxDecoration(
                              isEvolved: isEvolved,
                            ),
                            child: WesternAssetImage(
                              assetPath: choice.iconAsset,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 8 : 12),
                        Text(
                          choice.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: WesternCartoonTheme.inkBlack,
                            fontWeight: FontWeight.w900,
                            fontSize: compact ? 15 : 18,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          choice.subtitle,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isEvolved
                                ? WesternCartoonTheme.evolvedViolet
                                : WesternCartoonTheme.saloonWoodMid,
                            fontWeight: FontWeight.w800,
                            fontSize: compact ? 11 : 12.5,
                          ),
                        ),
                        SizedBox(height: compact ? 6 : 10),
                        Text(
                          choice.description,
                          textAlign: TextAlign.center,
                          maxLines: compact ? 3 : 4,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: WesternCartoonTheme.inkBlack.withValues(
                              alpha: 0.88,
                            ),
                            fontWeight: FontWeight.w700,
                            fontSize: compact ? 11.5 : 12.5,
                            height: 1.24,
                          ),
                        ),
                        if (choice.synergyHint != null &&
                            choice.synergyHint!.isNotEmpty) ...<Widget>[
                          SizedBox(height: compact ? 8 : 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: choice.hasSynergyOwned || isEvolved
                                  ? WesternCartoonTheme.evolvedViolet
                                        .withValues(alpha: 0.16)
                                  : WesternCartoonTheme.parchmentAged
                                        .withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: choice.hasSynergyOwned || isEvolved
                                    ? WesternCartoonTheme.evolvedViolet
                                    : WesternCartoonTheme.saloonWoodMid,
                                width: 1.8,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  choice.hasSynergyOwned || isEvolved
                                      ? Icons.auto_awesome_rounded
                                      : Icons.lightbulb_rounded,
                                  size: 14,
                                  color: choice.hasSynergyOwned || isEvolved
                                      ? WesternCartoonTheme.evolvedViolet
                                      : WesternCartoonTheme.saloonWoodDark,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    choice.synergyHint!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: WesternCartoonTheme.inkBlack,
                                      fontWeight: FontWeight.w800,
                                      fontSize: compact ? 10 : 11,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
