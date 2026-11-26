import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../game/high_noon_game.dart';
import '../../models/character_model.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';

/// Interactive "SE BUSCA" Wanted Poster carousel (`wanted_poster_frame.png`)
/// showcasing the 3 playable MVP cowboys and the 4 upcoming expansion cowboys
/// from `characters.json`, with gold unlocking, selection, and direct duel launch.
class CharacterSelectOverlay extends StatefulWidget {
  const CharacterSelectOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<CharacterSelectOverlay> createState() => _CharacterSelectOverlayState();
}

class _CharacterSelectOverlayState extends State<CharacterSelectOverlay> {
  final ScrollController _carouselController = ScrollController();
  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    _syncInitialFocus();
    _ensureFullCatalogLoaded();
  }

  void _syncInitialFocus() {
    final roster = widget.game.characterCatalog.all;
    final idx = roster.indexWhere(
      (c) => c.id == widget.game.metaProgression.selectedCharacterId,
    );
    if (idx >= 0) {
      _focusedIndex = idx;
    }
  }

  Future<void> _ensureFullCatalogLoaded() async {
    if (widget.game.characterCatalog.all.length <= 1) {
      try {
        final loaded = await CharacterCatalog.load();
        if (!mounted) {
          return;
        }
        setState(() {
          widget.game.characterCatalog = loaded;
          _syncInitialFocus();
        });
      } catch (_) {
        // Keep fallback catalog if asset bundle is unavailable.
      }
    }
    if (widget.game.weaponCatalog.weapons.isEmpty) {
      try {
        final loadedWeapons = await WeaponCatalog.load();
        if (!mounted) {
          return;
        }
        setState(() {
          widget.game.weaponCatalog = loadedWeapons;
        });
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

  void _scrollToIndex(int index, double posterStride, int totalCount) {
    if (totalCount <= 0) {
      return;
    }
    final clamped = index.clamp(0, totalCount - 1);
    setState(() => _focusedIndex = clamped);
    if (_carouselController.hasClients) {
      final maxExtent = _carouselController.position.maxScrollExtent;
      final target = (clamped * posterStride).clamp(0.0, maxExtent);
      _carouselController.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  (String name, String iconAsset) _resolveWeaponDisplay(CharacterModel hero) {
    final fromCatalog = widget.game.weaponCatalog.weaponById(
      hero.startingWeaponId,
    );
    if (fromCatalog != null) {
      return (fromCatalog.name, fromCatalog.iconAsset);
    }
    switch (hero.startingWeaponId) {
      case WeaponDefinition.idRevolverAccionSimple:
        return (
          'Revólver de Acción Simple',
          AssetPaths.iconRevolverAccionSimple,
        );
      case WeaponDefinition.idLazoGiratorio:
        return ('Lazo Giratorio', AssetPaths.iconLazoGiratorio);
      case WeaponDefinition.idRifleFrancotirador:
        return ('Rifle de Francotirador', AssetPaths.iconRifleFrancotirador);
      case WeaponDefinition.idDobleRevolver:
        return ('Doble Revólver', AssetPaths.iconDobleRevolver);
      case WeaponDefinition.idLenguetazoRapido:
        return ('Lengüetazo Rápido', AssetPaths.iconLenguetazoRapido);
      case WeaponDefinition.idEstucheLanzacohetes:
        return ('Estuche Lanzacohetes', AssetPaths.iconEstucheLanzacohetes);
      case WeaponDefinition.idCadenaDeFuego:
        return ('Cadena de Fuego', AssetPaths.iconCadenaDeFuego);
      default:
        return (
          hero.startingWeaponId.replaceAll('_', ' '),
          AssetPaths.iconRevolverAccionSimple,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.game.metaProgression;

    return AnimatedBuilder(
      animation: meta,
      builder: (context, _) {
        final roster = widget.game.characterCatalog.all;
        return LayoutBuilder(
          builder: (context, constraints) {
            final isShort = constraints.maxHeight < 520;
            final isNarrow = constraints.maxWidth < 460;
            final compact = isShort || isNarrow;
            final posterWidth = min(
              isNarrow ? constraints.maxWidth - 44 : (isShort ? 268.0 : 308.0),
              320.0,
            ).clamp(220.0, 320.0);
            final posterGap = compact ? 12.0 : 18.0;
            final posterStride = posterWidth + posterGap;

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
                    color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.80),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : 20,
                      vertical: compact ? 6 : 14,
                    ),
                    child: Column(
                      children: <Widget>[
                        _buildTopHeader(
                          compact: compact,
                          rosterCount: roster.length,
                          posterStride: posterStride,
                        ),
                        SizedBox(height: compact ? 6 : 10),
                        _buildQuickRosterStrip(
                          roster: roster,
                          posterStride: posterStride,
                          compact: compact,
                        ),
                        SizedBox(height: compact ? 6 : 10),
                        Expanded(
                          child: SingleChildScrollView(
                            child: SingleChildScrollView(
                              controller: _carouselController,
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  for (var i = 0; i < roster.length; i++) ...<
                                    Widget
                                  >[
                                    if (i > 0) SizedBox(width: posterGap),
                                    SizedBox(
                                      width: posterWidth,
                                      child: _buildWantedPosterCard(
                                        hero: roster[i],
                                        isFocused: i == _focusedIndex,
                                        compact: compact,
                                        onFocusTap: () =>
                                            setState(() => _focusedIndex = i),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 6 : 10),
                        _buildBottomBar(compact: compact),
                      ],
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

  Widget _buildTopHeader({
    required bool compact,
    required int rosterCount,
    required double posterStride,
  }) {
    final meta = widget.game.metaProgression;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 6 : 10,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 16),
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
                Icons.badge_rounded,
                color: WesternCartoonTheme.sheriffGold,
                size: compact ? 20 : 24,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'CARTELES SE BUSCA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WesternCartoonTheme.outlinedDisplayStyle(
                    fontSize: compact ? 17 : 24,
                  ),
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              WesternGoldBadge(gold: meta.totalGold, compact: compact),
              const SizedBox(width: 8),
              _CarouselNavArrow(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Anterior',
                compact: compact,
                onTap: () => _scrollToIndex(
                  _focusedIndex - 1,
                  posterStride,
                  rosterCount,
                ),
              ),
              const SizedBox(width: 4),
              _CarouselNavArrow(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Siguiente',
                compact: compact,
                onTap: () => _scrollToIndex(
                  _focusedIndex + 1,
                  posterStride,
                  rosterCount,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickRosterStrip({
    required List<CharacterModel> roster,
    required double posterStride,
    required bool compact,
  }) {
    final meta = widget.game.metaProgression;
    return SizedBox(
      height: compact ? 28 : 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: roster.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final hero = roster[index];
          final isSelected = meta.selectedCharacterId == hero.id;
          final isFocused = index == _focusedIndex;
          final isExpansion = !hero.isPlayableMvp;

          return GestureDetector(
            onTap: () => _scrollToIndex(index, posterStride, roster.length),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 11,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? WesternCartoonTheme.cactusGreen
                    : isFocused
                    ? WesternCartoonTheme.saloonWoodLight
                    : WesternCartoonTheme.saloonWoodDark,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isFocused
                      ? WesternCartoonTheme.sheriffGold
                      : WesternCartoonTheme.inkBlack,
                  width: 2.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (isExpansion) ...<Widget>[
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: WesternCartoonTheme.parchmentAged,
                    ),
                    const SizedBox(width: 4),
                  ] else if (isSelected) ...<Widget>[
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: WesternCartoonTheme.sheriffGold,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    hero.name,
                    style: WesternCartoonTheme.outlinedLabelStyle(
                      fontSize: compact ? 11 : 12,
                      color: isExpansion
                          ? WesternCartoonTheme.parchmentAged
                          : WesternCartoonTheme.parchmentCream,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWantedPosterCard({
    required CharacterModel hero,
    required bool isFocused,
    required bool compact,
    required VoidCallback onFocusTap,
  }) {
    final meta = widget.game.metaProgression;
    final unlocked = hero.isPlayableMvp && meta.isCharacterUnlocked(hero.id);
    final isSelected = unlocked && meta.selectedCharacterId == hero.id;
    final canAfford = hero.isPlayableMvp && meta.totalGold >= hero.unlockCost;
    final (weaponName, weaponIcon) = _resolveWeaponDisplay(hero);

    final portraitHeight = compact ? 100.0 : 152.0;

    return GestureDetector(
      onTap: onFocusTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: isSelected
              ? Border.all(color: WesternCartoonTheme.sheriffGold, width: 3.5)
              : isFocused
              ? Border.all(
                  color: WesternCartoonTheme.parchmentCream.withValues(
                    alpha: 0.65,
                  ),
                  width: 2.0,
                )
              : null,
          boxShadow: WesternCartoonTheme.hardCartoonShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: <Widget>[
              // Authentic Wanted Poster Frame PNG (`wanted_poster_frame.png`)
              const Positioned.fill(
                child: WesternAssetImage(
                  assetPath: AssetPaths.wantedPosterFrame,
                  fit: BoxFit.fill,
                ),
              ),

              Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 14 : 18,
                  compact ? 38 : 48,
                  compact ? 14 : 18,
                  compact ? 12 : 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Portrait Window + Status Stamps
                    SizedBox(
                      height: portraitHeight,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          Container(
                            width: portraitHeight,
                            height: portraitHeight,
                            decoration: BoxDecoration(
                              color: WesternCartoonTheme.desertSandLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: WesternCartoonTheme.inkBlack,
                                width: 2.8,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: ColorFiltered(
                                colorFilter: (!unlocked || !hero.isPlayableMvp)
                                    ? ColorFilter.mode(
                                        WesternCartoonTheme.saloonWoodDark
                                            .withValues(alpha: 0.30),
                                        BlendMode.darken,
                                      )
                                    : const ColorFilter.mode(
                                        Colors.transparent,
                                        BlendMode.dst,
                                      ),
                                child: Image.asset(
                                  hero.portraitFlutterPath,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          if (isSelected)
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: WesternCartoonTheme.cactusGreen,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: WesternCartoonTheme.inkBlack,
                                    width: 2.0,
                                  ),
                                ),
                                child: Text(
                                  'SELECCIONADO',
                                  style: WesternCartoonTheme.outlinedLabelStyle(
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ),
                          if (!hero.isPlayableMvp)
                            Transform.rotate(
                              angle: -0.18,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: WesternCartoonTheme.banditCrimson
                                      .withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: WesternCartoonTheme.inkBlack,
                                    width: 2.6,
                                  ),
                                ),
                                child: Text(
                                  'PRÓXIMAMENTE',
                                  style: WesternCartoonTheme.outlinedDisplayStyle(
                                    fontSize: compact ? 13 : 15,
                                    color: WesternCartoonTheme.sheriffGold,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                            )
                          else if (!unlocked)
                            Positioned(
                              bottom: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: WesternCartoonTheme.inkBlack
                                      .withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: WesternCartoonTheme.sheriffGold,
                                    width: 1.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(
                                      Icons.lock_rounded,
                                      size: 13,
                                      color: WesternCartoonTheme.sheriffGold,
                                    ),
                                    const SizedBox(width: 4),
                                    const WesternAssetImage(
                                      assetPath: AssetPaths.iconGoldCoin,
                                      width: 14,
                                      height: 14,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${hero.unlockCost} ORO',
                                      style: WesternCartoonTheme
                                          .outlinedLabelStyle(
                                            fontSize: 11,
                                            color:
                                                WesternCartoonTheme.sheriffGold,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 6 : 8),

                    // Cowboy Name & Subtitle
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: compact ? 4 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: WesternCartoonTheme.parchmentCream.withValues(
                          alpha: 0.92,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: WesternCartoonTheme.inkBlack,
                          width: 2.0,
                        ),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            hero.name,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: WesternCartoonTheme.inkBlack,
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 15 : 17.5,
                            ),
                          ),
                          Text(
                            hero.title,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: WesternCartoonTheme.saloonWoodMid,
                              fontWeight: FontWeight.w800,
                              fontSize: compact ? 11 : 12,
                            ),
                          ),
                          if (!compact) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              hero.lore,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: WesternCartoonTheme.saloonWoodDark,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 5 : 7),

                    // Starting Weapon (64x64 icon)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: WesternCartoonTheme.saloonWoodDark.withValues(
                          alpha: 0.92,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: WesternCartoonTheme.inkBlack,
                          width: 2.0,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: compact ? 28 : 34,
                            height: compact ? 28 : 34,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: WesternCartoonTheme.saloonWoodMid,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: WesternCartoonTheme.sheriffGold,
                                width: 1.6,
                              ),
                            ),
                            child: WesternAssetImage(assetPath: weaponIcon),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text(
                                  'ARMA INICIAL',
                                  style: TextStyle(
                                    color: WesternCartoonTheme.sheriffGold,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  weaponName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: WesternCartoonTheme.parchmentCream,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 5 : 7),

                    // Signature Passive Box
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: WesternCartoonTheme.parchmentAged.withValues(
                          alpha: 0.95,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: WesternCartoonTheme.inkBlack,
                          width: 2.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 14,
                                color: WesternCartoonTheme.sunsetOrange,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'PASIVA: ${hero.passive.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: WesternCartoonTheme.inkBlack,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hero.passive.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: WesternCartoonTheme.saloonWoodDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 5 : 7),

                    // Stat Chips Row
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      children: <Widget>[
                        _HeroStatChip(
                          label: 'HP',
                          value: '${hero.stats.maxHp.round()}',
                        ),
                        _HeroStatChip(
                          label: 'VEL',
                          value: '${hero.stats.moveSpeed.round()}',
                        ),
                        _HeroStatChip(
                          label: 'DAÑO',
                          value:
                              '${(hero.stats.damageMultiplier * 100).round()}%',
                        ),
                        _HeroStatChip(
                          label: 'CRÍT',
                          value: '${(hero.stats.critChance * 100).round()}%',
                        ),
                      ],
                    ),
                    SizedBox(height: compact ? 6 : 10),

                    // Poster Action Button(s)
                    if (!hero.isPlayableMvp)
                      const WesternPlankButton(
                        label: 'PRÓXIMAMENTE',
                        icon: Icons.hourglass_bottom_rounded,
                        width: double.infinity,
                        compact: true,
                        onPressed: null,
                      )
                    else if (!unlocked)
                      WesternPlankButton(
                        label: 'DESBLOQUEAR',
                        goldCost: hero.unlockCost,
                        fillColor: canAfford
                            ? WesternCartoonTheme.sunsetOrange
                            : WesternCartoonTheme.saloonWoodDark,
                        width: double.infinity,
                        compact: true,
                        onPressed: canAfford
                            ? () => meta.unlockCharacter(hero)
                            : null,
                      )
                    else if (isSelected)
                      WesternPlankButton(
                        label: '¡A DUELO!',
                        icon: Icons.play_arrow_rounded,
                        fillColor: WesternCartoonTheme.cactusGreen,
                        width: double.infinity,
                        compact: true,
                        onPressed: () =>
                            widget.game.startRun(characterId: hero.id),
                      )
                    else
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: WesternPlankButton(
                              label: 'ELEGIR',
                              fillColor: WesternCartoonTheme.saloonWoodMid,
                              compact: true,
                              onPressed: () => meta.selectCharacter(hero.id),
                            ),
                          ),
                          const SizedBox(width: 6),
                          WesternPlankButton(
                            label: 'JUGAR',
                            fillColor: WesternCartoonTheme.cactusGreen,
                            compact: true,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            onPressed: () async {
                              await meta.selectCharacter(hero.id);
                              widget.game.startRun(characterId: hero.id);
                            },
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar({required bool compact}) {
    final selectedHero = widget.game.selectedCharacter;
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
          label: 'DUELO CON ${selectedHero.name.toUpperCase()}',
          icon: Icons.play_arrow_rounded,
          fillColor: WesternCartoonTheme.cactusGreen,
          compact: compact,
          onPressed: widget.game.startRun,
        ),
      ],
    );
  }
}

class _CarouselNavArrow extends StatelessWidget {
  const _CarouselNavArrow({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.compact,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dim = compact ? 32.0 : 38.0;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: dim,
          height: dim,
          decoration: WesternCartoonTheme.woodPlankDecoration(
            fillColor: WesternCartoonTheme.saloonWoodMid,
            borderRadius: 10,
            borderWidth: 2.5,
            compactShadow: true,
          ),
          child: Icon(
            icon,
            color: WesternCartoonTheme.sheriffGold,
            size: compact ? 22 : 26,
          ),
        ),
      ),
    );
  }
}

class _HeroStatChip extends StatelessWidget {
  const _HeroStatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 1.5),
      ),
      child: Text(
        '$label $value',
        style: const TextStyle(
          color: WesternCartoonTheme.parchmentCream,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
