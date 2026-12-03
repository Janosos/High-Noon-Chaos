import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/character_model.dart';
import '../../models/meta_progression.dart';
import '../theme/western_cartoon_theme.dart';

/// Per-character Saloon Cantina overlay connected to [MetaProgression] (`SharedPreferences`).
///
/// Redesigned with mobile-first responsiveness across Phones, Tablets, and PC:
/// - Sleek single-row mobile header & side-by-side mobile footer buttons.
/// - Edge-to-edge horizontally slidable cowboy strip (touch swipe, PC mouse drag,
///   mouse wheel, and `<`/`>` arrows on wide screens).
/// - Clean, compact shop cards for independent per-hero upgrades & cross-hero
///   Poker card unlocks.
class CantinaOverlay extends StatefulWidget {
  const CantinaOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<CantinaOverlay> createState() => _CantinaOverlayState();
}

class _CantinaOverlayState extends State<CantinaOverlay> {
  final ScrollController _cowboyStripController = ScrollController();
  late String _activeCharId;

  @override
  void initState() {
    super.initState();
    _activeCharId = widget.game.metaProgression.selectedCharacterId;
    if (widget.game.characterCatalog.all.length <= 1) {
      CharacterCatalog.load().then((loaded) {
        widget.game.characterCatalog = loaded;
        if (mounted) {
          setState(() {});
        }
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _cowboyStripController.dispose();
    super.dispose();
  }

  void _scrollCowboyStripBy(double delta) {
    WesternAudioService.instance.playButtonTap();
    if (!_cowboyStripController.hasClients) {
      return;
    }
    final target = (_cowboyStripController.offset + delta).clamp(
      0.0,
      _cowboyStripController.position.maxScrollExtent,
    );
    _cowboyStripController.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  String _iconForUpgrade(CantinaUpgradeType type) {
    switch (type) {
      case CantinaUpgradeType.damage:
        return AssetPaths.iconWhiskyAnejo;
      case CantinaUpgradeType.maxHp:
        return AssetPaths.iconPlacaHierro;
      case CantinaUpgradeType.moveSpeed:
        return AssetPaths.iconBotasEspuelas;
      case CantinaUpgradeType.magnet:
        return AssetPaths.iconIman;
      case CantinaUpgradeType.greed:
        return AssetPaths.iconBolsaPepitas;
    }
  }

  String _fmtPercent(double ratio) {
    final pct = ratio * 100.0;
    if ((pct - pct.roundToDouble()).abs() < 0.05) {
      return '${pct.round()}%';
    }
    return '${pct.toStringAsFixed(1)}%';
  }

  String _formattedBonus(CantinaUpgradeType type, int level) {
    final total = level * type.bonusPerLevel;
    switch (type) {
      case CantinaUpgradeType.damage:
        return '+${_fmtPercent(total)} Daño';
      case CantinaUpgradeType.maxHp:
        return '+${total.round()} Vida Máx';
      case CantinaUpgradeType.moveSpeed:
        return '+${_fmtPercent(total)} Velocidad';
      case CantinaUpgradeType.magnet:
        return '+${_fmtPercent(total)} Imán';
      case CantinaUpgradeType.greed:
        return '+${_fmtPercent(total)} Oro';
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.game.metaProgression;

    return AnimatedBuilder(
      animation: meta,
      builder: (context, _) {
        if (!meta.isCharacterUnlocked(_activeCharId)) {
          _activeCharId = meta.selectedCharacterId;
        }
        final activeHero = widget.game.characterCatalog.byId(_activeCharId);
        final unlockedHeroes = widget.game.characterCatalog.all
            .where((c) => meta.isCharacterUnlocked(c.id))
            .toList(growable: false);
        final bonuses = meta.statBonusesFor(_activeCharId);
        final crossOffers = CantinaCrossWeaponOffer.all
            .where((o) => o.weaponId != activeHero.startingWeaponId)
            .toList(growable: false);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isMultiCol = constraints.maxWidth >= 620;
            final isThreeCol = constraints.maxWidth >= 1060;
            final isTablet = constraints.biggest.shortestSide >= 600;
            final isNarrow = constraints.maxWidth < 540;
            final isShort = constraints.maxHeight < 480;
            final compact = isShort || isNarrow;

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
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          WesternCartoonTheme.inkBlack.withValues(alpha: 0.84),
                          WesternCartoonTheme.saloonWoodDark.withValues(
                            alpha: 0.92,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 8 : (isTablet ? 24 : 20),
                      vertical: compact ? 5 : (isTablet ? 14 : 12),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Column(
                          children: <Widget>[
                            _buildSaloonHeader(
                              activeHero: activeHero,
                              compact: compact,
                              isNarrow: isNarrow,
                            ),
                            SizedBox(height: compact ? 4 : 8),
                            _buildCowboySelectorStrip(
                              unlockedHeroes: unlockedHeroes,
                              activeHero: activeHero,
                              compact: compact,
                              isNarrow: isNarrow,
                            ),
                            SizedBox(height: compact ? 4 : 8),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    _buildBonusesSummaryStrip(
                                      activeHero: activeHero,
                                      bonuses: bonuses,
                                      compact: compact,
                                    ),
                                    SizedBox(height: compact ? 6 : 12),
                                    _buildSectionBanner(
                                      icon: Icons.military_tech_rounded,
                                      title:
                                          'MEJORAS PERSONALES DE ${activeHero.name.toUpperCase()}',
                                      subtitle:
                                          'Progreso exclusivo e independiente de este vaquero.',
                                      compact: compact,
                                    ),
                                    SizedBox(height: compact ? 6 : 8),
                                    isMultiCol
                                        ? _buildMultiColumnStatShelf(
                                            characterId: _activeCharId,
                                            columns: isThreeCol ? 3 : 2,
                                            compact: compact,
                                          )
                                        : _buildSingleColumnStatShelf(
                                            characterId: _activeCharId,
                                            compact: compact,
                                          ),
                                    SizedBox(height: compact ? 10 : 16),
                                    _buildSectionBanner(
                                      icon: Icons.layers_rounded,
                                      title:
                                          'GRUPOS DE HABILIDADES EN PARTIDA (${meta.unlockedSkillGroupCount}/${MetaProgression.maxTotalSkillGroups})',
                                      subtitle:
                                          'Empiezas con 2 grupos de 4 ranuras. Compra hasta 2 grupos extra (máx. 4 grupos) por 2000 de oro cada uno.',
                                      compact: compact,
                                    ),
                                    SizedBox(height: compact ? 6 : 8),
                                    _buildExtraSkillGroupsCard(
                                      meta: meta,
                                      compact: compact,
                                    ),
                                    SizedBox(height: compact ? 10 : 16),
                                    _buildSectionBanner(
                                      icon: Icons.style_rounded,
                                      title:
                                          'HABILIDADES DE OTROS VAQUEROS (BARAJA DE CARTAS)',
                                      subtitle:
                                          'Compra armas insignia de otros personajes para que salgan al azar en tus cartas con ${activeHero.name}.',
                                      compact: compact,
                                    ),
                                    SizedBox(height: compact ? 6 : 8),
                                    isMultiCol
                                        ? _buildMultiColumnCrossWeaponsShelf(
                                            activeHero: activeHero,
                                            offers: crossOffers,
                                            columns: isThreeCol ? 3 : 2,
                                            compact: compact,
                                          )
                                        : _buildSingleColumnCrossWeaponsShelf(
                                            activeHero: activeHero,
                                            offers: crossOffers,
                                            compact: compact,
                                          ),
                                    const SizedBox(height: 6),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: compact ? 5 : 10),
                            _buildBottomFooter(
                              meta: meta,
                              compact: compact,
                              isNarrow: isNarrow,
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

  Widget _buildSaloonHeader({
    required CharacterModel activeHero,
    required bool compact,
    required bool isNarrow,
  }) {
    final meta = widget.game.metaProgression;
    if (isNarrow) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 14),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.local_bar_rounded,
              color: WesternCartoonTheme.sheriffGold,
              size: 19,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'LA CANTINA DEL SALOON',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WesternCartoonTheme.outlinedDisplayStyle(fontSize: 15),
              ),
            ),
            const SizedBox(width: 6),
            WesternGoldBadge(gold: meta.totalGold, compact: true),
            const SizedBox(width: 5),
            WesternStatPill(
              assetIcon: AssetPaths.iconCasinoToken,
              value: '${meta.casinoTokens}',
              accentColor: WesternCartoonTheme.sheriffGold,
              compact: true,
            ),
            const SizedBox(width: 5),
            GestureDetector(
              onTap: () {
                WesternAudioService.instance.playButtonTap();
                widget.game.openSlotMachine();
              },
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.evolvedViolet,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 2.0,
                  ),
                ),
                child: const Icon(
                  Icons.casino_rounded,
                  size: 17,
                  color: WesternCartoonTheme.parchmentCream,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 18,
        vertical: compact ? 7 : 11,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 18),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.local_bar_rounded,
            color: WesternCartoonTheme.sheriffGold,
            size: compact ? 22 : 28,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'LA CANTINA DEL SALOON',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WesternCartoonTheme.outlinedDisplayStyle(
                    fontSize: compact ? 18 : 26,
                  ),
                ),
                if (!compact)
                  Text(
                    'Barra privada de ${activeHero.name} • Mejoras y baraja independientes por vaquero.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: WesternCartoonTheme.parchmentAged,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          WesternPlankButton(
            label: 'TRAGAPERRAS',
            icon: Icons.casino_rounded,
            fillColor: WesternCartoonTheme.evolvedViolet,
            compact: true,
            onPressed: widget.game.openSlotMachine,
          ),
          const SizedBox(width: 8),
          WesternStatPill(
            assetIcon: AssetPaths.iconCasinoToken,
            value: '${meta.casinoTokens} Fichas',
            accentColor: WesternCartoonTheme.sheriffGold,
            compact: compact,
          ),
          const SizedBox(width: 8),
          WesternGoldBadge(gold: meta.totalGold, compact: compact),
        ],
      ),
    );
  }

  Widget _buildCowboySelectorStrip({
    required List<CharacterModel> unlockedHeroes,
    required CharacterModel activeHero,
    required bool compact,
    required bool isNarrow,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 12,
        vertical: compact ? 5 : 8,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 14),
      child: Row(
        children: <Widget>[
          if (!isNarrow)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                'VAQUERO:',
                style: TextStyle(
                  color: WesternCartoonTheme.sheriffGold,
                  fontWeight: FontWeight.w900,
                  fontSize: compact ? 11 : 12,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          Expanded(
            child: Listener(
              onPointerSignal: (event) {
                if (event is PointerScrollEvent &&
                    _cowboyStripController.hasClients) {
                  final delta = event.scrollDelta.dy != 0
                      ? event.scrollDelta.dy
                      : event.scrollDelta.dx;
                  final target = (_cowboyStripController.offset + delta).clamp(
                    0.0,
                    _cowboyStripController.position.maxScrollExtent,
                  );
                  _cowboyStripController.jumpTo(target);
                }
              },
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: const <PointerDeviceKind>{
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                    PointerDeviceKind.stylus,
                  },
                ),
                child: SingleChildScrollView(
                  key: const Key('cantina_cowboy_selector_scroll'),
                  controller: _cowboyStripController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  child: Row(
                    children: <Widget>[
                      for (final hero in unlockedHeroes)
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: _buildCowboyTabChip(
                            hero: hero,
                            selected: hero.id == activeHero.id,
                            compact: compact,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!isNarrow && unlockedHeroes.length > 1) ...<Widget>[
            const SizedBox(width: 4),
            _CantinaStripArrow(
              icon: Icons.chevron_left_rounded,
              compact: compact,
              onTap: () => _scrollCowboyStripBy(-180),
            ),
            const SizedBox(width: 4),
            _CantinaStripArrow(
              icon: Icons.chevron_right_rounded,
              compact: compact,
              onTap: () => _scrollCowboyStripBy(180),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCowboyTabChip({
    required CharacterModel hero,
    required bool selected,
    required bool compact,
  }) {
    final portraitPath = AssetPaths.portraitForCharacter(hero.id);
    return GestureDetector(
      onTap: () {
        WesternAudioService.instance.playButtonTap();
        setState(() => _activeCharId = hero.id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 4 : 5,
        ),
        decoration: BoxDecoration(
          color: selected
              ? WesternCartoonTheme.sheriffGold
              : WesternCartoonTheme.saloonWoodMid,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: WesternCartoonTheme.inkBlack,
            width: selected ? 2.4 : 1.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: compact ? 22 : 26,
                height: compact ? 22 : 26,
                child: WesternAssetImage(
                  assetPath: portraitPath,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              hero.name,
              style: TextStyle(
                color: selected
                    ? WesternCartoonTheme.inkBlack
                    : WesternCartoonTheme.parchmentCream,
                fontWeight: FontWeight.w900,
                fontSize: compact ? 11.5 : 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBonusesSummaryStrip({
    required CharacterModel activeHero,
    required CantinaStatBonuses bonuses,
    required bool compact,
  }) {
    final meta = widget.game.metaProgression;
    final unlockedExtraCards = meta
        .unlockedCrossWeaponsFor(activeHero.id)
        .where((w) => w != activeHero.startingWeaponId)
        .length;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 14,
        vertical: compact ? 5 : 8,
      ),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 12),
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        spacing: compact ? 6 : 10,
        runSpacing: 4,
        children: <Widget>[
          _BonusPillText(
            label: 'Grupos',
            value:
                '${meta.unlockedSkillGroupCount}/${MetaProgression.maxTotalSkillGroups}',
            compact: compact,
          ),
          _BonusPillText(
            label: 'Daño',
            value: '+${_fmtPercent(bonuses.damageMultiplierBonus)}',
            compact: compact,
          ),
          _BonusPillText(
            label: 'Vida',
            value: '+${bonuses.flatMaxHpBonus.round()}',
            compact: compact,
          ),
          _BonusPillText(
            label: 'Vel',
            value: '+${_fmtPercent(bonuses.moveSpeedMultiplierBonus)}',
            compact: compact,
          ),
          _BonusPillText(
            label: 'Imán',
            value: '+${_fmtPercent(bonuses.magnetMultiplierBonus)}',
            compact: compact,
          ),
          _BonusPillText(
            label: 'Oro',
            value: '+${_fmtPercent(bonuses.goldMultiplierBonus)}',
            compact: compact,
          ),
          _BonusPillText(
            label: 'Cartas',
            value:
                '$unlockedExtraCards/${CantinaCrossWeaponOffer.all.length - 1}',
            compact: compact,
          ),
        ],
      ),
    );
  }

  Widget _buildExtraSkillGroupsCard({
    required MetaProgression meta,
    required bool compact,
  }) {
    final unlockedCount = meta.unlockedSkillGroupCount;
    final maxed = meta.isSkillGroupsMaxed;
    final canAfford = meta.canAffordExtraSkillGroup;

    return Container(
      padding: EdgeInsets.all(compact ? 9 : 13),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 15),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: compact ? 40 : 52,
                height: compact ? 40 : 52,
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.evolvedViolet,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 2.4,
                  ),
                ),
                child: Icon(
                  Icons.layers_rounded,
                  color: WesternCartoonTheme.sheriffGold,
                  size: compact ? 22 : 28,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Cinturón Táctico de Grupos',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: WesternCartoonTheme.inkBlack,
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 14 : 16.5,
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
                            color: maxed
                                ? WesternCartoonTheme.sheriffGold
                                : WesternCartoonTheme.saloonWoodDark,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: WesternCartoonTheme.inkBlack,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            '$unlockedCount/${MetaProgression.maxTotalSkillGroups} Grupos',
                            style: TextStyle(
                              color: maxed
                                  ? WesternCartoonTheme.inkBlack
                                  : WesternCartoonTheme.sheriffGold,
                              fontWeight: FontWeight.w900,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Desbloquea hasta 2 grupos adicionales de 4 habilidades (Grupo 3 y Grupo 4) para cambiar en pleno duelo.',
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.saloonWoodDark,
                        fontWeight: FontWeight.w700,
                        fontSize: compact ? 11 : 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 9),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: <Widget>[
              for (
                var g = 1;
                g <= MetaProgression.maxTotalSkillGroups;
                g++
              )
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 8 : 10,
                    vertical: compact ? 3 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: g <= unlockedCount
                        ? WesternCartoonTheme.cactusGreen
                        : WesternCartoonTheme.saloonWoodDark.withValues(
                            alpha: 0.35,
                          ),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: WesternCartoonTheme.inkBlack,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        g <= unlockedCount
                            ? Icons.check_circle_rounded
                            : Icons.lock_rounded,
                        size: compact ? 12 : 14,
                        color: g <= unlockedCount
                            ? WesternCartoonTheme.parchmentCream
                            : WesternCartoonTheme.inkBlack,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'GRUPO $g',
                        style: TextStyle(
                          color: g <= unlockedCount
                              ? WesternCartoonTheme.parchmentCream
                              : WesternCartoonTheme.inkBlack,
                          fontWeight: FontWeight.w900,
                          fontSize: compact ? 10 : 11,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: compact ? 6 : 9),
          if (maxed)
            const WesternPlankButton(
              label: 'MÁXIMO ALCANZADO (4 GRUPOS)',
              icon: Icons.verified_rounded,
              fillColor: WesternCartoonTheme.sheriffGold,
              textColor: WesternCartoonTheme.inkBlack,
              width: double.infinity,
              compact: true,
              onPressed: null,
            )
          else
            WesternPlankButton(
              key: const Key('cantina_buy_extra_skill_group'),
              label: 'COMPRAR GRUPO ${unlockedCount + 1}',
              goldCost: MetaProgression.extraSkillGroupGoldCost,
              fillColor: canAfford
                  ? WesternCartoonTheme.evolvedViolet
                  : WesternCartoonTheme.saloonWoodDark,
              width: double.infinity,
              compact: true,
              fontSize: compact ? 13 : 14.5,
              padding: compact
                  ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
                  : null,
              onPressed: canAfford
                  ? () async {
                      final ok = await meta.purchaseExtraSkillGroup();
                      if (ok) {
                        WesternAudioService.instance.playCantinaPurchase();
                        widget.game.notifyMenuProgressionChanged();
                      }
                    }
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _buildSectionBanner({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool compact,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 6 : 8,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 12),
      child: Row(
        children: <Widget>[
          Icon(
            icon,
            color: WesternCartoonTheme.sheriffGold,
            size: compact ? 17 : 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WesternCartoonTheme.sheriffGold,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 11.5 : 13,
                    letterSpacing: 0.3,
                  ),
                ),
                if (!compact)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: WesternCartoonTheme.parchmentAged,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiColumnStatShelf({
    required String characterId,
    required int columns,
    required bool compact,
  }) {
    const upgrades = CantinaUpgradeType.values;
    return LayoutBuilder(
      builder: (context, inner) {
        const spacing = 12.0;
        final cardW =
            ((inner.maxWidth - spacing * (columns - 1)) / columns).clamp(
              220.0,
              520.0,
            );
        return Wrap(
          spacing: spacing,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: <Widget>[
            for (final upgrade in upgrades)
              SizedBox(
                width: cardW,
                child: _buildUpgradeCard(
                  upgrade,
                  characterId: characterId,
                  compact: compact,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSingleColumnStatShelf({
    required String characterId,
    required bool compact,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final upgrade in CantinaUpgradeType.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildUpgradeCard(
              upgrade,
              characterId: characterId,
              compact: compact,
            ),
          ),
      ],
    );
  }

  Widget _buildUpgradeCard(
    CantinaUpgradeType upgrade, {
    required String characterId,
    required bool compact,
  }) {
    final meta = widget.game.metaProgression;
    final level = meta.cantinaLevel(upgrade, characterId: characterId);
    final maxed = meta.isCantinaMaxed(upgrade, characterId: characterId);
    final cost = meta.nextCantinaUpgradeCost(upgrade, characterId: characterId);
    final canAfford = meta.canAffordCantinaUpgrade(
      upgrade,
      characterId: characterId,
    );

    return Container(
      padding: EdgeInsets.all(compact ? 9 : 13),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 15),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: compact ? 40 : 52,
                height: compact ? 40 : 52,
                padding: const EdgeInsets.all(4.5),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.saloonWoodDark,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 2.4,
                  ),
                ),
                child: WesternAssetImage(assetPath: _iconForUpgrade(upgrade)),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            upgrade.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: WesternCartoonTheme.inkBlack,
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 14 : 16.5,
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
                            color: maxed
                                ? WesternCartoonTheme.sheriffGold
                                : WesternCartoonTheme.saloonWoodDark,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: WesternCartoonTheme.inkBlack,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            'Nvl $level/${upgrade.maxLevel}',
                            style: TextStyle(
                              color: maxed
                                  ? WesternCartoonTheme.inkBlack
                                  : WesternCartoonTheme.sheriffGold,
                              fontWeight: FontWeight.w900,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      upgrade.description,
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.saloonWoodDark,
                        fontWeight: FontWeight.w700,
                        fontSize: compact ? 11 : 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 9),

          Row(
            children: <Widget>[
              Expanded(
                flex: 6,
                child: Row(
                  children: <Widget>[
                    for (var i = 0; i < upgrade.maxLevel; i++)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: i == upgrade.maxLevel - 1 ? 0 : 2.5,
                          ),
                          child: Container(
                            height: compact ? 8.5 : 10.5,
                            decoration: BoxDecoration(
                              color: i < level
                                  ? WesternCartoonTheme.sheriffGold
                                  : WesternCartoonTheme.saloonWoodDark
                                        .withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(3.5),
                              border: Border.all(
                                color: WesternCartoonTheme.inkBlack,
                                width: 1.3,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 4,
                child: Text(
                  _formattedBonus(upgrade, level),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WesternCartoonTheme.cactusGreen,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 10.5 : 11.5,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 9),

          if (maxed)
            const WesternPlankButton(
              label: 'NIVEL MÁXIMO',
              icon: Icons.verified_rounded,
              fillColor: WesternCartoonTheme.sheriffGold,
              textColor: WesternCartoonTheme.inkBlack,
              width: double.infinity,
              compact: true,
              onPressed: null,
            )
          else
            WesternPlankButton(
              label: 'MEJORAR (${upgrade.statLabel})',
              goldCost: cost,
              fillColor: canAfford
                  ? WesternCartoonTheme.cactusGreen
                  : WesternCartoonTheme.saloonWoodDark,
              width: double.infinity,
              compact: true,
              fontSize: compact ? 13 : 14.5,
              padding: compact
                  ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
                  : null,
              onPressed: canAfford
                  ? () async {
                      final ok = await meta.upgradeCantinaStat(
                        upgrade,
                        characterId: characterId,
                      );
                      if (ok) {
                        WesternAudioService.instance.playCantinaPurchase();
                        widget.game.notifyMenuProgressionChanged();
                      }
                    }
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _buildMultiColumnCrossWeaponsShelf({
    required CharacterModel activeHero,
    required List<CantinaCrossWeaponOffer> offers,
    required int columns,
    required bool compact,
  }) {
    return LayoutBuilder(
      builder: (context, inner) {
        const spacing = 12.0;
        final cardW =
            ((inner.maxWidth - spacing * (columns - 1)) / columns).clamp(
              220.0,
              520.0,
            );
        return Wrap(
          spacing: spacing,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: <Widget>[
            for (final offer in offers)
              SizedBox(
                width: cardW,
                child: _buildCrossWeaponCard(
                  activeHero: activeHero,
                  offer: offer,
                  compact: compact,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSingleColumnCrossWeaponsShelf({
    required CharacterModel activeHero,
    required List<CantinaCrossWeaponOffer> offers,
    required bool compact,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final offer in offers)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildCrossWeaponCard(
              activeHero: activeHero,
              offer: offer,
              compact: compact,
            ),
          ),
      ],
    );
  }

  Widget _buildCrossWeaponCard({
    required CharacterModel activeHero,
    required CantinaCrossWeaponOffer offer,
    required bool compact,
  }) {
    final meta = widget.game.metaProgression;
    final unlocked = meta.isCrossWeaponUnlockedFor(
      characterId: activeHero.id,
      weaponId: offer.weaponId,
      nativeStarterWeaponId: activeHero.startingWeaponId,
    );
    final ownerUnlocked = meta.isCrossWeaponOwnerUnlocked(offer.weaponId);
    final canAfford = meta.canAffordCrossWeapon(
      characterId: activeHero.id,
      weaponId: offer.weaponId,
      nativeStarterWeaponId: activeHero.startingWeaponId,
    );

    return Container(
      padding: EdgeInsets.all(compact ? 9 : 13),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 15),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: compact ? 40 : 52,
                height: compact ? 40 : 52,
                padding: const EdgeInsets.all(4.5),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.saloonWoodDark,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 2.4,
                  ),
                ),
                child: Opacity(
                  opacity: (unlocked || ownerUnlocked) ? 1.0 : 0.48,
                  child: WesternAssetImage(assetPath: offer.iconAsset),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            offer.weaponName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: WesternCartoonTheme.inkBlack,
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 13.5 : 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: ownerUnlocked
                                  ? WesternCartoonTheme.saloonWoodDark
                                  : WesternCartoonTheme.banditCrimson,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              ownerUnlocked
                                  ? 'De ${offer.ownerCharacterName}'
                                  : '🔒 ${offer.ownerCharacterName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ownerUnlocked
                                    ? WesternCartoonTheme.sheriffGold
                                    : WesternCartoonTheme.parchmentCream,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      offer.description,
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.saloonWoodDark,
                        fontWeight: FontWeight.w700,
                        fontSize: compact ? 11 : 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 9),
          if (unlocked)
            const WesternPlankButton(
              label: 'EN BARAJA DE CARTAS',
              icon: Icons.style_rounded,
              fillColor: WesternCartoonTheme.sheriffGold,
              textColor: WesternCartoonTheme.inkBlack,
              width: double.infinity,
              compact: true,
              onPressed: null,
            )
          else if (!ownerUnlocked)
            WesternPlankButton(
              label: 'REQUIERE A ${offer.ownerCharacterName.toUpperCase()}',
              icon: Icons.lock_rounded,
              fillColor: WesternCartoonTheme.saloonWoodDark,
              width: double.infinity,
              compact: true,
              fontSize: compact ? 11.5 : 12.5,
              padding: compact
                  ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
                  : null,
              onPressed: null,
            )
          else
            WesternPlankButton(
              label: 'COMPRAR (${offer.weaponName})',
              goldCost: offer.goldCost,
              fillColor: canAfford
                  ? WesternCartoonTheme.sunsetOrange
                  : WesternCartoonTheme.saloonWoodDark,
              width: double.infinity,
              compact: true,
              fontSize: compact ? 12.5 : 14,
              padding: compact
                  ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
                  : null,
              onPressed: canAfford
                  ? () async {
                      final ok = await meta.unlockCrossWeapon(
                        characterId: activeHero.id,
                        weaponId: offer.weaponId,
                        nativeStarterWeaponId: activeHero.startingWeaponId,
                      );
                      if (ok) {
                        WesternAudioService.instance.playCantinaPurchase();
                        widget.game.notifyMenuProgressionChanged();
                      }
                    }
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _buildBottomFooter({
    required MetaProgression meta,
    required bool compact,
    required bool isNarrow,
  }) {
    if (isNarrow) {
      return Row(
        children: <Widget>[
          Expanded(
            child: WesternPlankButton(
              label: 'VOLVER AL SALOON',
              icon: Icons.arrow_back_rounded,
              fillColor: WesternCartoonTheme.saloonWoodDark,
              compact: true,
              fontSize: 12,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              onPressed: widget.game.showMainMenu,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: WesternPlankButton(
              label: 'SALIR AL DUELO',
              icon: Icons.play_arrow_rounded,
              fillColor: WesternCartoonTheme.cactusGreen,
              compact: true,
              fontSize: 12,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              onPressed: () async {
                await meta.selectCharacter(_activeCharId);
                widget.game.startRun(characterId: _activeCharId);
              },
            ),
          ),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: <Widget>[
        WesternPlankButton(
          label: 'VOLVER AL SALOON',
          icon: Icons.arrow_back_rounded,
          fillColor: WesternCartoonTheme.saloonWoodDark,
          compact: compact,
          onPressed: widget.game.showMainMenu,
        ),
        WesternPlankButton(
          label: 'SALIR AL DUELO',
          icon: Icons.play_arrow_rounded,
          fillColor: WesternCartoonTheme.cactusGreen,
          compact: compact,
          onPressed: () async {
            await meta.selectCharacter(_activeCharId);
            widget.game.startRun(characterId: _activeCharId);
          },
        ),
      ],
    );
  }
}

class _BonusPillText extends StatelessWidget {
  const _BonusPillText({
    required this.label,
    required this.value,
    required this.compact,
  });

  final String label;
  final String value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          '$label: ',
          style: TextStyle(
            color: WesternCartoonTheme.saloonWoodDark,
            fontWeight: FontWeight.w800,
            fontSize: compact ? 11 : 12,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: WesternCartoonTheme.inkBlack,
            fontWeight: FontWeight.w900,
            fontSize: compact ? 11.5 : 12.5,
          ),
        ),
      ],
    );
  }
}

class _CantinaStripArrow extends StatelessWidget {
  const _CantinaStripArrow({
    required this.icon,
    required this.compact,
    required this.onTap,
  });

  final IconData icon;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dim = compact ? 28.0 : 32.0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: dim,
        height: dim,
        decoration: BoxDecoration(
          color: WesternCartoonTheme.saloonWoodMid,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: WesternCartoonTheme.inkBlack, width: 1.8),
        ),
        child: Icon(
          icon,
          size: compact ? 18 : 22,
          color: WesternCartoonTheme.sheriffGold,
        ),
      ),
    );
  }
}
