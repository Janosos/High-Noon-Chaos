import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/character_model.dart';
import '../../models/meta_progression.dart';
import '../../models/saloon_slot_machine_service.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';

/// Vintage Wild West Saloon Casino Slot Machine overlay (`HighNoonOverlays.slotMachine`).
///
/// Features:
/// - Animated marquee light bezel (`idle` chase, `spinning` pulse, dramatic
///   `epic`/`legendary` spotlight anticipation, and rarity-colored win flash).
/// - Interactive mechanical side lever (`slot_lever_ball.png`) supporting both
///   vertical drag (`>= 0.42` pull threshold + spring-back) and `'¡JALAR PALANCA!'`
///   button tap (`3 Fichas` free spin or `150 Oro`).
/// - 3 sequential reels (`slot_reels_sheet.png`, `320x64` = 5 symbols of `64x64`)
///   locking at `~650ms`, `~1150ms`, and `~1650ms` (`~2350ms` on Epic/Legendary),
///   plus instant `'SALTAR ANIMACIÓN'` fast-forward.
/// - 3D perspective card flip + zoom reveal modal using rarity Wanted frames
///   (`wanted_frame_common/rare/epic/legendary.png`), particle burst, new unlock
///   equip actions, and duplicate conversion breakdown.
class SlotMachineOverlay extends StatefulWidget {
  const SlotMachineOverlay({required this.game, super.key});

  final HighNoonGame game;

  /// Canonical primary accent color for each [CharacterRarity].
  static Color rarityColor(CharacterRarity rarity) {
    switch (rarity) {
      case CharacterRarity.common:
        return const Color(0xFFF5C469);
      case CharacterRarity.rare:
        return const Color(0xFF29B6F6);
      case CharacterRarity.epic:
        return const Color(0xFFD500F9);
      case CharacterRarity.legendary:
        return const Color(0xFFFFD54F);
    }
  }

  /// Dark badge background pairing cleanly with [rarityColor].
  static Color rarityBadgeBackground(CharacterRarity rarity) {
    switch (rarity) {
      case CharacterRarity.common:
        return const Color(0xFF5D3A1A);
      case CharacterRarity.rare:
        return const Color(0xFF0B3D6E);
      case CharacterRarity.epic:
        return const Color(0xFF4A0E6E);
      case CharacterRarity.legendary:
        return const Color(0xFF8C3B00);
    }
  }

  @override
  State<SlotMachineOverlay> createState() => _SlotMachineOverlayState();
}

class _SlotMachineOverlayState extends State<SlotMachineOverlay>
    with TickerProviderStateMixin {
  static const double _leverTriggerThreshold = 0.42;
  static const double _reel0LockMs = 650.0;
  static const double _reel1LockMs = 1150.0;
  static const double _reel2NormalLockMs = 1650.0;
  static const double _reel2DramaticLockMs = 2350.0;
  static const double _closingFeedbackDurationMs = 400.0;

  late final AnimationController _marqueeController;
  late final AnimationController _spinController;
  late final AnimationController _leverSpringController;
  late final AnimationController _revealController;
  late final Listenable _combinedStateListenable;
  late final List<_BurstParticleSeed> _burstSeeds;

  double _leverPullProgress = 0.0;
  double _springStartProgress = 0.0;
  bool _isDraggingLever = false;
  bool _startingSpinAsync = false;
  int _selectedBatchCount = 1;
  double _activeSpinTotalMs = _reel2NormalLockMs + _closingFeedbackDurationMs;

  SaloonSlotMachineService get _service => widget.game.slotMachineService;
  MetaProgression get _meta => widget.game.metaProgression;

  @override
  void initState() {
    super.initState();
    _ensureFullCatalogLoaded();

    final rng = Random(1899);
    _burstSeeds = List<_BurstParticleSeed>.generate(24, (index) {
      return _BurstParticleSeed(
        angle: (index / 24.0) * pi * 2 + (rng.nextDouble() - 0.5) * 0.22,
        distanceFactor: 0.58 + rng.nextDouble() * 0.52,
        size: 5.0 + rng.nextDouble() * 7.5,
        spinSpeed: (rng.nextBool() ? 1.0 : -1.0) * (1.5 + rng.nextDouble() * 3),
        isStar: index.isEven,
      );
    });

    _marqueeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2050),
    )
      ..addListener(_handleSpinTimelineTick)
      ..addStatusListener(_handleSpinTimelineStatus);

    _leverSpringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..addListener(() {
      final curved = Curves.easeOutBack.transform(
        _leverSpringController.value.clamp(0.0, 1.0),
      );
      setState(() {
        _leverPullProgress = (_springStartProgress * (1.0 - curved)).clamp(
          0.0,
          1.0,
        );
      });
    });

    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 640),
    );

    _combinedStateListenable = Listenable.merge(<Listenable>[
      _meta,
      _service,
      _spinController,
      _revealController,
    ]);
    _service.addListener(_handleExternalServiceStateChange);

    // Sync animation controllers if entering overlay mid-state.
    if (_service.state == SlotSpinState.revealingCard) {
      _revealController.value = 1.0;
    } else if (_service.state == SlotSpinState.spinning ||
        _service.state == SlotSpinState.stoppingReels) {
      _beginSpinAnimationForOutcome(_service.lastOutcome);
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
    _service.removeListener(_handleExternalServiceStateChange);
    _marqueeController.dispose();
    _spinController.dispose();
    _leverSpringController.dispose();
    _revealController.dispose();
    super.dispose();
  }

  void _handleExternalServiceStateChange() {
    if (!mounted) {
      return;
    }
    final state = _service.state;
    if (state == SlotSpinState.spinning && !_spinController.isAnimating) {
      _beginSpinAnimationForOutcome(_service.lastOutcome);
    } else if (state == SlotSpinState.revealingCard) {
      if (_spinController.isAnimating) {
        _spinController.stop();
      }
      if (!_revealController.isAnimating && _revealController.value == 0.0) {
        _revealController.forward(from: 0.0);
      }
    } else if (state == SlotSpinState.idle) {
      if (_spinController.isAnimating) {
        _spinController.stop();
      }
      _spinController.reset();
      _revealController.reset();
    }
  }

  void _beginSpinAnimationForOutcome(SlotSpinOutcome? outcome) {
    final dramatic = outcome?.hasDramaticAnticipation ?? false;
    final reel2Lock = dramatic ? _reel2DramaticLockMs : _reel2NormalLockMs;
    _activeSpinTotalMs = reel2Lock + _closingFeedbackDurationMs;
    _spinController.duration = Duration(
      milliseconds: _activeSpinTotalMs.round(),
    );
    _revealController.reset();
    _spinController.forward(from: 0.0);
  }

  void _handleSpinTimelineTick() {
    final state = _service.state;
    if (state != SlotSpinState.spinning &&
        state != SlotSpinState.stoppingReels) {
      return;
    }

    final elapsedMs = _spinController.value * _activeSpinTotalMs;
    final dramatic = _service.lastOutcome?.hasDramaticAnticipation ?? false;
    final reel2Lock = dramatic ? _reel2DramaticLockMs : _reel2NormalLockMs;

    if (elapsedMs >= 240.0 && _service.state == SlotSpinState.spinning) {
      _service.beginStoppingReels();
    }
    if (elapsedMs >= _reel0LockMs && _service.stoppedReelCount < 1) {
      _service.markReelStopped(0);
    }
    if (elapsedMs >= _reel1LockMs && _service.stoppedReelCount < 2) {
      _service.markReelStopped(1);
    }
    if (elapsedMs >= reel2Lock && _service.stoppedReelCount < 3) {
      _service.markReelStopped(2);
    }
  }

  void _handleSpinTimelineStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    if (_service.state == SlotSpinState.spinning) {
      _service.beginStoppingReels();
    }
    if (_service.state == SlotSpinState.stoppingReels) {
      _service.markReelStopped(0);
      _service.markReelStopped(1);
      _service.markReelStopped(2);
      _service.revealOutcomeCard();
      _revealController.forward(from: 0.0);
    }
  }

  void _animateLeverSpringBack() {
    _springStartProgress = _leverPullProgress;
    if (_springStartProgress <= 0.001) {
      setState(() => _leverPullProgress = 0.0);
      return;
    }
    _leverSpringController.forward(from: 0.0);
  }

  Future<void> _triggerSpin({
    bool animateQuickLeverPull = false,
    int? overrideBatchCount,
  }) async {
    if (_startingSpinAsync) {
      return;
    }
    if (_service.state != SlotSpinState.idle &&
        _service.state != SlotSpinState.pullingLever) {
      return;
    }
    final batchCount = overrideBatchCount ?? _selectedBatchCount;
    if (!_meta.canAffordSlotSpins(batchCount)) {
      _service.cancelLeverPull();
      return;
    }

    _startingSpinAsync = true;
    try {
      if (animateQuickLeverPull) {
        _service.beginLeverPull(spinCount: batchCount);
        setState(() => _leverPullProgress = 0.86);
        _animateLeverSpringBack();
      }
      final outcome = await _service.startMultiSpin(
        widget.game.characterCatalog,
        spinCount: batchCount,
      );
      if (!mounted || outcome == null) {
        return;
      }
      if (!_spinController.isAnimating) {
        _beginSpinAnimationForOutcome(outcome);
      }
    } finally {
      _startingSpinAsync = false;
    }
  }

  void _skipSpinAnimation() {
    if (_service.state != SlotSpinState.spinning &&
        _service.state != SlotSpinState.stoppingReels) {
      return;
    }
    _spinController.stop();
    if (_service.state == SlotSpinState.spinning) {
      _service.beginStoppingReels();
    }
    _service.markReelStopped(0);
    _service.markReelStopped(1);
    _service.markReelStopped(2);
    _service.revealOutcomeCard();
    _revealController.forward(from: 0.0);
  }

  void _onLeverVerticalDragStart(DragStartDetails details) {
    if (_service.isBusy || !_meta.canAffordSlotSpins(_selectedBatchCount)) {
      return;
    }
    _leverSpringController.stop();
    final started = _service.beginLeverPull(spinCount: _selectedBatchCount);
    if (started) {
      setState(() {
        _isDraggingLever = true;
      });
    }
  }

  void _onLeverVerticalDragUpdate(
    DragUpdateDetails details,
    double maxDragTravel,
  ) {
    if (!_isDraggingLever) {
      return;
    }
    final safeTravel = max(48.0, maxDragTravel);
    setState(() {
      _leverPullProgress = (_leverPullProgress + details.delta.dy / safeTravel)
          .clamp(0.0, 1.0);
    });
  }

  void _onLeverVerticalDragEnd([DragEndDetails? _]) {
    if (!_isDraggingLever) {
      return;
    }
    _isDraggingLever = false;
    final pulledEnough = _leverPullProgress >= _leverTriggerThreshold;
    _animateLeverSpringBack();
    if (pulledEnough && _meta.canAffordSlotSpins(_selectedBatchCount)) {
      _triggerSpin(overrideBatchCount: _selectedBatchCount);
    } else {
      _service.cancelLeverPull();
    }
  }

  (String name, String iconAsset) _resolveWeaponDisplay(CharacterModel hero) {
    final fromCatalog = widget.game.weaponCatalog.weaponById(
      hero.startingWeaponId,
    );
    if (fromCatalog != null) {
      return (fromCatalog.name, fromCatalog.iconAsset);
    }
    final crossOffer = CantinaCrossWeaponOffer.byWeaponId(
      hero.startingWeaponId,
    );
    if (crossOffer != null) {
      return (crossOffer.weaponName, crossOffer.iconAsset);
    }
    return (
      hero.startingWeaponId.replaceAll('_', ' '),
      AssetPaths.weaponOrPassiveIcon(hero.startingWeaponId),
    );
  }

  Offset _computeCabinetShakeOffset() {
    if (_service.state != SlotSpinState.stoppingReels) {
      return Offset.zero;
    }
    final outcome = _service.lastOutcome;
    if (outcome == null) {
      return Offset.zero;
    }
    final dramatic = outcome.hasDramaticAnticipation;
    final reel2Lock = dramatic ? _reel2DramaticLockMs : _reel2NormalLockMs;
    final elapsedMs = _spinController.value * _activeSpinTotalMs;
    if (elapsedMs < reel2Lock) {
      // Subtle vibration during dramatic anticipation right before Reel 2 locks.
      if (dramatic && elapsedMs > _reel1LockMs) {
        final antiT = ((elapsedMs - _reel1LockMs) / (reel2Lock - _reel1LockMs))
            .clamp(0.0, 1.0);
        final tremor = antiT * 2.2;
        return Offset(sin(antiT * 58.0) * tremor, 0);
      }
      return Offset.zero;
    }
    final t = ((elapsedMs - reel2Lock) / _closingFeedbackDurationMs).clamp(
      0.0,
      1.0,
    );
    final amp = (1.0 - t) * (dramatic ? 8.0 : 4.8);
    return Offset(sin(t * 42.0) * amp, cos(t * 32.0) * amp * 0.45);
  }

  double _computeClosingGlowOpacity() {
    final state = _service.state;
    if (state == SlotSpinState.revealingCard) {
      return 0.45;
    }
    if (state != SlotSpinState.stoppingReels) {
      return 0.0;
    }
    final dramatic = _service.lastOutcome?.hasDramaticAnticipation ?? false;
    final reel2Lock = dramatic ? _reel2DramaticLockMs : _reel2NormalLockMs;
    final elapsedMs = _spinController.value * _activeSpinTotalMs;
    if (elapsedMs < reel2Lock) {
      return 0.0;
    }
    final t = ((elapsedMs - reel2Lock) / _closingFeedbackDurationMs).clamp(
      0.0,
      1.0,
    );
    return sin(t * pi) * (dramatic ? 0.68 : 0.48);
  }

  bool _isInDramaticAnticipationWindow() {
    if (_service.state != SlotSpinState.stoppingReels) {
      return false;
    }
    final outcome = _service.lastOutcome;
    if (outcome == null || !outcome.hasDramaticAnticipation) {
      return false;
    }
    final elapsedMs = _spinController.value * _activeSpinTotalMs;
    return elapsedMs >= _reel1LockMs && elapsedMs < _reel2DramaticLockMs;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _combinedStateListenable,
      builder: (context, _) {
        final roster = widget.game.characterCatalog.all;
        final outcome = _service.lastOutcome;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape = constraints.maxWidth > constraints.maxHeight;
            final isTablet = constraints.biggest.shortestSide >= 600;
            final isWide =
                constraints.maxWidth >= 820 ||
                (isLandscape && constraints.maxWidth >= 580);
            final isShort = constraints.maxHeight < 520;
            final compact = isShort || constraints.maxWidth < 460;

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
                          WesternCartoonTheme.inkBlack.withValues(alpha: 0.86),
                          WesternCartoonTheme.saloonWoodDark.withValues(
                            alpha: 0.92,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Main Slot Machine Stage
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : (isTablet ? 24 : 20),
                      vertical: compact ? 5 : (isTablet ? 14 : 12),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isTablet ? 1100 : 1040,
                        ),
                        child: Column(
                          children: <Widget>[
                            _buildTopHeader(
                              compact: compact,
                              rosterCount: roster.length,
                            ),
                            SizedBox(height: compact ? 5 : 10),
                            Expanded(
                              child: Center(
                                child: SingleChildScrollView(
                                  child: isWide
                                      ? _buildWideStage(
                                          compact: compact,
                                          isShort: isShort,
                                          isTablet: isTablet,
                                          maxWidth: min(
                                            constraints.maxWidth - 20,
                                            isTablet ? 1100 : 1040,
                                          ),
                                          maxHeight: constraints.maxHeight,
                                        )
                                      : _buildPortraitStage(
                                          compact: compact,
                                          isTablet: isTablet,
                                          maxWidth: constraints.maxWidth - 20,
                                        ),
                                ),
                              ),
                            ),
                            SizedBox(height: compact ? 5 : 10),
                            _buildBottomNavigation(compact: compact),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // 3D Character Card Reveal Modal
                if (_service.state == SlotSpinState.revealingCard &&
                    outcome != null)
                  Positioned.fill(
                    child: _buildCharacterRevealModal(
                      outcome: outcome,
                      isWide: isWide,
                      isLandscape: isLandscape,
                      isShort: isShort,
                      compact: compact,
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
  }) {
    final unlockedCount = widget.game.characterCatalog.all
        .where((c) => _meta.isCharacterUnlocked(c.id))
        .length;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 6 : 10,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.casino_rounded,
                    color: WesternCartoonTheme.sheriffGold,
                    size: compact ? 20 : 26,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'TRAGAPERRAS DE LA CANTINA',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: compact ? 16.5 : 24,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  WesternGoldBadge(gold: _meta.totalGold, compact: compact),
                  WesternStatPill(
                    assetIcon: AssetPaths.iconCasinoToken,
                    value: '${_meta.casinoTokens} Fichas',
                    accentColor: _meta.canSpinWithTokens
                        ? WesternCartoonTheme.cactusGreen
                        : WesternCartoonTheme.sheriffGold,
                    compact: compact,
                  ),
                  WesternStatPill(
                    icon: Icons.groups_rounded,
                    value: '$unlockedCount/$rosterCount Vaqueros',
                    accentColor: WesternCartoonTheme.parchmentCream,
                    compact: compact,
                  ),
                  WesternStatPill(
                    icon: Icons.stars_rounded,
                    value:
                        'Legendario: ${_meta.spinsTowardLegendaryPity}/${MetaProgression.legendaryPityGuaranteeSpins}',
                    accentColor: WesternCartoonTheme.sheriffGold,
                    compact: compact,
                  ),
                ],
              ),
            ],
          ),
          if (!compact) ...<Widget>[
            const SizedBox(height: 6),
            _buildOddsStrip(compact: false),
          ],
        ],
      ),
    );
  }

  Widget _buildOddsStrip({required bool compact}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: WesternCartoonTheme.sheriffGold.withValues(alpha: 0.55),
          width: 1.5,
        ),
      ),
      child: Text(
        'Común 73% • Raro 21.5% • Épico 3.25% • Legendario 0.40% • Fichas (1/5/10/100) 1.85% • Legendario asegurado cada 100 tiradas',
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: WesternCartoonTheme.parchmentCream,
          fontWeight: FontWeight.w800,
          fontSize: compact ? 10.5 : 12,
          letterSpacing: 0.25,
        ),
      ),
    );
  }

  Widget _buildWideStage({
    required bool compact,
    required bool isShort,
    required bool isTablet,
    required double maxWidth,
    required double maxHeight,
  }) {
    final leverW = isShort ? 50.0 : (isTablet ? 72.0 : 66.0);
    final cabinetW = isShort
        ? min(258.0, (maxWidth * 0.46) - leverW).clamp(190.0, 268.0)
        : (isTablet ? 372.0 : 346.0);
    final cabinetH = isShort
        ? min(204.0, maxHeight * 0.56).clamp(168.0, 212.0)
        : (isTablet ? 314.0 : 292.0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          flex: 6,
          child: Center(
            child: _buildMachineAndLeverAssembly(
              cabinetWidth: cabinetW,
              cabinetHeight: cabinetH,
              leverWidth: leverW,
              compact: compact,
            ),
          ),
        ),
        SizedBox(width: isShort ? 12 : 18),
        Expanded(
          flex: 5,
          child: _buildSpinControlPanel(
            compact: compact,
            showInlineOdds: compact,
          ),
        ),
      ],
    );
  }

  Widget _buildPortraitStage({
    required bool compact,
    required bool isTablet,
    required double maxWidth,
  }) {
    final leverW = compact ? 50.0 : (isTablet ? 68.0 : 62.0);
    final maxCap = isTablet ? 370.0 : 320.0;
    final cabinetW = (maxWidth - leverW - 14).clamp(192.0, maxCap);
    final cabinetH = (cabinetW * 0.84).clamp(178.0, isTablet ? 312.0 : 275.0);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isTablet ? 560 : 460),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (compact) ...<Widget>[
            _buildOddsStrip(compact: true),
            const SizedBox(height: 8),
          ],
          _buildMachineAndLeverAssembly(
            cabinetWidth: cabinetW,
            cabinetHeight: cabinetH,
            leverWidth: leverW,
            compact: compact,
          ),
          SizedBox(height: isTablet ? 14 : 10),
          _buildSpinControlPanel(compact: compact, showInlineOdds: false),
        ],
      ),
    );
  }

  Widget _buildMachineAndLeverAssembly({
    required double cabinetWidth,
    required double cabinetHeight,
    required double leverWidth,
    required bool compact,
  }) {
    final shake = _computeCabinetShakeOffset();
    final closingGlowAlpha = _computeClosingGlowOpacity();
    final outcomeRarity = _service.lastOutcome?.rarity ?? CharacterRarity.common;
    final glowColor = SlotMachineOverlay.rarityColor(outcomeRarity);
    final dramaticAnticipation = _isInDramaticAnticipationWindow();

    return Transform.translate(
      offset: shake,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          // Vintage Slot Machine Cabinet + Marquee Bezel + 3 Reels
          SizedBox(
            width: cabinetWidth,
            height: cabinetHeight,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                // Base Saloon Wood & Brass Cabinet Housing
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Color(0xFF8D4E25),
                          WesternCartoonTheme.saloonWoodDark,
                          Color(0xFF2D1609),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: WesternCartoonTheme.inkBlack,
                        width: 4.0,
                      ),
                      boxShadow: WesternCartoonTheme.hardCartoonShadow,
                    ),
                  ),
                ),

                // Cabinet Artwork (`slot_machine_cabinet.png`)
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: const WesternAssetImage(
                        assetPath: AssetPaths.slotMachineCabinet,
                        fit: BoxFit.fill,
                        fallbackIcon: Icons.casino_rounded,
                      ),
                    ),
                  ),
                ),

                // Central 3-Reel Window
                Positioned(
                  left: cabinetWidth * 0.10,
                  right: cabinetWidth * 0.10,
                  top: cabinetHeight * 0.27,
                  height: cabinetHeight * 0.44,
                  child: _buildThreeReelsWindow(
                    windowWidth: cabinetWidth * 0.80,
                    windowHeight: cabinetHeight * 0.44,
                    dramaticAnticipation: dramaticAnticipation,
                    compact: compact,
                  ),
                ),

                // Bottom Payline Status Strip on Cabinet
                Positioned(
                  bottom: compact ? 12 : 16,
                  left: cabinetWidth * 0.13,
                  right: cabinetWidth * 0.13,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: compact ? 3 : 5,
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
                    child: Text(
                      _statusBannerLabel(),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.parchmentCream,
                        fontWeight: FontWeight.w900,
                        fontSize: compact ? 10 : 11.5,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),

                // Translucent Rarity Radial Glow Flash on Closing Feedback
                if (closingGlowAlpha > 0.01)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: RadialGradient(
                            colors: <Color>[
                              glowColor.withValues(alpha: closingGlowAlpha),
                              glowColor.withValues(
                                alpha: closingGlowAlpha * 0.35,
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Animated Glowing Marquee Bulbs Bezel
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _marqueeController,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _MarqueeBulbsPainter(
                            phase: _marqueeController.value,
                            spinState: _service.state,
                            dramaticAnticipation: dramaticAnticipation,
                            winRarityColor: glowColor,
                            allReelsLocked: _service.stoppedReelCount >= 3,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Interactive Mechanical Side Lever (`slot_lever_ball.png`)
          _buildMechanicalLever(
            width: leverWidth,
            height: cabinetHeight * 0.84,
            compact: compact,
          ),
        ],
      ),
    );
  }

  String _statusBannerLabel() {
    switch (_service.state) {
      case SlotSpinState.idle:
        return _meta.canSpinWithTokens
            ? 'JALA LA PALANCA • ${_meta.casinoTokens} FICHAS'
            : 'CONSIGUE FICHAS EN DUELOS';
      case SlotSpinState.pullingLever:
        return _leverPullProgress >= _leverTriggerThreshold
            ? '¡SUELTA PARA GIRAR!'
            : 'BAJA MÁS LA PALANCA...';
      case SlotSpinState.spinning:
        return 'GIRANDO TAMBORES...';
      case SlotSpinState.stoppingReels:
        if (_service.stoppedReelCount >= 3) {
          final r = _service.lastOutcome?.rarity ?? CharacterRarity.common;
          return '¡PREMIO ${r.displayLabel}!';
        }
        return 'FRENANDO (${_service.stoppedReelCount}/3)...';
      case SlotSpinState.revealingCard:
        return '¡RECOMPENSA OBTENIDA!';
    }
  }

  Widget _buildThreeReelsWindow({
    required double windowWidth,
    required double windowHeight,
    required bool dramaticAnticipation,
    required bool compact,
  }) {
    final outcome = _service.lastOutcome;
    final elapsedMs = _spinController.value * _activeSpinTotalMs;
    final dramatic = outcome?.hasDramaticAnticipation ?? false;
    final lockTimes = <double>[
      _reel0LockMs,
      _reel1LockMs,
      dramatic ? _reel2DramaticLockMs : _reel2NormalLockMs,
    ];

    return Container(
      padding: EdgeInsets.all(compact ? 5 : 7),
      decoration: BoxDecoration(
        color: const Color(0xFF1A0F09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: WesternCartoonTheme.sheriffGold,
          width: 3.0,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: WesternCartoonTheme.inkBlack,
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Row(
            children: <Widget>[
              for (var i = 0; i < 3; i++) ...<Widget>[
                if (i > 0) SizedBox(width: compact ? 5 : 7),
                Expanded(
                  child: _buildSingleReelColumn(
                    reelIndex: i,
                    lockTimeMs: lockTimes[i],
                    elapsedMs: elapsedMs,
                    targetSymbol: outcome != null
                        ? outcome.reelSymbols[i]
                        : SlotReelSymbol.values[i % SlotReelSymbol.values.length],
                    isSpotlighted: i == 2 && dramaticAnticipation,
                    outcomeRarity: outcome?.rarity ?? CharacterRarity.common,
                  ),
                ),
              ],
            ],
          ),
          // Center Payline Indicator Bar
          IgnorePointer(
            child: Container(
              height: 2.5,
              width: double.infinity,
              color: WesternCartoonTheme.banditCrimson.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleReelColumn({
    required int reelIndex,
    required double lockTimeMs,
    required double elapsedMs,
    required SlotReelSymbol targetSymbol,
    required bool isSpotlighted,
    required CharacterRarity outcomeRarity,
  }) {
    final spinState = _service.state;
    final isSpinPhase =
        spinState == SlotSpinState.spinning ||
        spinState == SlotSpinState.stoppingReels;
    final isLocked = !isSpinPhase ||
        _service.stoppedReelCount > reelIndex ||
        elapsedMs >= lockTimeMs;

    double cyclePosition = targetSymbol.cellIndex.toDouble();
    double speedBlur = 0.0;
    double bounceDy = 0.0;

    if (isSpinPhase && !isLocked) {
      final remainingMs = (lockTimeMs - elapsedMs).clamp(0.0, lockTimeMs);
      final decelWindow = reelIndex == 2 && isSpotlighted ? 950.0 : 340.0;
      if (remainingMs < decelWindow) {
        final u = (remainingMs / decelWindow).clamp(0.0, 1.0);
        cyclePosition = targetSymbol.cellIndex + (u * u * 6.0);
        speedBlur = (u * 0.85).clamp(0.12, 0.85);
      } else {
        final rate = 0.022 + reelIndex * 0.003;
        cyclePosition = elapsedMs * rate + reelIndex * 1.7;
        speedBlur = 1.0;
      }
    } else if (isSpinPhase && isLocked) {
      final sinceLock = (elapsedMs - lockTimeMs).clamp(0.0, 220.0) / 220.0;
      bounceDy = sin(sinceLock * pi * 2.0) * (1.0 - sinceLock) * 6.0;
    }

    final borderColor = isSpotlighted
        ? SlotMachineOverlay.rarityColor(outcomeRarity)
        : (isLocked && isSpinPhase)
        ? WesternCartoonTheme.sheriffGold
        : WesternCartoonTheme.inkBlack;

    return AnimatedBuilder(
      animation: _marqueeController,
      builder: (context, _) {
        final pulse = 0.5 + 0.5 * sin(_marqueeController.value * pi * 6);
        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                Color(0xFFD7BC8A),
                WesternCartoonTheme.parchmentCream,
                Color(0xFFD7BC8A),
              ],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
              width: isSpotlighted ? 2.8 : 2.2,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LayoutBuilder(
              builder: (context, box) {
                final symbolSide = min(box.maxWidth, box.maxHeight) * 0.78;
                final baseIdx =
                    cyclePosition.floor() % AssetPaths.slotReelSymbolCount;
                final frac = cyclePosition - cyclePosition.floorToDouble();
                final prevIdx =
                    (baseIdx - 1 + AssetPaths.slotReelSymbolCount) %
                    AssetPaths.slotReelSymbolCount;
                final nextIdx =
                    (baseIdx + 1) % AssetPaths.slotReelSymbolCount;
                final pitch = max(symbolSide * 0.95, box.maxHeight * 0.72);

                return Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    // Pulsing Epic/Legendary Spotlight during dramatic anticipation
                    if (isSpotlighted)
                      Positioned.fill(
                        child: ColoredBox(
                          color: SlotMachineOverlay.rarityColor(
                            outcomeRarity,
                          ).withValues(alpha: 0.18 + pulse * 0.24),
                        ),
                      ),

                    // Scrolling 3-symbol vertical strip
                    Transform.translate(
                      offset: Offset(0, frac * pitch + bounceDy),
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          if (!isLocked)
                            Transform.translate(
                              offset: Offset(0, -pitch),
                              child: _SlotReelSymbolSprite(
                                symbol: SlotReelSymbol.values[prevIdx],
                                size: symbolSide,
                              ),
                            ),
                          _SlotReelSymbolSprite(
                            symbol: isLocked
                                ? targetSymbol
                                : SlotReelSymbol.values[baseIdx],
                            size: symbolSide,
                          ),
                          if (!isLocked)
                            Transform.translate(
                              offset: Offset(0, pitch),
                              child: _SlotReelSymbolSprite(
                                symbol: SlotReelSymbol.values[nextIdx],
                                size: symbolSide,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // High-speed vertical motion-blur streaks
                    if (speedBlur > 0.05)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _ReelMotionBlurPainter(
                              intensity: speedBlur,
                              phase: cyclePosition,
                            ),
                          ),
                        ),
                      ),

                    // Cylindrical top/bottom drum shading
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                WesternCartoonTheme.inkBlack.withValues(
                                  alpha: 0.34,
                                ),
                                Colors.transparent,
                                Colors.transparent,
                                WesternCartoonTheme.inkBlack.withValues(
                                  alpha: 0.34,
                                ),
                              ],
                              stops: const <double>[0.0, 0.22, 0.78, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildMechanicalLever({
    required double width,
    required double height,
    required bool compact,
  }) {
    final canPull =
        !_service.isBusy && _meta.canAffordSlotSpins(_selectedBatchCount);
    final ballSize = compact ? 38.0 : 48.0;
    final topRestY = 8.0;
    final bottomMaxY = max(topRestY + 36.0, height - ballSize - 10.0);
    final currentKnobTop =
        topRestY + (bottomMaxY - topRestY) * _leverPullProgress;

    return Semantics(
      label: 'Palanca de la Tragaperras',
      button: true,
      child: MouseRegion(
        cursor: canPull ? SystemMouseCursors.grab : SystemMouseCursors.basic,
        child: GestureDetector(
          key: const Key('slot_machine_lever'),
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: _onLeverVerticalDragStart,
          onVerticalDragUpdate: (details) =>
              _onLeverVerticalDragUpdate(details, bottomMaxY - topRestY),
          onVerticalDragEnd: _onLeverVerticalDragEnd,
          onVerticalDragCancel: _onLeverVerticalDragEnd,
          onTap: canPull ? () => _triggerSpin(animateQuickLeverPull: true) : null,
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                // Mechanical Shaft & Side Pivot Mount
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MechanicalLeverShaftPainter(
                      knobCenter: Offset(
                        width * 0.54,
                        currentKnobTop + ballSize * 0.5,
                      ),
                      pullProgress: _leverPullProgress,
                    ),
                  ),
                ),

                // Downward Pull Guide Arrow when Idle
                if (canPull && _leverPullProgress < 0.08)
                  Positioned(
                    bottom: 2,
                    left: 0,
                    right: 0,
                    child: Icon(
                      Icons.keyboard_double_arrow_down_rounded,
                      size: compact ? 18 : 22,
                      color: WesternCartoonTheme.sheriffGold,
                    ),
                  ),

                // Draggable Lever Knob (`slot_lever_ball.png`)
                Positioned(
                  top: currentKnobTop,
                  left: (width - ballSize) * 0.54,
                  width: ballSize,
                  height: ballSize,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: WesternCartoonTheme.banditCrimson,
                      border: Border.all(
                        color: WesternCartoonTheme.inkBlack,
                        width: 2.6,
                      ),
                      boxShadow: WesternCartoonTheme.compactCartoonShadow,
                    ),
                    child: ClipOval(
                      child: const WesternAssetImage(
                        assetPath: AssetPaths.slotLeverBall,
                        fit: BoxFit.cover,
                        fallbackIcon: Icons.sports_baseball_rounded,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpinControlPanel({
    required bool compact,
    required bool showInlineOdds,
  }) {
    final isSpinningOrBraking =
        _service.state == SlotSpinState.spinning ||
        _service.state == SlotSpinState.stoppingReels;
    final canTrigger =
        !_service.isBusy && _meta.canAffordSlotSpins(_selectedBatchCount);
    final requiredTokens =
        _selectedBatchCount * MetaProgression.slotSpinTokenCost;

    final poolTotal = widget.game.characterCatalog.slotMachinePool.length;
    final unlockedFromPool = widget.game.characterCatalog.slotMachinePool
        .where((c) => _meta.isCharacterUnlocked(c.id))
        .length;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 10 : 16),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.auto_awesome_rounded,
                color: WesternCartoonTheme.sunsetOrange,
                size: 20,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'RULETA DE VAQUEROS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WesternCartoonTheme.inkBlack,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 15 : 18,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.saloonWoodDark,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$unlockedFromPool/$poolTotal en Saloon',
                  style: const TextStyle(
                    color: WesternCartoonTheme.sheriffGold,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 4 : 7),
          Text(
            'Elige 1, 5, 10 o 100 Fichas (faltan ${_meta.spinsUntilGuaranteedLegendary} tiradas para Legendario asegurado). '
            '¡Puedes ganar premios de 1, 5, 10 o 100 Fichas!',
            maxLines: compact ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WesternCartoonTheme.saloonWoodDark,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 11 : 12.5,
              height: 1.18,
            ),
          ),
          if (showInlineOdds) ...<Widget>[
            const SizedBox(height: 5),
            _buildOddsStrip(compact: true),
          ],
          SizedBox(height: compact ? 6 : 10),

          // Multi-Spin Batch Selector (x1, x5, x10, x100)
          _buildBatchSpinSelector(compact: compact),
          SizedBox(height: compact ? 7 : 10),

          // Primary Spin Button (`¡JALAR PALANCA!`) — Exclusively powered by Fichas
          WesternPlankButton(
            label: _selectedBatchCount == 1
                ? '¡JALAR PALANCA!'
                : '¡TIRAR x$_selectedBatchCount!',
            icon: Icons.casino_rounded,
            trailing: _buildTokenCostBadge(
              tokenCost: requiredTokens,
              affordable: canTrigger,
              compact: compact,
            ),
            fillColor: canTrigger
                ? WesternCartoonTheme.evolvedViolet
                : WesternCartoonTheme.saloonWoodDark,
            width: double.infinity,
            compact: compact,
            onPressed: canTrigger
                ? () => _triggerSpin(
                    animateQuickLeverPull: true,
                    overrideBatchCount: _selectedBatchCount,
                  )
                : null,
          ),

          // Fast-forward skip button while reels are spinning/braking
          if (isSpinningOrBraking) ...<Widget>[
            SizedBox(height: compact ? 6 : 8),
            WesternPlankButton(
              label: 'SALTAR ANIMACIÓN',
              icon: Icons.fast_forward_rounded,
              fillColor: WesternCartoonTheme.saloonWoodMid,
              width: double.infinity,
              compact: true,
              onPressed: _skipSpinAnimation,
            ),
          ] else if (!canTrigger) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Necesitas $requiredTokens ${requiredTokens == 1 ? "Ficha" : "Fichas"} '
              '(tienes ${_meta.casinoTokens}). ¡Gana Fichas ilimitadas en duelos!',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: WesternCartoonTheme.banditCrimson,
                fontWeight: FontWeight.w800,
                fontSize: compact ? 10.5 : 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBatchSpinSelector({required bool compact}) {
    return Row(
      children: <Widget>[
        for (
          var i = 0;
          i < SaloonSlotMachineService.supportedBatchCounts.length;
          i++
        ) ...<Widget>[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _buildSingleBatchChip(
              count: SaloonSlotMachineService.supportedBatchCounts[i],
              compact: compact,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSingleBatchChip({required int count, required bool compact}) {
    final selected = _selectedBatchCount == count;
    final affordable = _meta.canAffordSlotSpins(count);

    return GestureDetector(
      key: Key('slot_batch_$count'),
      onTap: _service.isBusy
          ? null
          : () {
              WesternAudioService.instance.playButtonTap();
              setState(() => _selectedBatchCount = count);
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        padding: EdgeInsets.symmetric(vertical: compact ? 5 : 7),
        decoration: BoxDecoration(
          color: selected
              ? WesternCartoonTheme.sheriffGold
              : (affordable
                    ? WesternCartoonTheme.saloonWoodDark
                    : WesternCartoonTheme.saloonWoodDark.withValues(
                        alpha: 0.52,
                      )),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? WesternCartoonTheme.inkBlack
                : (affordable
                      ? WesternCartoonTheme.sheriffGold.withValues(alpha: 0.65)
                      : WesternCartoonTheme.inkBlack.withValues(alpha: 0.5)),
            width: selected ? 2.4 : 1.7,
          ),
        ),
        child: Text(
          'x$count',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected
                ? WesternCartoonTheme.inkBlack
                : (affordable
                      ? WesternCartoonTheme.parchmentCream
                      : WesternCartoonTheme.parchmentAged.withValues(
                          alpha: 0.65,
                        )),
            fontWeight: FontWeight.w900,
            fontSize: compact ? 12 : 13.5,
          ),
        ),
      ),
    );
  }

  Widget _buildTokenCostBadge({
    required int tokenCost,
    required bool affordable,
    required bool compact,
  }) {
    final label = tokenCost == 1 ? '1 Ficha' : '$tokenCost Fichas';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: affordable
              ? WesternCartoonTheme.cactusGreen
              : WesternCartoonTheme.sheriffGold,
          width: 1.6,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const WesternAssetImage(
            assetPath: AssetPaths.iconCasinoToken,
            width: 15,
            height: 15,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: WesternCartoonTheme.outlinedLabelStyle(
              fontSize: compact ? 11 : 12,
              color: WesternCartoonTheme.sheriffGold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation({required bool compact}) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 6,
      children: <Widget>[
        WesternPlankButton(
          label: 'VOLVER AL SALOON',
          icon: Icons.arrow_back_rounded,
          fillColor: WesternCartoonTheme.saloonWoodDark,
          compact: compact,
          onPressed: _service.isBusy ? null : widget.game.showMainMenu,
        ),
        WesternPlankButton(
          label: 'VER VAQUEROS',
          icon: Icons.badge_rounded,
          fillColor: WesternCartoonTheme.saloonWoodMid,
          compact: compact,
          onPressed: _service.isBusy ? null : widget.game.openCharacterSelect,
        ),
        WesternPlankButton(
          label: 'IR A CANTINA',
          icon: Icons.local_bar_rounded,
          fillColor: WesternCartoonTheme.saloonWoodLight,
          compact: compact,
          onPressed: _service.isBusy ? null : widget.game.openCantina,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 3D Character Card Reveal Modal (`SlotSpinState.revealingCard`)
  // ---------------------------------------------------------------------------

  Widget _buildCharacterRevealModal({
    required SlotSpinOutcome outcome,
    required bool isWide,
    required bool isLandscape,
    required bool isShort,
    required bool compact,
  }) {
    final hero = outcome.character;
    final rarity = outcome.rarity;
    final rarityAccent = SlotMachineOverlay.rarityColor(rarity);
    final rarityBg = SlotMachineOverlay.rarityBadgeBackground(rarity);
    final (weaponName, weaponIcon) = _resolveWeaponDisplay(hero);

    final rawT = _revealController.value.clamp(0.0, 1.0);
    final scaleT = Curves.easeOutBack.transform(rawT);
    final flipT = Curves.easeOutCubic.transform(rawT);
    final angleY = (1.0 - flipT) * (pi * 0.46);
    final cardScale = (0.56 + 0.44 * scaleT).clamp(0.4, 1.15);

    final useHorizontalCard = (isWide || isLandscape) && isShort;

    return ColoredBox(
      color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.88),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // Pulsing Rarity Aura + Cartoon Star/Spark Particle Burst
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _marqueeController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _RevealBurstAndAuraPainter(
                      revealProgress: rawT,
                      ambientPhase: _marqueeController.value,
                      rarityColor: rarityAccent,
                      seeds: _burstSeeds,
                    ),
                  );
                },
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 12 : 24,
                  vertical: compact ? 8 : 16,
                ),
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0014)
                    ..rotateY(angleY)
                    ..scaleByDouble(cardScale, cardScale, 1.0, 1.0),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: useHorizontalCard ? 690 : 420,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: rarityAccent, width: 3.6),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: rarityAccent.withValues(alpha: 0.45),
                            blurRadius: 22,
                            spreadRadius: 2,
                          ),
                          ...WesternCartoonTheme.hardCartoonShadow,
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(17),
                        child: Stack(
                          children: <Widget>[
                            // Warm Parchment Backing
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration:
                                    WesternCartoonTheme.wantedPosterDecoration(
                                      borderRadius: 0,
                                    ),
                              ),
                            ),

                            // Rarity Wanted Poster Frame Artwork
                            Positioned.fill(
                              child: WesternAssetImage(
                                assetPath: rarity.wantedFrameAsset,
                                fit: BoxFit.fill,
                                fallbackIcon: Icons.military_tech_rounded,
                              ),
                            ),

                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                compact ? 14 : 20,
                                compact ? 14 : 22,
                                compact ? 14 : 20,
                                compact ? 12 : 18,
                              ),
                              child: useHorizontalCard
                                  ? _buildHorizontalRevealContent(
                                      outcome: outcome,
                                      hero: hero,
                                      rarity: rarity,
                                      rarityAccent: rarityAccent,
                                      rarityBg: rarityBg,
                                      weaponName: weaponName,
                                      weaponIcon: weaponIcon,
                                    )
                                  : _buildVerticalRevealContent(
                                      outcome: outcome,
                                      hero: hero,
                                      rarity: rarity,
                                      rarityAccent: rarityAccent,
                                      rarityBg: rarityBg,
                                      weaponName: weaponName,
                                      weaponIcon: weaponIcon,
                                      compact: compact,
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalRevealContent({
    required SlotSpinOutcome outcome,
    required CharacterModel hero,
    required CharacterRarity rarity,
    required Color rarityAccent,
    required Color rarityBg,
    required String weaponName,
    required String weaponIcon,
    required bool compact,
  }) {
    final portraitDim = compact ? 112.0 : 148.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildRevealRarityAndUnlockBanner(
          outcome: outcome,
          rarity: rarity,
          rarityAccent: rarityAccent,
          rarityBg: rarityBg,
          compact: compact,
        ),
        SizedBox(height: compact ? 8 : 10),
        Center(
          child: _buildRevealPortraitBox(
            outcome: outcome,
            hero: hero,
            rarityAccent: rarityAccent,
            dimension: portraitDim,
          ),
        ),
        SizedBox(height: compact ? 8 : 10),
        _buildRevealHeroNameBanner(
          outcome: outcome,
          hero: hero,
          compact: compact,
        ),
        if (!outcome.isTokenPrize) ...<Widget>[
          SizedBox(height: compact ? 6 : 8),
          _buildRevealWeaponAndPassiveBox(
            hero: hero,
            weaponName: weaponName,
            weaponIcon: weaponIcon,
            compact: compact,
          ),
        ],
        if (outcome.isMultiSpin && outcome.batchSummary != null) ...<Widget>[
          SizedBox(height: compact ? 6 : 8),
          _buildMultiSpinSummaryBox(
            summary: outcome.batchSummary!,
            compact: compact,
          ),
        ] else if (outcome.isDuplicate &&
            outcome.duplicateReward != null) ...<Widget>[
          SizedBox(height: compact ? 6 : 8),
          _buildDuplicateConversionBox(
            dup: outcome.duplicateReward!,
            compact: compact,
          ),
        ],
        SizedBox(height: compact ? 10 : 12),
        _buildRevealActionButtons(outcome: outcome, compact: compact),
      ],
    );
  }

  Widget _buildHorizontalRevealContent({
    required SlotSpinOutcome outcome,
    required CharacterModel hero,
    required CharacterRarity rarity,
    required Color rarityAccent,
    required Color rarityBg,
    required String weaponName,
    required String weaponIcon,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _buildRevealRarityAndUnlockBanner(
          outcome: outcome,
          rarity: rarity,
          rarityAccent: rarityAccent,
          rarityBg: rarityBg,
          compact: true,
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            _buildRevealPortraitBox(
              outcome: outcome,
              hero: hero,
              rarityAccent: rarityAccent,
              dimension: 112,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildRevealHeroNameBanner(
                    outcome: outcome,
                    hero: hero,
                    compact: true,
                  ),
                  if (!outcome.isTokenPrize) ...<Widget>[
                    const SizedBox(height: 5),
                    _buildRevealWeaponAndPassiveBox(
                      hero: hero,
                      weaponName: weaponName,
                      weaponIcon: weaponIcon,
                      compact: true,
                    ),
                  ],
                  if (outcome.isMultiSpin &&
                      outcome.batchSummary != null) ...<Widget>[
                    const SizedBox(height: 5),
                    _buildMultiSpinSummaryBox(
                      summary: outcome.batchSummary!,
                      compact: true,
                    ),
                  ] else if (outcome.isDuplicate &&
                      outcome.duplicateReward != null) ...<Widget>[
                    const SizedBox(height: 5),
                    _buildDuplicateConversionBox(
                      dup: outcome.duplicateReward!,
                      compact: true,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildRevealActionButtons(outcome: outcome, compact: true),
      ],
    );
  }

  Widget _buildRevealRarityAndUnlockBanner({
    required SlotSpinOutcome outcome,
    required CharacterRarity rarity,
    required Color rarityAccent,
    required Color rarityBg,
    required bool compact,
  }) {
    final multi = outcome.batchSummary;
    final String statusText;
    if (multi != null && multi.isMultiSpin) {
      statusText = '¡TIRADA x${multi.spinCount} COMPLETADA!';
    } else if (outcome.isTokenPrize) {
      statusText = '¡PREMIO DE +${outcome.tokenPrizeAwarded} FICHAS!';
    } else if (outcome.wasGuaranteedLegendaryPity) {
      statusText = '¡LEGENDARIO ASEGURADO (100)!';
    } else {
      statusText = outcome.isNewUnlock
          ? '¡NUEVO VAQUERO DESBLOQUEADO!'
          : 'DUPLICADO CONVERTIDO';
    }

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 5,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: rarityBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: rarityAccent, width: 2.2),
          ),
          child: Text(
            rarity.displayLabel,
            style: WesternCartoonTheme.outlinedLabelStyle(
              fontSize: compact ? 11.5 : 13,
              color: rarityAccent,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: outcome.isNewUnlock
                ? WesternCartoonTheme.cactusGreen
                : WesternCartoonTheme.evolvedViolet,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
          ),
          child: Text(
            statusText,
            style: WesternCartoonTheme.outlinedLabelStyle(
              fontSize: compact ? 11 : 12,
              color: WesternCartoonTheme.parchmentCream,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRevealPortraitBox({
    required SlotSpinOutcome outcome,
    required CharacterModel hero,
    required Color rarityAccent,
    required double dimension,
  }) {
    return Container(
      width: dimension,
      height: dimension,
      decoration: BoxDecoration(
        color: WesternCartoonTheme.desertSandLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: rarityAccent, width: 3.2),
        boxShadow: WesternCartoonTheme.compactCartoonShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: WesternAssetImage(
          assetPath: outcome.isTokenPrize
              ? AssetPaths.iconCasinoToken
              : hero.portraitAsset,
          fit: outcome.isTokenPrize ? BoxFit.contain : BoxFit.cover,
          fallbackIcon: Icons.person_rounded,
        ),
      ),
    );
  }

  Widget _buildRevealHeroNameBanner({
    required SlotSpinOutcome outcome,
    required CharacterModel hero,
    required bool compact,
  }) {
    final displayTitle = outcome.isTokenPrize
        ? '+${outcome.tokenPrizeAwarded} ${outcome.tokenPrizeAwarded == 1 ? "FICHA" : "FICHAS"}'
        : hero.name;
    final subTitle = outcome.isTokenPrize
        ? 'Añadidas directamente a tu saldo de Fichas'
        : hero.title;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            displayTitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WesternCartoonTheme.outlinedDisplayStyle(
              fontSize: compact ? 17 : 21,
              color: WesternCartoonTheme.sheriffGold,
            ),
          ),
          if (subTitle.isNotEmpty)
            Text(
              subTitle,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: WesternCartoonTheme.parchmentAged,
                fontWeight: FontWeight.w800,
                fontSize: compact ? 11 : 12.5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRevealWeaponAndPassiveBox({
    required CharacterModel hero,
    required String weaponName,
    required String weaponIcon,
    required bool compact,
  }) {
    return Container(
      padding: EdgeInsets.all(compact ? 7 : 10),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.parchmentCream.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: compact ? 28 : 34,
                height: compact ? 28 : 34,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.saloonWoodDark,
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
                        color: WesternCartoonTheme.saloonWoodMid,
                        fontWeight: FontWeight.w900,
                        fontSize: 9.5,
                        letterSpacing: 0.4,
                      ),
                    ),
                    Text(
                      weaponName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.inkBlack,
                        fontWeight: FontWeight.w900,
                        fontSize: compact ? 12 : 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'PASIVA: ${hero.passive.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WesternCartoonTheme.inkBlack,
              fontWeight: FontWeight.w900,
              fontSize: compact ? 11 : 12,
            ),
          ),
          Text(
            hero.passive.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WesternCartoonTheme.saloonWoodDark,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 10.5 : 11.5,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiSpinSummaryBox({
    required SlotBatchSpinSummary summary,
    required bool compact,
  }) {
    final newHeroes = summary.newlyUnlockedCharacters;
    return Container(
      padding: EdgeInsets.all(compact ? 7 : 10),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: WesternCartoonTheme.sheriffGold,
          width: 2.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: <Widget>[
              Text(
                'Nuevos Vaqueros: +${newHeroes.length}',
                style: TextStyle(
                  color: WesternCartoonTheme.cactusGreen,
                  fontWeight: FontWeight.w900,
                  fontSize: compact ? 11.5 : 12.5,
                ),
              ),
              Text(
                'Repetidos (${summary.duplicateCount}): +${summary.totalDuplicateGold} Oro',
                style: TextStyle(
                  color: WesternCartoonTheme.sheriffGold,
                  fontWeight: FontWeight.w900,
                  fontSize: compact ? 11.5 : 12.5,
                ),
              ),
              if (summary.totalBonusTokensWon > 0)
                Text(
                  'Premios Fichas: +${summary.totalBonusTokensWon}',
                  style: TextStyle(
                    color: WesternCartoonTheme.parchmentCream,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 11.5 : 12.5,
                  ),
                ),
              if (summary.guaranteedLegendariesCount > 0)
                Text(
                  'Legendario Asegurado x${summary.guaranteedLegendariesCount}',
                  style: TextStyle(
                    color: WesternCartoonTheme.sunsetOrange,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 11.5 : 12.5,
                  ),
                ),
            ],
          ),
          if (newHeroes.length > 1) ...<Widget>[
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final h in newHeroes)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: WesternCartoonTheme.saloonWoodMid,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: SlotMachineOverlay.rarityColor(h.rarity),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: WesternAssetImage(
                                  assetPath: h.portraitAsset,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              h.name,
                              style: const TextStyle(
                                color: WesternCartoonTheme.parchmentCream,
                                fontWeight: FontWeight.w800,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDuplicateConversionBox({
    required DuplicateSlotReward dup,
    required bool compact,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: WesternCartoonTheme.sheriffGold,
          width: 2.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const WesternAssetImage(
                assetPath: AssetPaths.iconGoldCoin,
                width: 18,
                height: 18,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '+${dup.goldAwarded} Oro de Compensación',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WesternCartoonTheme.outlinedLabelStyle(
                    fontSize: compact ? 12 : 13.5,
                    color: WesternCartoonTheme.sheriffGold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Personaje repetido • Compensación en Oro',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WesternCartoonTheme.parchmentAged,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 10.5 : 11.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevealActionButtons({
    required SlotSpinOutcome outcome,
    required bool compact,
  }) {
    final hero = outcome.character;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: <Widget>[
        WesternPlankButton(
          label: 'EQUIPAR Y JUGAR',
          icon: Icons.play_arrow_rounded,
          fillColor: WesternCartoonTheme.cactusGreen,
          compact: true,
          onPressed: () async {
            await _meta.selectCharacter(hero.id);
            _service.dismissRevealAndReset();
            widget.game.startRun(characterId: hero.id);
          },
        ),
        WesternPlankButton(
          label: 'EQUIPAR',
          icon: Icons.check_circle_outline_rounded,
          fillColor: WesternCartoonTheme.saloonWoodMid,
          compact: true,
          onPressed: () async {
            await _meta.selectCharacter(hero.id);
            _service.dismissRevealAndReset();
          },
        ),
        WesternPlankButton(
          label: outcome.isNewUnlock ? 'SEGUIR GIRANDO' : 'CONTINUAR',
          icon: Icons.casino_rounded,
          fillColor: WesternCartoonTheme.sunsetOrange,
          compact: true,
          onPressed: _service.dismissRevealAndReset,
        ),
      ],
    );
  }
}

/// Slices a single `64x64` symbol cell (`0..4`) from `slot_reels_sheet.png`
/// (`320x64`), with a distinct cel-shaded vector fallback per [SlotReelSymbol].
class _SlotReelSymbolSprite extends StatelessWidget {
  const _SlotReelSymbolSprite({required this.symbol, required this.size});

  final SlotReelSymbol symbol;
  final double size;

  IconData _fallbackIcon() {
    switch (symbol) {
      case SlotReelSymbol.sheriffStar:
        return Icons.star_rounded;
      case SlotReelSymbol.horseshoe:
        return Icons.shield_moon_rounded;
      case SlotReelSymbol.cowboyHat:
        return Icons.workspace_premium_rounded;
      case SlotReelSymbol.skull:
        return Icons.whatshot_rounded;
      case SlotReelSymbol.diamond:
        return Icons.diamond_rounded;
    }
  }

  Color _fallbackColor() {
    switch (symbol) {
      case SlotReelSymbol.sheriffStar:
        return WesternCartoonTheme.sheriffGold;
      case SlotReelSymbol.horseshoe:
        return const Color(0xFF29B6F6);
      case SlotReelSymbol.cowboyHat:
        return WesternCartoonTheme.saloonWoodMid;
      case SlotReelSymbol.skull:
        return const Color(0xFFD500F9);
      case SlotReelSymbol.diamond:
        return const Color(0xFFFFAB00);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullStripWidth = size * AssetPaths.slotReelSymbolCount;
    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: <Widget>[
            Positioned(
              left: -symbol.cellIndex * size,
              top: 0,
              width: fullStripWidth,
              height: size,
              child: Image.asset(
                AssetPaths.flutterPath(AssetPaths.slotReelsSheet),
                width: fullStripWidth,
                height: size,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                errorBuilder: (context, _, _) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: symbol.cellIndex * size),
                      child: SizedBox(
                        width: size,
                        height: size,
                        child: Center(
                          child: Icon(
                            _fallbackIcon(),
                            size: size * 0.76,
                            color: _fallbackColor(),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Paints warm glowing marquee bulbs chasing around the slot cabinet bezel.
class _MarqueeBulbsPainter extends CustomPainter {
  const _MarqueeBulbsPainter({
    required this.phase,
    required this.spinState,
    required this.dramaticAnticipation,
    required this.winRarityColor,
    required this.allReelsLocked,
  });

  final double phase;
  final SlotSpinState spinState;
  final bool dramaticAnticipation;
  final Color winRarityColor;
  final bool allReelsLocked;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    const inset = 7.0;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      max(0.0, size.width - inset * 2),
      max(0.0, size.height - inset * 2),
    );
    if (rect.width <= 16 || rect.height <= 16) {
      return;
    }

    final points = <Offset>[];
    const topBottomCount = 7;
    const sideCount = 5;

    for (var i = 0; i < topBottomCount; i++) {
      final t = i / (topBottomCount - 1);
      points.add(Offset(rect.left + rect.width * t, rect.top));
    }
    for (var i = 1; i < sideCount - 1; i++) {
      final t = i / (sideCount - 1);
      points.add(Offset(rect.right, rect.top + rect.height * t));
    }
    for (var i = topBottomCount - 1; i >= 0; i--) {
      final t = i / (topBottomCount - 1);
      points.add(Offset(rect.left + rect.width * t, rect.bottom));
    }
    for (var i = sideCount - 2; i >= 1; i--) {
      final t = i / (sideCount - 1);
      points.add(Offset(rect.left, rect.top + rect.height * t));
    }

    final outlinePaint = Paint()
      ..color = WesternCartoonTheme.inkBlack
      ..style = PaintingStyle.fill;

    final total = points.length;
    for (var idx = 0; idx < total; idx++) {
      final pt = points[idx];
      double brightness;
      Color bulbColor = WesternCartoonTheme.sheriffGold;

      if (allReelsLocked &&
          (spinState == SlotSpinState.stoppingReels ||
              spinState == SlotSpinState.revealingCard)) {
        final flash = 0.5 + 0.5 * sin(phase * pi * 12 + (idx.isEven ? 0 : pi));
        brightness = 0.45 + 0.55 * flash;
        bulbColor = winRarityColor;
      } else if (dramaticAnticipation) {
        final chase = ((phase * 5.0 * total).floor() - idx) % 4 == 0;
        brightness = chase ? 1.0 : 0.25;
        bulbColor = winRarityColor;
      } else if (spinState == SlotSpinState.spinning ||
          spinState == SlotSpinState.stoppingReels) {
        final wave = 0.5 + 0.5 * sin(phase * pi * 8 + idx * 0.85);
        brightness = 0.35 + 0.65 * wave;
        bulbColor = idx.isEven
            ? WesternCartoonTheme.sheriffGold
            : WesternCartoonTheme.sunsetOrange;
      } else {
        final head = (phase * total);
        final dist = ((idx - head) % total + total) % total;
        brightness = dist < 3.0 ? (1.0 - dist / 3.2) : 0.22;
      }

      if (brightness > 0.45) {
        final haloPaint = Paint()
          ..color = bulbColor.withValues(alpha: brightness * 0.48);
        canvas.drawCircle(pt, 7.2, haloPaint);
      }
      canvas.drawCircle(pt, 4.4, outlinePaint);
      canvas.drawCircle(
        pt,
        3.1,
        Paint()
          ..color = Color.lerp(
                const Color(0xFF5A391E),
                bulbColor,
                brightness.clamp(0.0, 1.0),
              ) ??
              bulbColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MarqueeBulbsPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.spinState != spinState ||
      oldDelegate.dramaticAnticipation != dramaticAnticipation ||
      oldDelegate.allReelsLocked != allReelsLocked ||
      oldDelegate.winRarityColor != winRarityColor;
}

/// Paints vertical motion-blur streaks inside a fast-spinning slot reel.
class _ReelMotionBlurPainter extends CustomPainter {
  const _ReelMotionBlurPainter({required this.intensity, required this.phase});

  final double intensity;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || intensity <= 0.0) {
      return;
    }
    final streakPaint = Paint()
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 5; i++) {
      final x = size.width * (0.16 + i * 0.17);
      final shift = ((phase * 0.65 + i * 0.27) % 1.0);
      final top = -size.height * 0.2 + shift * size.height * 0.9;
      final len = size.height * (0.28 + (i % 2) * 0.14);
      streakPaint.color = (i.isEven
              ? Colors.white
              : WesternCartoonTheme.sheriffGold)
          .withValues(alpha: 0.28 * intensity);
      canvas.drawLine(Offset(x, top), Offset(x, top + len), streakPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ReelMotionBlurPainter oldDelegate) =>
      oldDelegate.intensity != intensity || oldDelegate.phase != phase;
}

/// Paints the brass side housing and pivoting steel lever arm connecting the
/// cabinet to the draggable `slot_lever_ball.png` knob.
class _MechanicalLeverShaftPainter extends CustomPainter {
  const _MechanicalLeverShaftPainter({
    required this.knobCenter,
    required this.pullProgress,
  });

  final Offset knobCenter;
  final double pullProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final mountRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, size.height * 0.44, 15, size.height * 0.24),
      topRight: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    canvas.drawRRect(
      mountRect,
      Paint()..color = WesternCartoonTheme.saloonWoodMid,
    );
    canvas.drawRRect(
      mountRect,
      Paint()
        ..color = WesternCartoonTheme.inkBlack
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );

    final pivot = Offset(10, size.height * 0.56);
    final elbow = Offset(
      size.width * 0.54,
      size.height * (0.54 + pullProgress * 0.08),
    );

    final armPath = Path()
      ..moveTo(pivot.dx, pivot.dy)
      ..quadraticBezierTo(elbow.dx, elbow.dy, knobCenter.dx, knobCenter.dy);

    canvas.drawPath(
      armPath,
      Paint()
        ..color = WesternCartoonTheme.inkBlack
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 11.0,
    );
    canvas.drawPath(
      armPath,
      Paint()
        ..color = const Color(0xFFD7CCC8)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5.5,
    );

    canvas.drawCircle(
      pivot,
      7.0,
      Paint()..color = WesternCartoonTheme.sheriffGold,
    );
    canvas.drawCircle(
      pivot,
      7.0,
      Paint()
        ..color = WesternCartoonTheme.inkBlack
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(covariant _MechanicalLeverShaftPainter oldDelegate) =>
      oldDelegate.knobCenter != knobCenter ||
      oldDelegate.pullProgress != pullProgress;
}

class _BurstParticleSeed {
  const _BurstParticleSeed({
    required this.angle,
    required this.distanceFactor,
    required this.size,
    required this.spinSpeed,
    required this.isStar,
  });

  final double angle;
  final double distanceFactor;
  final double size;
  final double spinSpeed;
  final bool isStar;
}

/// Paints the pulsing rarity aura + cartoon star/diamond burst behind the
/// revealed Wanted character card.
class _RevealBurstAndAuraPainter extends CustomPainter {
  const _RevealBurstAndAuraPainter({
    required this.revealProgress,
    required this.ambientPhase,
    required this.rarityColor,
    required this.seeds,
  });

  final double revealProgress;
  final double ambientPhase;
  final Color rarityColor;
  final List<_BurstParticleSeed> seeds;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final pulse = 0.5 + 0.5 * sin(ambientPhase * pi * 4);
    final auraRadius =
        size.shortestSide * (0.42 + pulse * 0.08) * revealProgress.clamp(0.2, 1.0);

    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          rarityColor.withValues(alpha: 0.42 + pulse * 0.14),
          rarityColor.withValues(alpha: 0.14),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: auraRadius));
    canvas.drawCircle(center, auraRadius, auraPaint);

    // Radiating light beams
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(ambientPhase * pi * 0.5);
    final rayPaint = Paint()
      ..color = rarityColor.withValues(alpha: 0.11 + pulse * 0.05)
      ..style = PaintingStyle.fill;
    for (var i = 0; i < 8; i++) {
      canvas.rotate(pi / 4);
      final rayPath = Path()
        ..moveTo(0, 0)
        ..lineTo(-22, -auraRadius * 1.15)
        ..lineTo(22, -auraRadius * 1.15)
        ..close();
      canvas.drawPath(rayPath, rayPaint);
    }
    canvas.restore();

    // Cartoon Burst Particles
    final maxReach = size.shortestSide * 0.54;
    final burstEase = Curves.easeOutCubic.transform(
      revealProgress.clamp(0.0, 1.0),
    );
    final outlinePaint = Paint()
      ..color = WesternCartoonTheme.inkBlack
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    for (final seed in seeds) {
      final dist =
          maxReach * seed.distanceFactor * (0.35 + 0.65 * burstEase) +
          sin(ambientPhase * pi * 2 + seed.angle) * 6.0;
      final pos = Offset(
        center.dx + cos(seed.angle) * dist,
        center.dy + sin(seed.angle) * dist,
      );
      final fillColor = seed.isStar
          ? rarityColor
          : WesternCartoonTheme.sheriffGold;

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(ambientPhase * pi * 2 * seed.spinSpeed);
      final r = seed.size;
      final shape = Path()
        ..moveTo(0, -r)
        ..lineTo(r * 0.42, -r * 0.42)
        ..lineTo(r, 0)
        ..lineTo(r * 0.42, r * 0.42)
        ..lineTo(0, r)
        ..lineTo(-r * 0.42, r * 0.42)
        ..lineTo(-r, 0)
        ..lineTo(-r * 0.42, -r * 0.42)
        ..close();
      canvas.drawPath(shape, Paint()..color = fillColor);
      canvas.drawPath(shape, outlinePaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _RevealBurstAndAuraPainter oldDelegate) =>
      oldDelegate.revealProgress != revealProgress ||
      oldDelegate.ambientPhase != ambientPhase ||
      oldDelegate.rarityColor != rarityColor;
}
