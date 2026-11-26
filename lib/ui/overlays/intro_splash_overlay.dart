import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../game/high_noon_game.dart';
import '../theme/western_cartoon_theme.dart';

/// Unified Intro & Asset Loading Screen (`IntroSplashOverlay`):
/// - Visually matches `web/index.html` `#saloon-loader` so Web startup has zero
///   jarring screen switches.
/// - Preloads Flame gameplay sprites/catalogs (`game.bootLoadingProgress`) AND
///   pre-caches UI & character portraits into Flutter's `imageCache` before
///   automatically opening `MainMenu`.
/// - Displays a compact, subtle Creator & Developer card (`Janosos`) at the
///   bottom of the screen.
class IntroSplashOverlay extends StatefulWidget {
  const IntroSplashOverlay({
    required this.game,
    this.minDisplayDuration = const Duration(milliseconds: 1600),
    super.key,
  });

  final HighNoonGame game;
  final Duration minDisplayDuration;

  @override
  State<IntroSplashOverlay> createState() => _IntroSplashOverlayState();
}

class _IntroSplashOverlayState extends State<IntroSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _minTimerController;
  final FocusNode _focusNode = FocusNode();

  double _uiPrecacheProgress = 0.0;
  String _uiStageLabel = 'Cargando interfaz y retratos...';
  bool _uiPrecacheDone = false;
  bool _completed = false;

  bool get _isTestBinding => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  bool get _isEngineReady =>
      widget.game.isBootReady.value || widget.game.desertMap.isMounted;

  double get _combinedProgress {
    const startFloor = kIsWeb ? 0.18 : 0.05;
    final engineProg = _isEngineReady
        ? 1.0
        : widget.game.bootLoadingProgress.value.clamp(0.0, 1.0);
    final raw =
        startFloor +
        (1.0 - startFloor) * ((engineProg * 0.65) + (_uiPrecacheProgress * 0.35));
    final timerCap = startFloor + (_minTimerController.value * (1.0 - startFloor));
    return min(raw, timerCap).clamp(startFloor, 1.0);
  }

  @override
  void initState() {
    super.initState();
    widget.game.pauseEngine();

    _minTimerController = AnimationController(
      vsync: this,
      duration: widget.minDisplayDuration,
    )..addListener(_checkReadyToAdvance)
     ..addStatusListener((_) => _checkReadyToAdvance());

    widget.game.bootLoadingProgress.addListener(_onGameLoadTick);
    widget.game.isBootReady.addListener(_onGameLoadTick);

    unawaited(_minTimerController.forward());

    if (_isTestBinding) {
      _uiPrecacheProgress = 1.0;
      _uiPrecacheDone = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_precacheUiAndPortraitAssets());
        }
      });
    }
  }

  @override
  void dispose() {
    widget.game.bootLoadingProgress.removeListener(_onGameLoadTick);
    widget.game.isBootReady.removeListener(_onGameLoadTick);
    _minTimerController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onGameLoadTick() {
    if (!mounted) {
      return;
    }
    setState(() {});
    _checkReadyToAdvance();
  }

  Future<void> _precacheUiAndPortraitAssets() async {
    const uiAssetsToWarm = <String>[
      AssetPaths.menuDesertBg,
      AssetPaths.btnWoodPlank,
      AssetPaths.wantedPosterFrame,
      AssetPaths.pokerCardFrame,
      AssetPaths.pokerCardEvolved,
    ];
    const portraitsToWarm = <String>[
      AssetPaths.portraitArturoMorgan,
      AssetPaths.portraitComisarioLeno,
      AssetPaths.portraitTipoSinApodo,
      AssetPaths.portraitYangoDesencadenado,
      AssetPaths.portraitGringoCamaleon,
      AssetPaths.portraitMariachiSolitario,
      AssetPaths.portraitJineteCalavera,
    ];

    final total = uiAssetsToWarm.length + portraitsToWarm.length;
    var done = 0;

    for (final rel in uiAssetsToWarm) {
      if (!mounted) return;
      try {
        await precacheImage(AssetImage(AssetPaths.flutterPath(rel)), context);
      } catch (_) {}
      done += 1;
      if (mounted) {
        setState(() {
          _uiStageLabel = 'Cargando interfaz del Saloon...';
          _uiPrecacheProgress = done / total;
        });
      }
    }

    for (final rel in portraitsToWarm) {
      if (!mounted) return;
      try {
        await precacheImage(
          ResizeImage(
            AssetImage(AssetPaths.flutterPath(rel)),
            width: 512,
            height: 512,
          ),
          context,
        );
      } catch (_) {}
      done += 1;
      if (mounted) {
        setState(() {
          _uiStageLabel = 'Cargando retratos de vaqueros...';
          _uiPrecacheProgress = done / total;
        });
      }
    }

    if (!mounted) return;
    setState(() {
      _uiPrecacheProgress = 1.0;
      _uiPrecacheDone = true;
      _uiStageLabel = '¡Listo para el duelo!';
    });
    _checkReadyToAdvance();
  }

  void _checkReadyToAdvance() {
    if (_completed || !mounted) {
      return;
    }
    if (_isEngineReady &&
        _uiPrecacheDone &&
        _minTimerController.status == AnimationStatus.completed) {
      _advanceToMainMenu();
    }
  }

  void _handleUserSkipAttempt() {
    if (_isTestBinding || (_isEngineReady && _uiPrecacheDone)) {
      _advanceToMainMenu();
    }
  }

  void _advanceToMainMenu() {
    if (_completed || !mounted) {
      return;
    }
    _completed = true;
    widget.game.finishIntroSplash();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      final key = event.logicalKey;
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.space ||
          key == LogicalKeyboardKey.escape) {
        _handleUserSkipAttempt();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  String _resolveStatusText() {
    if (!_isEngineReady) {
      return widget.game.bootLoadingMessage.value.toUpperCase();
    }
    if (!_uiPrecacheDone) {
      return _uiStageLabel.toUpperCase();
    }
    return '¡PREPARADO PARA EL DUELO!';
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleUserSkipAttempt,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isShort = constraints.maxHeight < 460;
            final isNarrow = constraints.maxWidth < 460;
            final compact = isShort || isNarrow;

            final logoWidth = min(
              constraints.maxWidth * 0.76,
              isShort ? 250.0 : 390.0,
            );
            final barWidth = min(constraints.maxWidth * 0.76, 320.0);

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // Seamless dark saloon radial backdrop matching web/index.html
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.0, -0.16),
                        radius: 1.0,
                        colors: <Color>[
                          Color(0xFF3B1E0D),
                          Color(0xFF140B06),
                        ],
                      ),
                    ),
                  ),
                ),

                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: isShort ? 10 : 22,
                    ),
                    child: AnimatedBuilder(
                      animation: _minTimerController,
                      builder: (context, _) {
                        final progress = _combinedProgress;
                        final pct = (progress * 100).round().clamp(1, 100);

                        return Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            SizedBox(height: isShort ? 4 : 16),

                            // Centerpiece: Saloon Logo + Real Asset Loading Bar
                            Flexible(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Semantics(
                                    label: 'HIGH NOON CHAOS',
                                    child: SizedBox(
                                      width: logoWidth,
                                      child: const WesternAssetImage(
                                        assetPath:
                                            AssetPaths.logoHighNoonChaos,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: isShort ? 12 : 22),
                                  SizedBox(
                                    width: barWidth,
                                    child: _buildLoadingBar(
                                      progress: progress,
                                      compact: compact,
                                    ),
                                  ),
                                  SizedBox(height: isShort ? 6 : 10),
                                  Text(
                                    '${_resolveStatusText()}  •  $pct%',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: WesternCartoonTheme.parchmentAged,
                                      fontWeight: FontWeight.w800,
                                      fontSize: compact ? 10.5 : 12,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Subtle, compact Creator & Developer signature card
                            _buildSubtleCreatorCard(compact: isShort),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoadingBar({required double progress, required bool compact}) {
    return Container(
      height: compact ? 12 : 14,
      width: double.infinity,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xFF2C160B),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF140B06), width: 2.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0xFF140B06), offset: Offset(0, 3)),
        ],
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: progress.clamp(0.04, 1.0),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[
                  WesternCartoonTheme.sunsetOrange,
                  WesternCartoonTheme.sheriffGold,
                ],
              ),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubtleCreatorCard({required bool compact}) {
    final avatarDim = compact ? 28.0 : 32.0;

    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? 7 : 8,
        compact ? 5 : 6,
        compact ? 11 : 13,
        compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xC2180D08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: WesternCartoonTheme.sheriffGold.withValues(alpha: 0.34),
          width: 1.4,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0xD90E0704), offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: avatarDim,
            height: avatarDim,
            decoration: BoxDecoration(
              color: const Color(0xFF1D3566),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: WesternCartoonTheme.sheriffGold,
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5.5),
              child: Image.asset(
                AssetPaths.flutterPath(AssetPaths.creatorAvatar),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.none,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'CREADOR Y DESARROLLADOR',
                style: TextStyle(
                  color: const Color(0xFFCBB082),
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 8.5 : 9.5,
                  letterSpacing: 0.6,
                  height: 1.15,
                ),
              ),
              Text(
                'Janosos',
                style: TextStyle(
                  color: WesternCartoonTheme.sheriffGold,
                  fontWeight: FontWeight.w800,
                  fontSize: compact ? 12 : 13,
                  letterSpacing: 0.4,
                  height: 1.18,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
