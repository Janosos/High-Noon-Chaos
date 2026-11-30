import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/character_model.dart';
import '../../models/meta_progression.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';
import 'slot_machine_overlay.dart';

/// Interactive "SE BUSCA" Wanted Poster carousel showcasing the 29-character
/// Wild West roster with rarity-themed poster frames (`wanted_frame_*.png`),
/// mysterious dark silhouettes for locked cowboys, direct Saloon Slot Machine
/// shortcut (`TRAGAPERRAS`), and **strictly horizontal-only** scrolling across
/// Mobile Portrait, Mobile Landscape, Tablet, and Desktop viewports.
class CharacterSelectOverlay extends StatefulWidget {
  const CharacterSelectOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<CharacterSelectOverlay> createState() => _CharacterSelectOverlayState();
}

class _CharacterSelectOverlayState extends State<CharacterSelectOverlay> {
  final ScrollController _carouselController = ScrollController();
  int _focusedIndex = 0;
  CharacterRarity? _selectedRarityFilter;

  @override
  void initState() {
    super.initState();
    _syncInitialFocus();
    _ensureFullCatalogLoaded();
  }

  List<CharacterModel> _filteredRoster(List<CharacterModel> allHeroes) {
    final filter = _selectedRarityFilter;
    if (filter == null) {
      return allHeroes;
    }
    return allHeroes.where((c) => c.rarity == filter).toList(growable: false);
  }

  void _syncInitialFocus() {
    final roster = _filteredRoster(widget.game.characterCatalog.all);
    final idx = roster.indexWhere(
      (c) => c.id == widget.game.metaProgression.selectedCharacterId,
    );
    _focusedIndex = idx >= 0 ? idx : 0;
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
      } catch (_) {}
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
    WesternAudioService.instance.playButtonTap();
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

  void _applyRarityFilter(CharacterRarity? rarity) {
    WesternAudioService.instance.playButtonTap();
    setState(() {
      _selectedRarityFilter = rarity;
      _focusedIndex = 0;
    });
    if (_carouselController.hasClients) {
      _carouselController.jumpTo(0);
    }
  }

  (String name, String iconAsset) _resolveWeaponDisplay(CharacterModel hero) {
    final fromCatalog = widget.game.weaponCatalog.weaponById(
      hero.startingWeaponId,
    );
    if (fromCatalog != null) {
      return (fromCatalog.name, fromCatalog.iconAsset);
    }
    final offer = CantinaCrossWeaponOffer.byWeaponId(hero.startingWeaponId);
    if (offer != null) {
      return (offer.weaponName, offer.iconAsset);
    }
    return (
      hero.startingWeaponId.replaceAll('_', ' '),
      AssetPaths.weaponOrPassiveIcon(hero.startingWeaponId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.game.metaProgression;

    return AnimatedBuilder(
      animation: meta,
      builder: (context, _) {
        final allHeroes = widget.game.characterCatalog.all;
        final roster = _filteredRoster(allHeroes);
        if (_focusedIndex >= roster.length && roster.isNotEmpty) {
          _focusedIndex = roster.length - 1;
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isShort = constraints.maxHeight < 520;
            final isNarrow = constraints.maxWidth < 500;
            final isTablet = constraints.biggest.shortestSide >= 600;
            final compact = isShort || isNarrow;
            final posterGap = compact ? 12.0 : (isTablet ? 20.0 : 18.0);
            final estimatedPosterWidth = isNarrow
                ? (constraints.maxWidth - 46.0).clamp(215.0, 305.0)
                : (isShort ? 330.0 : (isTablet ? 336.0 : 308.0));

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
                      horizontal: compact ? 10 : (isTablet ? 24 : 20),
                      vertical: compact ? 5 : (isTablet ? 14 : 12),
                    ),
                    child: Column(
                      children: <Widget>[
                        _buildTopHeader(
                          compact: compact,
                          isNarrow: isNarrow,
                          allHeroes: allHeroes,
                          visibleCount: roster.length,
                          posterStride: estimatedPosterWidth + posterGap,
                        ),
                        SizedBox(height: compact ? 4 : 8),
                        _buildRarityFilterStrip(
                          allHeroes: allHeroes,
                          compact: compact,
                        ),
                        SizedBox(height: compact ? 4 : 8),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, carouselBox) {
                              final cardHeight = (carouselBox.maxHeight - 4.0)
                                  .clamp(120.0, 560.0);
                              final useLandscapeCard = cardHeight < 295.0;
                              final posterWidth = useLandscapeCard
                                  ? min(
                                      carouselBox.maxWidth - 20.0,
                                      366.0,
                                    ).clamp(250.0, 366.0)
                                  : (isNarrow
                                        ? (carouselBox.maxWidth - 36.0).clamp(
                                            210.0,
                                            308.0,
                                          )
                                        : (isTablet ? 336.0 : 308.0));

                              return Listener(
                                onPointerSignal: (event) {
                                  if (event is PointerScrollEvent &&
                                      _carouselController.hasClients) {
                                    final delta = event.scrollDelta.dy != 0
                                        ? event.scrollDelta.dy
                                        : event.scrollDelta.dx;
                                    final nextOffset =
                                        (_carouselController.offset + delta)
                                            .clamp(
                                              0.0,
                                              _carouselController
                                                  .position
                                                  .maxScrollExtent,
                                            );
                                    _carouselController.jumpTo(nextOffset);
                                  }
                                },
                                child: ScrollConfiguration(
                                  behavior: ScrollConfiguration.of(context)
                                      .copyWith(
                                        dragDevices: const <PointerDeviceKind>{
                                          PointerDeviceKind.touch,
                                          PointerDeviceKind.mouse,
                                          PointerDeviceKind.trackpad,
                                          PointerDeviceKind.stylus,
                                        },
                                      ),
                                  // Strictly horizontal-only scroll (NO vertical scroll wrapper!)
                                  child: SingleChildScrollView(
                                    key: const Key(
                                      'character_select_horizontal_carousel',
                                    ),
                                    controller: _carouselController,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(
                                      parent: AlwaysScrollableScrollPhysics(),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        for (
                                          var i = 0;
                                          i < roster.length;
                                          i++
                                        ) ...<Widget>[
                                          if (i > 0) SizedBox(width: posterGap),
                                          SizedBox(
                                            width: posterWidth,
                                            height: cardHeight,
                                            child: _buildWantedPosterCard(
                                              hero: roster[i],
                                              isFocused: i == _focusedIndex,
                                              cardHeight: cardHeight,
                                              useLandscapeCard:
                                                  useLandscapeCard,
                                              onFocusTap: () {
                                                WesternAudioService.instance
                                                    .playButtonTap();
                                                setState(
                                                  () => _focusedIndex = i,
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(height: compact ? 4 : 8),
                        _buildBottomBar(compact: compact, isNarrow: isNarrow),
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
    required bool isNarrow,
    required List<CharacterModel> allHeroes,
    required int visibleCount,
    required double posterStride,
  }) {
    final meta = widget.game.metaProgression;
    final unlockedCount = allHeroes
        .where((c) => meta.isCharacterUnlocked(c.id))
        .length;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 5 : 9,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 16),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.badge_rounded,
            color: WesternCartoonTheme.sheriffGold,
            size: compact ? 18 : 24,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    'CARTELES SE BUSCA',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WesternCartoonTheme.outlinedDisplayStyle(
                      fontSize: compact ? 15 : 22,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                WesternStatPill(
                  icon: Icons.groups_rounded,
                  value: '$unlockedCount/${allHeroes.length}',
                  accentColor: WesternCartoonTheme.parchmentCream,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (!isNarrow) ...<Widget>[
            WesternPlankButton(
              label: 'TRAGAPERRAS',
              icon: Icons.casino_rounded,
              fillColor: WesternCartoonTheme.evolvedViolet,
              compact: true,
              onPressed: widget.game.openSlotMachine,
            ),
            const SizedBox(width: 6),
          ] else ...<Widget>[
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
                  size: 18,
                  color: WesternCartoonTheme.parchmentCream,
                ),
              ),
            ),
            const SizedBox(width: 5),
          ],
          WesternStatPill(
            assetIcon: AssetPaths.iconCasinoToken,
            value: '${meta.casinoTokens}',
            accentColor: WesternCartoonTheme.sheriffGold,
            compact: true,
          ),
          if (!isNarrow) ...<Widget>[
            const SizedBox(width: 6),
            WesternGoldBadge(gold: meta.totalGold, compact: compact),
            const SizedBox(width: 6),
            _CarouselNavArrow(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Anterior',
              compact: compact,
              onTap: () => _scrollToIndex(
                _focusedIndex - 1,
                posterStride,
                visibleCount,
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
                visibleCount,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRarityFilterStrip({
    required List<CharacterModel> allHeroes,
    required bool compact,
  }) {
    final filters = <(CharacterRarity?, String, Color)>[
      (null, 'Todos (${allHeroes.length})', WesternCartoonTheme.sheriffGold),
      (
        CharacterRarity.common,
        'Comunes',
        SlotMachineOverlay.rarityColor(CharacterRarity.common),
      ),
      (
        CharacterRarity.rare,
        'Raros',
        SlotMachineOverlay.rarityColor(CharacterRarity.rare),
      ),
      (
        CharacterRarity.epic,
        'Épicos',
        SlotMachineOverlay.rarityColor(CharacterRarity.epic),
      ),
      (
        CharacterRarity.legendary,
        'Legendarios',
        SlotMachineOverlay.rarityColor(CharacterRarity.legendary),
      ),
    ];

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            for (final (rarity, label, accent) in filters)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () => _applyRarityFilter(rarity),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 9 : 12,
                      vertical: compact ? 3 : 5,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedRarityFilter == rarity
                          ? accent
                          : WesternCartoonTheme.saloonWoodDark.withValues(
                              alpha: 0.90,
                            ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _selectedRarityFilter == rarity
                            ? WesternCartoonTheme.inkBlack
                            : accent.withValues(alpha: 0.72),
                        width: 2.0,
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: _selectedRarityFilter == rarity
                            ? WesternCartoonTheme.inkBlack
                            : accent,
                        fontWeight: FontWeight.w900,
                        fontSize: compact ? 11 : 12.5,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWantedPosterCard({
    required CharacterModel hero,
    required bool isFocused,
    required double cardHeight,
    required bool useLandscapeCard,
    required VoidCallback onFocusTap,
  }) {
    final meta = widget.game.metaProgression;
    final unlocked = meta.isCharacterUnlocked(hero.id);
    final isSelected = unlocked && meta.selectedCharacterId == hero.id;
    final rarityAccent = SlotMachineOverlay.rarityColor(hero.rarity);
    final rarityBg = SlotMachineOverlay.rarityBadgeBackground(hero.rarity);
    final (weaponName, weaponIcon) = _resolveWeaponDisplay(hero);

    return GestureDetector(
      onTap: onFocusTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: isSelected
              ? Border.all(color: WesternCartoonTheme.sheriffGold, width: 3.6)
              : isFocused
              ? Border.all(color: rarityAccent, width: 2.6)
              : Border.all(
                  color: rarityAccent.withValues(alpha: 0.55),
                  width: 1.8,
                ),
          boxShadow: WesternCartoonTheme.hardCartoonShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Positioned.fill(
                child: DecoratedBox(
                  decoration: WesternCartoonTheme.wantedPosterDecoration(
                    borderRadius: 0,
                  ),
                ),
              ),
              Positioned.fill(
                child: WesternAssetImage(
                  assetPath: hero.rarity.wantedFrameAsset,
                  fit: BoxFit.fill,
                  fallbackIcon: Icons.badge_rounded,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  useLandscapeCard ? 10 : 13,
                  useLandscapeCard ? 8 : 10,
                  useLandscapeCard ? 10 : 13,
                  useLandscapeCard ? 8 : 11,
                ),
                child: useLandscapeCard
                    ? _buildLandscapePosterContent(
                        hero: hero,
                        unlocked: unlocked,
                        isSelected: isSelected,
                        rarityAccent: rarityAccent,
                        rarityBg: rarityBg,
                        weaponName: weaponName,
                        weaponIcon: weaponIcon,
                      )
                    : _buildPortraitPosterContent(
                        hero: hero,
                        unlocked: unlocked,
                        isSelected: isSelected,
                        rarityAccent: rarityAccent,
                        rarityBg: rarityBg,
                        weaponName: weaponName,
                        weaponIcon: weaponIcon,
                        cardHeight: cardHeight,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitPosterContent({
    required CharacterModel hero,
    required bool unlocked,
    required bool isSelected,
    required Color rarityAccent,
    required Color rarityBg,
    required String weaponName,
    required String weaponIcon,
    required double cardHeight,
  }) {
    final showStats = cardHeight >= 345.0;
    final showLore = cardHeight >= 455.0;
    final tight = cardHeight < 380.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildPosterStatusHeader(
          hero: hero,
          unlocked: unlocked,
          isSelected: isSelected,
          rarityAccent: rarityAccent,
          rarityBg: rarityBg,
          compact: tight,
        ),
        SizedBox(height: tight ? 4 : 6),

        // Flex-sized Portrait Window (fits remaining card height with 0 vertical scroll!)
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1.0,
              child: _buildHeroPortraitSquare(
                hero: hero,
                unlocked: unlocked,
                rarityAccent: rarityAccent,
                rarityBg: rarityBg,
                compact: tight,
              ),
            ),
          ),
        ),
        SizedBox(height: tight ? 4 : 6),

        // Name & Subtitle Plaque
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 8,
            vertical: tight ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: WesternCartoonTheme.parchmentCream.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                unlocked ? hero.name : 'VAQUERO MISTERIOSO',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: WesternCartoonTheme.inkBlack,
                  fontWeight: FontWeight.w900,
                  fontSize: tight ? 14 : 16.5,
                ),
              ),
              Text(
                unlocked
                    ? hero.title
                    : 'Rareza ${hero.rarity.displayLabel} • Solo en Tragaperras',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: WesternCartoonTheme.saloonWoodMid,
                  fontWeight: FontWeight.w800,
                  fontSize: tight ? 10 : 11,
                ),
              ),
              if (showLore) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  unlocked
                      ? hero.lore
                      : 'Jala la palanca en la Tragaperras de la Cantina para reclutar a este forajido.',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WesternCartoonTheme.saloonWoodDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5,
                    height: 1.15,
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: tight ? 4 : 6),

        _buildWeaponBox(
          unlocked: unlocked,
          weaponName: weaponName,
          weaponIcon: weaponIcon,
          rarityAccent: rarityAccent,
          compact: tight,
        ),
        SizedBox(height: tight ? 4 : 6),

        _buildPassiveBox(
          hero: hero,
          unlocked: unlocked,
          maxLines: tight ? 1 : 2,
        ),

        if (showStats) ...<Widget>[
          SizedBox(height: tight ? 4 : 6),
          Wrap(
            spacing: 4,
            runSpacing: 3,
            alignment: WrapAlignment.center,
            children: <Widget>[
              _HeroStatChip(
                label: 'HP',
                value: unlocked ? '${hero.stats.maxHp.round()}' : '?',
              ),
              _HeroStatChip(
                label: 'VEL',
                value: unlocked ? '${hero.stats.moveSpeed.round()}' : '?',
              ),
              _HeroStatChip(
                label: 'DAÑO',
                value: unlocked
                    ? '${(hero.stats.damageMultiplier * 100).round()}%'
                    : '?',
              ),
              _HeroStatChip(
                label: 'CRÍT',
                value: unlocked
                    ? '${(hero.stats.critChance * 100).round()}%'
                    : '?',
              ),
            ],
          ),
        ],
        SizedBox(height: tight ? 5 : 8),

        _buildPosterActionButton(
          hero: hero,
          unlocked: unlocked,
          isSelected: isSelected,
          ultraCompact: tight,
        ),
      ],
    );
  }

  Widget _buildLandscapePosterContent({
    required CharacterModel hero,
    required bool unlocked,
    required bool isSelected,
    required Color rarityAccent,
    required Color rarityBg,
    required String weaponName,
    required String weaponIcon,
  }) {
    return Row(
      children: <Widget>[
        AspectRatio(
          aspectRatio: 0.88,
          child: Column(
            children: <Widget>[
              _buildRarityBadgeOnly(
                hero: hero,
                rarityAccent: rarityAccent,
                rarityBg: rarityBg,
                compact: true,
              ),
              const SizedBox(height: 4),
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: _buildHeroPortraitSquare(
                    hero: hero,
                    unlocked: unlocked,
                    rarityAccent: rarityAccent,
                    rarityBg: rarityBg,
                    compact: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.parchmentCream.withValues(
                    alpha: 0.94,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 1.8,
                  ),
                ),
                child: Text(
                  unlocked ? hero.name : 'VAQUERO MISTERIOSO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WesternCartoonTheme.inkBlack,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
              _buildWeaponBox(
                unlocked: unlocked,
                weaponName: weaponName,
                weaponIcon: weaponIcon,
                rarityAccent: rarityAccent,
                compact: true,
              ),
              _buildPassiveBox(hero: hero, unlocked: unlocked, maxLines: 1),
              _buildPosterActionButton(
                hero: hero,
                unlocked: unlocked,
                isSelected: isSelected,
                ultraCompact: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRarityBadgeOnly({
    required CharacterModel hero,
    required Color rarityAccent,
    required Color rarityBg,
    required bool compact,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: rarityBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: rarityAccent, width: 1.8),
      ),
      child: Text(
        hero.rarity.displayLabel,
        style: WesternCartoonTheme.outlinedLabelStyle(
          fontSize: compact ? 9.5 : 11,
          color: rarityAccent,
        ),
      ),
    );
  }

  Widget _buildPosterStatusHeader({
    required CharacterModel hero,
    required bool unlocked,
    required bool isSelected,
    required Color rarityAccent,
    required Color rarityBg,
    required bool compact,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        _buildRarityBadgeOnly(
          hero: hero,
          rarityAccent: rarityAccent,
          rarityBg: rarityBg,
          compact: compact,
        ),
        if (isSelected)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: WesternCartoonTheme.cactusGreen,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: WesternCartoonTheme.inkBlack,
                width: 1.8,
              ),
            ),
            child: Text(
              'SELECCIONADO',
              style: WesternCartoonTheme.outlinedLabelStyle(fontSize: 9.5),
            ),
          )
        else if (!unlocked)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: rarityAccent.withValues(alpha: 0.7),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.lock_rounded, size: 11, color: rarityAccent),
                const SizedBox(width: 3),
                Text(
                  'BLOQUEADO',
                  style: WesternCartoonTheme.outlinedLabelStyle(
                    fontSize: 9.5,
                    color: WesternCartoonTheme.parchmentAged,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildHeroPortraitSquare({
    required CharacterModel hero,
    required bool unlocked,
    required Color rarityAccent,
    required Color rarityBg,
    required bool compact,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: unlocked
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  WesternCartoonTheme.desertSandLight,
                  WesternCartoonTheme.desertSandMid,
                ],
              )
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[rarityBg, const Color(0xFF2B180E)],
              ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: unlocked ? WesternCartoonTheme.inkBlack : rarityAccent,
          width: 2.8,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: unlocked
            ? WesternAssetImage(
                assetPath: hero.portraitAsset,
                fit: BoxFit.cover,
                fallbackIcon: Icons.person_rounded,
              )
            : Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ColorFiltered(
                    colorFilter: const ColorFilter.matrix(<double>[
                      0.06, 0.11, 0.03, 0, 6,
                      0.04, 0.08, 0.02, 0, 4,
                      0.03, 0.05, 0.02, 0, 3,
                      0, 0, 0, 1, 0,
                    ]),
                    child: WesternAssetImage(
                      assetPath: hero.portraitAsset,
                      fit: BoxFit.cover,
                      fallbackIcon: Icons.person_rounded,
                    ),
                  ),
                  Center(
                    child: Text(
                      '???',
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: compact ? 20 : 28,
                        color: rarityAccent.withValues(alpha: 0.90),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildWeaponBox({
    required bool unlocked,
    required String weaponName,
    required String weaponIcon,
    required Color rarityAccent,
    required bool compact,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 7,
        vertical: compact ? 3.5 : 5,
      ),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: compact ? 24 : 32,
            height: compact ? 24 : 32,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: WesternCartoonTheme.saloonWoodMid,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: unlocked ? WesternCartoonTheme.sheriffGold : rarityAccent,
                width: 1.5,
              ),
            ),
            child: unlocked
                ? WesternAssetImage(assetPath: weaponIcon)
                : ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF1A0F0A),
                      BlendMode.srcATop,
                    ),
                    child: WesternAssetImage(assetPath: weaponIcon),
                  ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  'ARMA INICIAL',
                  style: TextStyle(
                    color: WesternCartoonTheme.sheriffGold,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
                Text(
                  unlocked ? weaponName : 'Arma Secreta (???)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WesternCartoonTheme.parchmentCream,
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPassiveBox({
    required CharacterModel hero,
    required bool unlocked,
    required int maxLines,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.parchmentAged.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.auto_awesome_rounded,
                size: 13,
                color: WesternCartoonTheme.sunsetOrange,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  unlocked ? 'PASIVA: ${hero.passive.name}' : 'PASIVA: ???',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WesternCartoonTheme.inkBlack,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          Text(
            unlocked
                ? hero.passive.description
                : 'Reclútalo en la Tragaperras para desvelar su habilidad.',
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: WesternCartoonTheme.saloonWoodDark,
              fontWeight: FontWeight.w700,
              fontSize: 10,
              height: 1.12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPosterActionButton({
    required CharacterModel hero,
    required bool unlocked,
    required bool isSelected,
    required bool ultraCompact,
  }) {
    final meta = widget.game.metaProgression;
    final pad = ultraCompact
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
        : null;
    final fSize = ultraCompact ? 13.0 : null;

    if (!unlocked) {
      return WesternPlankButton(
        label: 'IR A TRAGAPERRAS',
        icon: Icons.casino_rounded,
        fillColor: WesternCartoonTheme.evolvedViolet,
        width: double.infinity,
        compact: true,
        padding: pad,
        fontSize: fSize,
        onPressed: widget.game.openSlotMachine,
      );
    }
    if (isSelected) {
      return WesternPlankButton(
        label: '¡A DUELO!',
        icon: Icons.play_arrow_rounded,
        fillColor: WesternCartoonTheme.cactusGreen,
        width: double.infinity,
        compact: true,
        padding: pad,
        fontSize: fSize,
        onPressed: () => widget.game.startRun(characterId: hero.id),
      );
    }
    return WesternPlankButton(
      label: 'ELEGIR',
      icon: Icons.check_circle_outline_rounded,
      fillColor: WesternCartoonTheme.saloonWoodMid,
      width: double.infinity,
      compact: true,
      padding: pad,
      fontSize: fSize,
      onPressed: () => meta.selectCharacter(hero.id),
    );
  }

  Widget _buildBottomBar({required bool compact, required bool isNarrow}) {
    final selectedHero = widget.game.selectedCharacter;
    if (isNarrow) {
      return Row(
        children: <Widget>[
          Expanded(
            flex: 4,
            child: WesternPlankButton(
              label: 'SALOON',
              icon: Icons.arrow_back_rounded,
              fillColor: WesternCartoonTheme.saloonWoodDark,
              compact: true,
              fontSize: 12.5,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              onPressed: widget.game.showMainMenu,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: WesternPlankButton(
              label: '¡A DUELO! (${selectedHero.name})',
              icon: Icons.play_arrow_rounded,
              fillColor: WesternCartoonTheme.cactusGreen,
              compact: true,
              fontSize: 12.5,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              onPressed: widget.game.startRun,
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
          label: '¡A DUELO! (${selectedHero.name.toUpperCase()})',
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
