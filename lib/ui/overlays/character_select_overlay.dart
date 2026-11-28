import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../game/high_noon_game.dart';
import '../../models/character_model.dart';
import '../../models/meta_progression.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';
import 'slot_machine_overlay.dart';

/// Interactive "SE BUSCA" Wanted Poster carousel showcasing the 29-character
/// Wild West roster with rarity-themed poster frames (`wanted_frame_*.png`),
/// mysterious dark silhouettes for locked cowboys (zero direct gold purchases),
/// direct Saloon Slot Machine shortcut (`TRAGAPERRAS`), and `ELEGIR` -> `¡A DUELO!` flow.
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
    if (idx >= 0) {
      _focusedIndex = idx;
    } else {
      _focusedIndex = 0;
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

  void _applyRarityFilter(CharacterRarity? rarity) {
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
            final isVeryShort = constraints.maxHeight < 440;
            final isNarrow = constraints.maxWidth < 460;
            final isTablet = constraints.biggest.shortestSide >= 600;
            final compact = isShort || isNarrow;
            final posterWidth = isNarrow
                ? (constraints.maxWidth - 36.0).clamp(205.0, 300.0)
                : (isVeryShort
                      ? 258.0
                      : (isTablet ? 336.0 : (isShort ? 268.0 : 308.0)));
            final posterGap = compact ? 12.0 : (isTablet ? 20.0 : 18.0);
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
                      horizontal: compact ? 10 : (isTablet ? 24 : 20),
                      vertical: compact ? 5 : (isTablet ? 14 : 12),
                    ),
                    child: Column(
                      children: <Widget>[
                        _buildTopHeader(
                          compact: compact,
                          allHeroes: allHeroes,
                          visibleCount: roster.length,
                          posterStride: posterStride,
                        ),
                        SizedBox(height: compact ? 4 : 8),
                        _buildRarityFilterStrip(
                          allHeroes: allHeroes,
                          compact: compact,
                        ),
                        SizedBox(height: compact ? 5 : 10),
                        Expanded(
                          child: Listener(
                            onPointerSignal: (event) {
                              if (event is PointerScrollEvent &&
                                  _carouselController.hasClients) {
                                final delta = event.scrollDelta.dy != 0
                                    ? event.scrollDelta.dy
                                    : event.scrollDelta.dx;
                                final nextOffset =
                                    (_carouselController.offset + delta).clamp(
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
                              child: SingleChildScrollView(
                                child: SingleChildScrollView(
                                  controller: _carouselController,
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(
                                    parent: AlwaysScrollableScrollPhysics(),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      for (
                                        var i = 0;
                                        i < roster.length;
                                        i++
                                      ) ...<Widget>[
                                        if (i > 0) SizedBox(width: posterGap),
                                        SizedBox(
                                          width: posterWidth,
                                          child: _buildWantedPosterCard(
                                            hero: roster[i],
                                            isFocused: i == _focusedIndex,
                                            compact: compact,
                                            isVeryShort: isVeryShort,
                                            isTablet: isTablet,
                                            onFocusTap: () => setState(
                                              () => _focusedIndex = i,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 5 : 10),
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
        vertical: compact ? 6 : 9,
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
                    fontSize: compact ? 16 : 22,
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
          Wrap(
            spacing: 6,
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
                value: '${meta.casinoTokens}',
                accentColor: WesternCartoonTheme.sheriffGold,
                compact: true,
              ),
              WesternGoldBadge(gold: meta.totalGold, compact: compact),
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
          ),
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
    required bool compact,
    required bool isVeryShort,
    required bool isTablet,
    required VoidCallback onFocusTap,
  }) {
    final meta = widget.game.metaProgression;
    final unlocked = meta.isCharacterUnlocked(hero.id);
    final isSelected = unlocked && meta.selectedCharacterId == hero.id;
    final rarityAccent = SlotMachineOverlay.rarityColor(hero.rarity);
    final rarityBg = SlotMachineOverlay.rarityBadgeBackground(hero.rarity);
    final (weaponName, weaponIcon) = _resolveWeaponDisplay(hero);

    final portraitHeight = isVeryShort
        ? 78.0
        : (compact ? 98.0 : (isTablet ? 164.0 : 146.0));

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
            children: <Widget>[
              // Base Parchment Fallback Backing
              Positioned.fill(
                child: DecoratedBox(
                  decoration: WesternCartoonTheme.wantedPosterDecoration(
                    borderRadius: 0,
                  ),
                ),
              ),

              // Rarity Wanted Poster Frame Artwork (`wanted_frame_*.png`)
              Positioned.fill(
                child: WesternAssetImage(
                  assetPath: hero.rarity.wantedFrameAsset,
                  fit: BoxFit.fill,
                  fallbackIcon: Icons.badge_rounded,
                ),
              ),

              Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 13 : 17,
                  compact ? 10 : 14,
                  compact ? 13 : 17,
                  compact ? 11 : 15,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Top Poster Rarity + Status Strip
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: rarityBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: rarityAccent, width: 1.8),
                          ),
                          child: Text(
                            hero.rarity.displayLabel,
                            style: WesternCartoonTheme.outlinedLabelStyle(
                              fontSize: compact ? 10 : 11,
                              color: rarityAccent,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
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
                              style: WesternCartoonTheme.outlinedLabelStyle(
                                fontSize: 9.5,
                              ),
                            ),
                          )
                        else if (!unlocked)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: WesternCartoonTheme.inkBlack.withValues(
                                alpha: 0.85,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: rarityAccent.withValues(alpha: 0.7),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.lock_rounded,
                                  size: 11,
                                  color: rarityAccent,
                                ),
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
                    ),
                    SizedBox(height: compact ? 5 : 8),

                    // Portrait Window (Full Color when Unlocked, Mysterious Dark Silhouette when Locked)
                    SizedBox(
                      height: portraitHeight,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          Container(
                            width: portraitHeight,
                            height: portraitHeight,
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
                                      colors: <Color>[
                                        rarityBg,
                                        const Color(0xFF2B180E),
                                      ],
                                    ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: unlocked
                                    ? WesternCartoonTheme.inkBlack
                                    : rarityAccent,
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
                                          colorFilter: const ColorFilter.matrix(
                                            <double>[
                                              0.06, 0.11, 0.03, 0, 6,
                                              0.04, 0.08, 0.02, 0, 4,
                                              0.03, 0.05, 0.02, 0, 3,
                                              0, 0, 0, 1, 0,
                                            ],
                                          ),
                                          child: WesternAssetImage(
                                            assetPath: hero.portraitAsset,
                                            fit: BoxFit.cover,
                                            fallbackIcon: Icons.person_rounded,
                                          ),
                                        ),
                                        Center(
                                          child: Text(
                                            '???',
                                            style: WesternCartoonTheme
                                                .outlinedDisplayStyle(
                                                  fontSize: compact ? 22 : 28,
                                                  color: rarityAccent
                                                      .withValues(alpha: 0.90),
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
                    SizedBox(height: isVeryShort ? 3 : (compact ? 5 : 8)),

                    // Cowboy Name & Subtitle (or Mysterious Identity if Locked)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: compact ? 4 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: WesternCartoonTheme.parchmentCream.withValues(
                          alpha: 0.93,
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
                            unlocked ? hero.name : 'VAQUERO MISTERIOSO',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: WesternCartoonTheme.inkBlack,
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 14.5 : 17,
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
                              fontSize: compact ? 10.5 : 11.5,
                            ),
                          ),
                          if (!compact) ...<Widget>[
                            const SizedBox(height: 3),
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
                                fontSize: 11,
                                height: 1.18,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 5 : 7),

                    // Starting Weapon Box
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
                                color: unlocked
                                    ? WesternCartoonTheme.sheriffGold
                                    : rarityAccent,
                                width: 1.6,
                              ),
                            ),
                            child: unlocked
                                ? WesternAssetImage(assetPath: weaponIcon)
                                : ColorFiltered(
                                    colorFilter: const ColorFilter.mode(
                                      Color(0xFF1A0F0A),
                                      BlendMode.srcATop,
                                    ),
                                    child: WesternAssetImage(
                                      assetPath: weaponIcon,
                                    ),
                                  ),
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
                                  unlocked ? weaponName : 'Arma Secreta (???)',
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
                                  unlocked
                                      ? 'PASIVA: ${hero.passive.name}'
                                      : 'PASIVA: ???',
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
                            unlocked
                                ? hero.passive.description
                                : 'Reclútalo en la Tragaperras para desvelar su habilidad pasiva.',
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
                          value: unlocked ? '${hero.stats.maxHp.round()}' : '?',
                        ),
                        _HeroStatChip(
                          label: 'VEL',
                          value: unlocked
                              ? '${hero.stats.moveSpeed.round()}'
                              : '?',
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
                    SizedBox(height: compact ? 6 : 10),

                    // Poster Action Button (Zero direct gold unlock!)
                    if (!unlocked)
                      WesternPlankButton(
                        label: 'IR A TRAGAPERRAS',
                        icon: Icons.casino_rounded,
                        fillColor: WesternCartoonTheme.evolvedViolet,
                        width: double.infinity,
                        compact: true,
                        onPressed: widget.game.openSlotMachine,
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
                      WesternPlankButton(
                        label: 'ELEGIR',
                        icon: Icons.check_circle_outline_rounded,
                        fillColor: WesternCartoonTheme.saloonWoodMid,
                        width: double.infinity,
                        compact: true,
                        onPressed: () => meta.selectCharacter(hero.id),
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
