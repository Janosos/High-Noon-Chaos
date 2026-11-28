import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../game/high_noon_game.dart';
import '../../models/character_model.dart';
import '../../models/meta_progression.dart';
import '../theme/western_cartoon_theme.dart';

/// Per-character Saloon Cantina overlay connected to [MetaProgression] (`SharedPreferences`).
///
/// Each unlocked cowboy maintains:
/// 1. **Independent Cantina stat progression** (`0..5` levels across all 5 stats).
/// 2. **Cross-cowboy ability unlocks**: purchase other characters' signature
///    weapons/abilities with gold so they can appear randomly in Level-Up Poker
///    cards during runs with this cowboy.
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

  String _formattedBonus(CantinaUpgradeType type, int level) {
    final total = level * type.bonusPerLevel;
    switch (type) {
      case CantinaUpgradeType.damage:
        return '+${(total * 100).round()}% Daño';
      case CantinaUpgradeType.maxHp:
        return '+${total.round()} Vida Máx';
      case CantinaUpgradeType.moveSpeed:
        return '+${(total * 100).round()}% Velocidad';
      case CantinaUpgradeType.magnet:
        return '+${(total * 100).round()}% Imán';
      case CantinaUpgradeType.greed:
        return '+${(total * 100).round()}% Oro';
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
            final isShort = constraints.maxHeight < 500;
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
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          WesternCartoonTheme.inkBlack.withValues(alpha: 0.84),
                          WesternCartoonTheme.saloonWoodDark.withValues(
                            alpha: 0.90,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : (isTablet ? 24 : 20),
                      vertical: compact ? 6 : (isTablet ? 14 : 12),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Column(
                          children: <Widget>[
                            _buildSaloonHeader(
                              activeHero: activeHero,
                              compact: compact,
                            ),
                            SizedBox(height: compact ? 4 : 8),
                            _buildCowboySelectorStrip(
                              unlockedHeroes: unlockedHeroes,
                              activeHero: activeHero,
                              compact: compact,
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
                                    SizedBox(height: compact ? 8 : 12),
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
                            SizedBox(height: compact ? 6 : 10),
                            Wrap(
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
                                    widget.game.startRun(
                                      characterId: _activeCharId,
                                    );
                                  },
                                ),
                              ],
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
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 18,
        vertical: compact ? 8 : 11,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 18),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.local_bar_rounded,
                color: WesternCartoonTheme.sheriffGold,
                size: compact ? 22 : 28,
              ),
              const SizedBox(width: 8),
              Flexible(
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
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              WesternPlankButton(
                label: 'TRAGAPERRAS',
                icon: Icons.casino_rounded,
                fillColor: WesternCartoonTheme.evolvedViolet,
                compact: true,
                onPressed: widget.game.openSlotMachine,
              ),
              WesternStatPill(
                assetIcon: AssetPaths.iconCasinoToken,
                value: '${widget.game.metaProgression.casinoTokens} Fichas',
                accentColor: WesternCartoonTheme.sheriffGold,
                compact: compact,
              ),
              WesternGoldBadge(
                gold: widget.game.metaProgression.totalGold,
                compact: compact,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCowboySelectorStrip({
    required List<CharacterModel> unlockedHeroes,
    required CharacterModel activeHero,
    required bool compact,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 6 : 8,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 14),
      child: Row(
        children: <Widget>[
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
                          padding: const EdgeInsets.only(right: 8),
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
          if (unlockedHeroes.length > 1) ...<Widget>[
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
        setState(() {
          _activeCharId = hero.id;
        });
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
            size: compact ? 18 : 20,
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
                    letterSpacing: 0.4,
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

  Widget _buildBonusesSummaryStrip({
    required CharacterModel activeHero,
    required CantinaStatBonuses bonuses,
    required bool compact,
  }) {
    final unlockedExtraCards = widget.game.metaProgression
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
        spacing: 8,
        runSpacing: 4,
        children: <Widget>[
          _BonusPillText(
            label: 'Daño',
            value: '+${(bonuses.damageMultiplierBonus * 100).round()}%',
          ),
          _BonusPillText(
            label: 'Vida Máx',
            value: '+${bonuses.flatMaxHpBonus.round()}',
          ),
          _BonusPillText(
            label: 'Velocidad',
            value: '+${(bonuses.moveSpeedMultiplierBonus * 100).round()}%',
          ),
          _BonusPillText(
            label: 'Imán',
            value: '+${(bonuses.magnetMultiplierBonus * 100).round()}%',
          ),
          _BonusPillText(
            label: 'Oro',
            value: '+${(bonuses.goldMultiplierBonus * 100).round()}%',
          ),
          _BonusPillText(
            label: 'Cartas Extra',
            value:
                '$unlockedExtraCards/${CantinaCrossWeaponOffer.all.length - 1}',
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
        final spacing = 14.0;
        final cardW =
            ((inner.maxWidth - spacing * (columns - 1)) / columns).clamp(
              220.0,
              520.0,
            );
        return Wrap(
          spacing: spacing,
          runSpacing: 12,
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
            padding: const EdgeInsets.only(bottom: 10),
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
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: compact ? 46 : 56,
                height: compact ? 46 : 56,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.saloonWoodDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 2.6,
                  ),
                ),
                child: WesternAssetImage(assetPath: _iconForUpgrade(upgrade)),
              ),
              const SizedBox(width: 10),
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
                              fontSize: compact ? 15 : 17,
                            ),
                          ),
                        ),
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
                              width: 1.6,
                            ),
                          ),
                          child: Text(
                            'Nvl $level/${upgrade.maxLevel}',
                            style: TextStyle(
                              color: maxed
                                  ? WesternCartoonTheme.inkBlack
                                  : WesternCartoonTheme.sheriffGold,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      upgrade.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: WesternCartoonTheme.saloonWoodDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 10),

          // Level Pips (0..5) + Accumulated Bonus Badge
          Row(
            children: <Widget>[
              for (var i = 0; i < upgrade.maxLevel; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: Container(
                    width: compact ? 18 : 22,
                    height: compact ? 10 : 12,
                    decoration: BoxDecoration(
                      color: i < level
                          ? WesternCartoonTheme.sheriffGold
                          : WesternCartoonTheme.saloonWoodDark.withValues(
                              alpha: 0.25,
                            ),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: WesternCartoonTheme.inkBlack,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _formattedBonus(upgrade, level),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WesternCartoonTheme.cactusGreen,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 10),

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
              onPressed: canAfford
                  ? () => meta.upgradeCantinaStat(
                      upgrade,
                      characterId: characterId,
                    )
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
        final spacing = 14.0;
        final cardW =
            ((inner.maxWidth - spacing * (columns - 1)) / columns).clamp(
              220.0,
              520.0,
            );
        return Wrap(
          spacing: spacing,
          runSpacing: 12,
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
            padding: const EdgeInsets.only(bottom: 10),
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
    final canAfford = meta.canAffordCrossWeapon(
      characterId: activeHero.id,
      weaponId: offer.weaponId,
      nativeStarterWeaponId: activeHero.startingWeaponId,
    );

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: compact ? 46 : 54,
                height: compact ? 46 : 54,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.saloonWoodDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 2.6,
                  ),
                ),
                child: WesternAssetImage(assetPath: offer.iconAsset),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      offer.weaponName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.inkBlack,
                        fontWeight: FontWeight.w900,
                        fontSize: compact ? 14.5 : 16.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: WesternCartoonTheme.saloonWoodDark,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'De ${offer.ownerCharacterName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: WesternCartoonTheme.sheriffGold,
                          fontWeight: FontWeight.w800,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      offer.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: WesternCartoonTheme.saloonWoodDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 10),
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
          else
            WesternPlankButton(
              label: 'COMPRAR (${offer.weaponName})',
              goldCost: offer.goldCost,
              fillColor: canAfford
                  ? WesternCartoonTheme.sunsetOrange
                  : WesternCartoonTheme.saloonWoodDark,
              width: double.infinity,
              compact: true,
              onPressed: canAfford
                  ? () => meta.unlockCrossWeapon(
                      characterId: activeHero.id,
                      weaponId: offer.weaponId,
                      nativeStarterWeaponId: activeHero.startingWeaponId,
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

class _BonusPillText extends StatelessWidget {
  const _BonusPillText({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          '$label: ',
          style: const TextStyle(
            color: WesternCartoonTheme.saloonWoodDark,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: WesternCartoonTheme.inkBlack,
            fontWeight: FontWeight.w900,
            fontSize: 12.5,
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
