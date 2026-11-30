import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';

/// Poker-card upgrade draft modal (`LevelUpOverlay`) pausing Flame and
/// presenting 3 Wild West playing cards (`poker_card_frame.png` /
/// `poker_card_evolved.png`) with mouse/touch selection and `1`/`2`/`3` hotkeys.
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

  bool _handleHardwareKey(KeyEvent event) {
    if (!mounted || event is! KeyDownEvent) {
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
      widget.game.selectUpgradeChoice(choices[selectedIndex]);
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
                            // Level-Up Banner (exact header required by tests)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 14 : 24,
                                vertical: compact ? 6 : 10,
                              ),
                              decoration: WesternCartoonTheme
                                  .saloonPanelDecoration(
                                    borderRadius: 16,
                                    borderColor:
                                        WesternCartoonTheme.sheriffGold,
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
                                          color:
                                              WesternCartoonTheme.sheriffGold,
                                        ),
                                  ),
                                  const SizedBox(height: 3),
                                  AnimatedBuilder(
                                    animation: Listenable.merge(<Listenable>[
                                      state.playerLevel,
                                      state.isBossChestReward,
                                    ]),
                                    builder: (context, _) {
                                      final chest =
                                          state.isBossChestReward.value;
                                      return Text(
                                        chest
                                            ? '★ RECOMPENSA DE JEFE • NIVEL ${state.playerLevel.value} ★'
                                            : 'NIVEL ALCANZADO: ${state.playerLevel.value} • Pulsa 1, 2 o 3 para elegir rápido',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: chest
                                              ? WesternCartoonTheme.sheriffGold
                                              : WesternCartoonTheme
                                                    .parchmentAged,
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
                                        widget.game.selectUpgradeChoice(
                                          choices[i],
                                        );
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
                  // Authentic Poker Card Frame PNG (`poker_card_frame.png` / `poker_card_evolved.png`)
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
                      compact ? 12 : 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // Top Row: Poker Rank/Suit + Hotkey Pill [1]/[2]/[3]
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: WesternCartoonTheme.parchmentCream
                                    .withValues(alpha: 0.90),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: WesternCartoonTheme.inkBlack,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                widget.pipLabel,
                                style: TextStyle(
                                  color: isEvolved
                                      ? WesternCartoonTheme.evolvedViolet
                                      : widget.pipColor,
                                  fontWeight: FontWeight.w900,
                                  fontSize: compact ? 13 : 16,
                                ),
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
                                  color: WesternCartoonTheme.sheriffGold,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                'TECLA ${widget.cardIndex + 1}',
                                style: const TextStyle(
                                  color: WesternCartoonTheme.sheriffGold,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 6 : 12),

                        // Center Medallion with 64x64 Weapon/Passive Icon
                        Center(
                          child: Container(
                            width: compact ? 58 : 78,
                            height: compact ? 58 : 78,
                            padding: EdgeInsets.all(compact ? 7 : 10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: isEvolved
                                    ? const <Color>[
                                        Color(0xFFFFF8CC),
                                        Color(0xFFD59BFF),
                                      ]
                                    : const <Color>[
                                        WesternCartoonTheme.parchmentCream,
                                        WesternCartoonTheme.desertSandLight,
                                      ],
                              ),
                              border: Border.all(
                                color: isEvolved
                                    ? WesternCartoonTheme.evolvedViolet
                                    : WesternCartoonTheme.inkBlack,
                                width: 3.0,
                              ),
                              boxShadow:
                                  WesternCartoonTheme.compactCartoonShadow,
                            ),
                            child: Image.asset(
                              choice.iconFlutterPath,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 6 : 10),

                        // Category / Level Tag
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isEvolved
                                  ? WesternCartoonTheme.evolvedViolet
                                  : choice.isNewAcquisition
                                  ? WesternCartoonTheme.cactusGreen
                                  : WesternCartoonTheme.saloonWoodDark,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: WesternCartoonTheme.inkBlack,
                                width: 1.8,
                              ),
                            ),
                            child: Text(
                              _categoryTag(choice),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: WesternCartoonTheme.outlinedLabelStyle(
                                fontSize: compact ? 10 : 11,
                                color: isEvolved
                                    ? WesternCartoonTheme.sheriffGold
                                    : WesternCartoonTheme.parchmentCream,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 6 : 8),

                        // Card Title & Effect Description
                        Container(
                          padding: EdgeInsets.all(compact ? 7 : 10),
                          decoration: BoxDecoration(
                            color: WesternCartoonTheme.parchmentCream
                                .withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: WesternCartoonTheme.inkBlack,
                              width: 1.8,
                            ),
                          ),
                          child: Column(
                            children: <Widget>[
                              Text(
                                choice.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: WesternCartoonTheme.inkBlack,
                                  fontWeight: FontWeight.w900,
                                  fontSize: compact ? 14 : 17,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                choice.description,
                                textAlign: TextAlign.center,
                                maxLines: compact ? 3 : 4,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: WesternCartoonTheme.saloonWoodDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: compact ? 11 : 12.5,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Synergy / Evolution Recipe Hint Strip
                        if (choice.synergyHint != null &&
                            choice.synergyHint!.isNotEmpty) ...<Widget>[
                          SizedBox(height: compact ? 5 : 8),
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
