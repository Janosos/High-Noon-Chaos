import 'package:material_ui/material_ui.dart';

import '../../models/achievement_service.dart';
import '../theme/western_cartoon_theme.dart';

/// Subtle, non-intrusive real-time notification toast displayed at the top of
/// the screen whenever an achievement is unlocked during combat or in menus.
///
/// Driven purely by a single [AnimationController] (zero `Future.delayed`
/// timers) and wrapped in [IgnorePointer] so it never intercepts gameplay
/// joystick touches or UI taps.
class AchievementToastBanner extends StatefulWidget {
  const AchievementToastBanner({required this.service, super.key});

  final AchievementService service;

  @override
  State<AchievementToastBanner> createState() => _AchievementToastBannerState();
}

class _AchievementToastBannerState extends State<AchievementToastBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  AchievementDefinition? _displayed;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.service.dismissCurrentToast();
      }
    });

    widget.service.activeToast.addListener(_handleToastChanged);
    _handleToastChanged();
  }

  @override
  void didUpdateWidget(covariant AchievementToastBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      oldWidget.service.activeToast.removeListener(_handleToastChanged);
      widget.service.activeToast.addListener(_handleToastChanged);
      _handleToastChanged();
    }
  }

  @override
  void dispose() {
    widget.service.activeToast.removeListener(_handleToastChanged);
    _controller.dispose();
    super.dispose();
  }

  void _handleToastChanged() {
    final next = widget.service.activeToast.value;
    if (next == null) {
      if (mounted) {
        setState(() => _displayed = null);
      }
      _controller.stop();
      _controller.reset();
      return;
    }
    setState(() => _displayed = next);
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final item = _displayed;
    if (item == null) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 10, left: 12, right: 12),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final t = _controller.value;
                double slideT;
                double opacity;
                if (t < 0.12) {
                  final u = Curves.easeOutCubic.transform(t / 0.12);
                  slideT = -1.0 + u;
                  opacity = u;
                } else if (t > 0.86) {
                  final u = Curves.easeInCubic.transform((t - 0.86) / 0.14);
                  slideT = -u;
                  opacity = (1.0 - u).clamp(0.0, 1.0);
                } else {
                  slideT = 0.0;
                  opacity = 1.0;
                }

                return Opacity(
                  opacity: opacity,
                  child: Transform.translate(
                    offset: Offset(0, slideT * 42.0),
                    child: child,
                  ),
                );
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Container(
                  key: const Key('achievement_realtime_toast'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: WesternCartoonTheme.sheriffGold.withValues(
                        alpha: 0.85,
                      ),
                      width: 2.0,
                    ),
                    boxShadow: WesternCartoonTheme.compactCartoonShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 30,
                        height: 30,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: WesternCartoonTheme.saloonWoodMid,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: WesternCartoonTheme.sheriffGold,
                            width: 1.5,
                          ),
                        ),
                        child: WesternAssetImage(
                          assetPath: item.iconAsset,
                          fallbackIcon: Icons.emoji_events_rounded,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.emoji_events_rounded,
                                  size: 11,
                                  color: WesternCartoonTheme.sheriffGold,
                                ),
                                SizedBox(width: 3),
                                Text(
                                  'LOGRO DESBLOQUEADO',
                                  style: TextStyle(
                                    color: WesternCartoonTheme.sheriffGold,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 9.5,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: WesternCartoonTheme.parchmentCream,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                height: 1.15,
                              ),
                            ),
                          ],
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
    );
  }
}
