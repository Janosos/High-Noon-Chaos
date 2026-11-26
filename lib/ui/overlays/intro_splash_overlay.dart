import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../game/high_noon_game.dart';
import '../theme/western_cartoon_theme.dart';

/// Opening Western Cartoon Intro Splash screen presenting:
/// - Official Saloon Sign Logo (`HIGH NOON CHAOS`)
/// - Creator & Developer presentation card (`JANOSOS` + pixel-art portrait
///   `assets/images/ui/creator_janosos.png`)
/// - Auto-advance fuse bar (`3.5s`) + instant skip via tap or keyboard.
class IntroSplashOverlay extends StatefulWidget {
  const IntroSplashOverlay({
    required this.game,
    this.autoAdvanceDuration = const Duration(milliseconds: 3500),
    super.key,
  });

  final HighNoonGame game;
  final Duration autoAdvanceDuration;

  @override
  State<IntroSplashOverlay> createState() => _IntroSplashOverlayState();
}

class _IntroSplashOverlayState extends State<IntroSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final FocusNode _focusNode = FocusNode();
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    widget.game.pauseEngine();
    _controller = AnimationController(
      vsync: this,
      duration: widget.autoAdvanceDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _advanceToMainMenu();
        }
      });
    unawaited(_controller.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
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
        _advanceToMainMenu();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _advanceToMainMenu,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isShort = constraints.maxHeight < 480;
            final isNarrow = constraints.maxWidth < 480;
            final compact = isShort || isNarrow;

            final logoWidth = min(
              constraints.maxWidth * 0.76,
              isShort ? 260.0 : (isNarrow ? 300.0 : 410.0),
            );
            final avatarSize = isShort ? 72.0 : (isNarrow ? 94.0 : 118.0);
            final cardMaxWidth = min(constraints.maxWidth - 28.0, 540.0);

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // 1. Desert backdrop + dark dramatic saloon vignette
                const Positioned.fill(
                  child: WesternAssetImage(
                    assetPath: AssetPaths.menuDesertBg,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.0, -0.08),
                        radius: 1.05,
                        colors: <Color>[
                          const Color(0xCC3B1E0D),
                          WesternCartoonTheme.inkBlack.withValues(alpha: 0.92),
                        ],
                      ),
                    ),
                  ),
                ),

                // 2. Animated presentation content
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 14 : 24,
                        vertical: compact ? 8 : 18,
                      ),
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final t = _controller.value;
                          final entrance = Curves.easeOutBack.transform(
                            (t / 0.28).clamp(0.0, 1.0),
                          );
                          final fade = Curves.easeOut.transform(
                            (t / 0.20).clamp(0.0, 1.0),
                          );

                          return Opacity(
                            opacity: fade.clamp(0.0, 1.0),
                            child: Transform.scale(
                              scale: 0.90 + 0.10 * entrance,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: cardMaxWidth,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    // Official Saloon Logo Sign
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
                                    SizedBox(height: compact ? 8 : 14),

                                    // Creator & Developer Wanted/Sheriff Plaque
                                    Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: compact ? 14 : 22,
                                        vertical: compact ? 10 : 18,
                                      ),
                                      decoration:
                                          WesternCartoonTheme.saloonPanelDecoration(
                                            borderRadius: 20,
                                          ),
                                      child: isShort
                                          ? _buildHorizontalCreatorCard(
                                              avatarSize: avatarSize,
                                            )
                                          : _buildVerticalCreatorCard(
                                              avatarSize: avatarSize,
                                              compact: compact,
                                            ),
                                    ),
                                    SizedBox(height: compact ? 8 : 14),

                                    // Golden Fuse Progress Bar + Skip Prompt
                                    _buildFuseProgressBar(
                                      progress: t,
                                      compact: compact,
                                    ),
                                    SizedBox(height: compact ? 6 : 10),
                                    Text(
                                      'TOCA O PULSA CUALQUIER TECLA PARA ENTRAR AL SALOON',
                                      textAlign: TextAlign.center,
                                      style:
                                          WesternCartoonTheme.outlinedLabelStyle(
                                            fontSize: compact ? 10.5 : 12.5,
                                            color: WesternCartoonTheme
                                                .parchmentCream,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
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
  }

  Widget _buildVerticalCreatorCard({
    required double avatarSize,
    required bool compact,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _buildRolePill(compact: compact),
        SizedBox(height: compact ? 8 : 12),
        _buildCreatorAvatarBadge(size: avatarSize),
        SizedBox(height: compact ? 8 : 12),
        Text(
          'JANOSOS',
          textAlign: TextAlign.center,
          style: WesternCartoonTheme.outlinedDisplayStyle(
            fontSize: compact ? 24 : 32,
            color: WesternCartoonTheme.sheriffGold,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'BULLET HEAVEN DEL VIEJO OESTE • FLUTTER & FLAME',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: WesternCartoonTheme.parchmentAged,
            fontWeight: FontWeight.w800,
            fontSize: compact ? 10.5 : 12,
            letterSpacing: 0.7,
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontalCreatorCard({required double avatarSize}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        _buildCreatorAvatarBadge(size: avatarSize),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _buildRolePill(compact: true),
              const SizedBox(height: 6),
              Text(
                'JANOSOS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WesternCartoonTheme.outlinedDisplayStyle(
                  fontSize: 22,
                  color: WesternCartoonTheme.sheriffGold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'BULLET HEAVEN DEL VIEJO OESTE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: WesternCartoonTheme.parchmentAged,
                  fontWeight: FontWeight.w800,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRolePill({required bool compact}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.banditCrimson,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.2),
        boxShadow: WesternCartoonTheme.compactCartoonShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.stars_rounded,
            size: compact ? 13 : 16,
            color: WesternCartoonTheme.sheriffGold,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              'CREADOR Y DESARROLLADOR',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WesternCartoonTheme.outlinedLabelStyle(
                fontSize: compact ? 10 : 12,
                color: WesternCartoonTheme.parchmentCream,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreatorAvatarBadge({required double size}) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            WesternCartoonTheme.sheriffGold,
            WesternCartoonTheme.sunsetOrange,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 3.4),
        boxShadow: WesternCartoonTheme.hardCartoonShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: ColoredBox(
          color: const Color(0xFF1D3566),
          child: Image.asset(
            AssetPaths.flutterPath(AssetPaths.creatorAvatar),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.none,
          ),
        ),
      ),
    );
  }

  Widget _buildFuseProgressBar({
    required double progress,
    required bool compact,
  }) {
    return Container(
      height: compact ? 12 : 15,
      width: double.infinity,
      padding: const EdgeInsets.all(2.2),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.4),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: progress.clamp(0.03, 1.0),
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
}
