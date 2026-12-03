import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';

/// Warm cel-shaded Wild West Cartoon 2D color palette, thick ink borders,
/// typography, and reusable saloon plank & HUD widgets for High Noon Chaos.
abstract final class WesternCartoonTheme {
  // ---------------------------------------------------------------------------
  // Core Cel-Shading Palette
  // ---------------------------------------------------------------------------
  static const Color inkBlack = Color(0xFF1E120A);
  static const Color desertSandLight = Color(0xFFF6D58E);
  static const Color desertSandMid = Color(0xFFE5A952);
  static const Color sunsetOrange = Color(0xFFE86A28);
  static const Color saloonWoodDark = Color(0xFF4E2A14);
  static const Color saloonWoodMid = Color(0xFF7A4421);
  static const Color saloonWoodLight = Color(0xFFA96534);
  static const Color parchmentCream = Color(0xFFFFF3D6);
  static const Color parchmentAged = Color(0xFFEED39B);
  static const Color sheriffGold = Color(0xFFFFC933);
  static const Color banditCrimson = Color(0xFFD63826);
  static const Color cactusGreen = Color(0xFF3DA34D);
  static const Color evolvedViolet = Color(0xFF8C38E8);
  static const Color skyTurquoise = Color(0xFF39A9B8);

  /// Standard thick cartoon outline width.
  static const double outlineWidth = 3.5;

  /// Hard cel-shaded drop shadow without blur.
  static const List<BoxShadow> hardCartoonShadow = <BoxShadow>[
    BoxShadow(color: inkBlack, offset: Offset(0, 5), blurRadius: 0),
  ];

  /// Compact cel-shaded drop shadow for HUD pills and badges.
  static const List<BoxShadow> compactCartoonShadow = <BoxShadow>[
    BoxShadow(color: inkBlack, offset: Offset(0, 3), blurRadius: 0),
  ];

  static BoxDecoration woodPlankDecoration({
    Color fillColor = saloonWoodMid,
    double borderRadius = 14.0,
    Color borderColor = inkBlack,
    double borderWidth = outlineWidth,
    bool compactShadow = false,
  }) {
    return BoxDecoration(
      color: fillColor,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: compactShadow ? compactCartoonShadow : hardCartoonShadow,
    );
  }

  static BoxDecoration saloonPanelDecoration({
    Color fillColor = saloonWoodDark,
    double borderRadius = 18.0,
    Color borderColor = inkBlack,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Color.lerp(fillColor, saloonWoodLight, 0.22) ?? fillColor,
          fillColor,
        ],
      ),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: outlineWidth),
      boxShadow: hardCartoonShadow,
    );
  }

  static BoxDecoration wantedPosterDecoration({double borderRadius = 16.0}) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[parchmentCream, parchmentAged],
      ),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: inkBlack, width: outlineWidth),
      boxShadow: hardCartoonShadow,
    );
  }

  static BoxDecoration pokerCardDecoration({bool isEvolved = false}) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isEvolved
            ? const <Color>[Color(0xFFFFF0B8), Color(0xFFE0B4FF)]
            : const <Color>[parchmentCream, Color(0xFFF7E2B4)],
      ),
      borderRadius: BorderRadius.circular(18.0),
      border: Border.all(
        color: isEvolved ? evolvedViolet : inkBlack,
        width: isEvolved ? 4.5 : outlineWidth,
      ),
      boxShadow: hardCartoonShadow,
    );
  }

  static BoxDecoration slotBoxDecoration({
    bool isEvolved = false,
    bool isEmpty = false,
    double borderRadius = 9.0,
  }) {
    if (isEvolved) {
      return BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF5A1D9A), Color(0xFFB36B00)],
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: sheriffGold, width: 2.6),
        boxShadow: compactCartoonShadow,
      );
    }
    return BoxDecoration(
      color: isEmpty
          ? saloonWoodDark.withValues(alpha: 0.72)
          : saloonWoodMid.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: isEmpty ? inkBlack.withValues(alpha: 0.85) : inkBlack,
        width: 2.4,
      ),
      boxShadow: isEmpty ? const <BoxShadow>[] : compactCartoonShadow,
    );
  }

  static TextStyle outlinedDisplayStyle({
    double fontSize = 36.0,
    Color color = sheriffGold,
    FontWeight fontWeight = FontWeight.w900,
    double letterSpacing = 1.2,
    double? height,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color,
      height: height,
      shadows: const <Shadow>[
        Shadow(color: inkBlack, offset: Offset(-2, -2), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(2, -2), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(-2, 2), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(2, 3), blurRadius: 0),
      ],
    );
  }

  static TextStyle outlinedLabelStyle({
    double fontSize = 14.0,
    Color color = parchmentCream,
    FontWeight fontWeight = FontWeight.w800,
    double letterSpacing = 0.5,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color,
      shadows: const <Shadow>[
        Shadow(color: inkBlack, offset: Offset(-1.5, -1.5), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(1.5, -1.5), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(-1.5, 1.5), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(1.5, 2.0), blurRadius: 0),
      ],
    );
  }

  static ThemeData get themeData {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: sheriffGold,
      onPrimary: inkBlack,
      secondary: sunsetOrange,
      onSecondary: parchmentCream,
      error: banditCrimson,
      onError: parchmentCream,
      surface: saloonWoodDark,
      onSurface: parchmentCream,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: inkBlack,
      textTheme: TextTheme(
        displayLarge: outlinedDisplayStyle(fontSize: 48),
        displayMedium: outlinedDisplayStyle(fontSize: 36),
        headlineMedium: outlinedDisplayStyle(
          fontSize: 26,
          color: parchmentCream,
        ),
        titleLarge: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: parchmentCream,
        ),
        bodyLarge: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: parchmentCream,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: parchmentAged,
        ),
      ),
    );
  }
}

/// Safe wrapper around `Image.asset(AssetPaths.flutterPath(...))` with crisp
/// pixel/cartoon filtering and a vector fallback if an asset fails to decode.
class WesternAssetImage extends StatelessWidget {
  const WesternAssetImage({
    required this.assetPath,
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.color,
    this.colorBlendMode,
    this.fallbackIcon = Icons.star_rounded,
  });

  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Color? color;
  final BlendMode? colorBlendMode;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final isLargePortrait = assetPath.contains('portraits/');
    return Image.asset(
      AssetPaths.flutterPath(assetPath),
      width: width,
      height: height,
      cacheWidth: isLargePortrait ? 512 : null,
      cacheHeight: isLargePortrait ? 512 : null,
      fit: fit,
      color: color,
      colorBlendMode: colorBlendMode,
      filterQuality: FilterQuality.low,
      errorBuilder: (context, _, _) {
        return SizedBox(
          width: width,
          height: height,
          child: Center(
            child: Icon(
              fallbackIcon,
              size: (width ?? height ?? 24.0) * 0.65,
              color: WesternCartoonTheme.sheriffGold,
            ),
          ),
        );
      },
    );
  }
}

/// Reusable cel-shaded wooden saloon button backed by `btn_wood_plank.png`,
/// subtle hover/press bounce, optional icon, leading widget, and gold cost tag.
class WesternPlankButton extends StatefulWidget {
  const WesternPlankButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.leading,
    this.trailing,
    this.goldCost,
    this.fillColor = WesternCartoonTheme.saloonWoodMid,
    this.textColor = WesternCartoonTheme.parchmentCream,
    this.width,
    this.compact = false,
    this.fontSize,
    this.padding,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final int? goldCost;
  final Color fillColor;
  final Color textColor;
  final double? width;
  final bool compact;
  final double? fontSize;
  final EdgeInsetsGeometry? padding;

  @override
  State<WesternPlankButton> createState() => _WesternPlankButtonState();
}

class _WesternPlankButtonState extends State<WesternPlankButton> {
  bool _hovered = false;
  bool _pressed = false;

  Color? _plankTintColor(bool enabled) {
    if (!enabled) {
      return const Color(0xFF6E6259);
    }
    if (widget.fillColor == WesternCartoonTheme.saloonWoodMid) {
      return _hovered ? const Color(0xFFFFE7C2) : null;
    }
    return Color.lerp(widget.fillColor, Colors.white, _hovered ? 0.24 : 0.12);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final resolvedPadding =
        widget.padding ??
        EdgeInsets.symmetric(
          horizontal: widget.compact ? 12 : 20,
          vertical: widget.compact ? 8 : 12,
        );
    final resolvedFontSize = widget.fontSize ?? (widget.compact ? 14.5 : 17.5);
    final scale = !enabled
        ? 1.0
        : _pressed
        ? 0.965
        : (_hovered ? 1.02 : 1.0);

    final effectiveTextColor = enabled
        ? widget.textColor
        : widget.textColor.withValues(alpha: 0.58);

    return SizedBox(
      width: widget.width,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: enabled
              ? () {
                  WesternAudioService.instance.playButtonTap();
                  widget.onPressed?.call();
                }
              : null,
          child: AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 95),
            curve: Curves.easeOutQuad,
            child: Opacity(
              opacity: enabled ? 1.0 : 0.65,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _pressed
                      ? const <BoxShadow>[
                          BoxShadow(
                            color: WesternCartoonTheme.inkBlack,
                            offset: Offset(0, 2),
                            blurRadius: 0,
                          ),
                        ]
                      : WesternCartoonTheme.compactCartoonShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: widget.fillColor,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: WesternCartoonTheme.inkBlack,
                              width: 3.0,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: WesternAssetImage(
                          assetPath: AssetPaths.btnWoodPlank,
                          fit: BoxFit.fill,
                          color: _plankTintColor(enabled),
                          colorBlendMode: _plankTintColor(enabled) != null
                              ? BlendMode.modulate
                              : null,
                        ),
                      ),
                      Padding(
                        padding: resolvedPadding,
                        child: Row(
                          mainAxisSize: widget.width != null
                              ? MainAxisSize.max
                              : MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            if (widget.leading != null) ...<Widget>[
                              widget.leading!,
                              SizedBox(width: widget.compact ? 6 : 9),
                            ] else if (widget.icon != null) ...<Widget>[
                              Icon(
                                widget.icon,
                                color: effectiveTextColor,
                                size: widget.compact ? 18 : 22,
                              ),
                              SizedBox(width: widget.compact ? 6 : 9),
                            ],
                            Flexible(
                              child: Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: WesternCartoonTheme.outlinedDisplayStyle(
                                  fontSize: resolvedFontSize,
                                  color: effectiveTextColor,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            if (widget.goldCost != null) ...<Widget>[
                              SizedBox(width: widget.compact ? 6 : 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: WesternCartoonTheme.inkBlack
                                      .withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: WesternCartoonTheme.sheriffGold,
                                    width: 1.6,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const WesternAssetImage(
                                      assetPath: AssetPaths.iconGoldCoin,
                                      width: 16,
                                      height: 16,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${widget.goldCost}',
                                      style: WesternCartoonTheme
                                          .outlinedLabelStyle(
                                            fontSize: widget.compact ? 12 : 13,
                                            color:
                                                WesternCartoonTheme.sheriffGold,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (widget.trailing != null) ...<Widget>[
                              SizedBox(width: widget.compact ? 6 : 8),
                              widget.trailing!,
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
        ),
      ),
    );
  }
}

/// Gold coin counter badge powered by `icon_gold_coin.png`.
class WesternGoldBadge extends StatelessWidget {
  const WesternGoldBadge({
    required this.gold,
    super.key,
    this.prefix = '',
    this.compact = false,
  });

  final int gold;
  final String prefix;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 20.0 : 26.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: WesternCartoonTheme.woodPlankDecoration(
        fillColor: WesternCartoonTheme.saloonWoodDark,
        borderRadius: 999,
        borderColor: WesternCartoonTheme.inkBlack,
        borderWidth: 2.6,
        compactShadow: true,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          WesternAssetImage(
            assetPath: AssetPaths.iconGoldCoin,
            width: iconSize,
            height: iconSize,
          ),
          const SizedBox(width: 6),
          Text(
            '$prefix$gold',
            style: WesternCartoonTheme.outlinedDisplayStyle(
              fontSize: compact ? 14 : 17,
              color: WesternCartoonTheme.sheriffGold,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact Western stat pill supporting either a PNG icon asset or Material icon.
class WesternStatPill extends StatelessWidget {
  const WesternStatPill({
    required this.value,
    super.key,
    this.label,
    this.assetIcon,
    this.icon,
    this.accentColor = WesternCartoonTheme.parchmentCream,
    this.compact = false,
  });

  final String value;
  final String? label;
  final String? assetIcon;
  final IconData? icon;
  final Color accentColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconDim = compact ? 18.0 : 22.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 4 : 6,
      ),
      decoration: WesternCartoonTheme.woodPlankDecoration(
        fillColor: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.94),
        borderRadius: 999,
        borderWidth: 2.5,
        compactShadow: true,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (assetIcon != null) ...<Widget>[
            WesternAssetImage(
              assetPath: assetIcon!,
              width: iconDim,
              height: iconDim,
            ),
            const SizedBox(width: 5),
          ] else if (icon != null) ...<Widget>[
            Icon(icon, size: iconDim, color: accentColor),
            const SizedBox(width: 5),
          ],
          if (label != null) ...<Widget>[
            Text(
              '$label ',
              style: TextStyle(
                fontSize: compact ? 11 : 12.5,
                fontWeight: FontWeight.w800,
                color: WesternCartoonTheme.parchmentAged,
              ),
            ),
          ],
          Text(
            value,
            style: WesternCartoonTheme.outlinedLabelStyle(
              fontSize: compact ? 13 : 15,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Top-of-screen railroad / bullet-belt XP progress bar built around `xp_rail_bar.png`.
class WesternXpRailBar extends StatelessWidget {
  const WesternXpRailBar({
    required this.level,
    required this.currentXp,
    required this.xpToNextLevel,
    super.key,
    this.compact = false,
  });

  final int level;
  final int currentXp;
  final int xpToNextLevel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ratio = xpToNextLevel <= 0
        ? 0.0
        : (currentXp / xpToNextLevel).clamp(0.0, 1.0);
    final barHeight = compact ? 24.0 : 30.0;

    return SizedBox(
      height: barHeight,
      child: Row(
        children: <Widget>[
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 12,
              vertical: compact ? 2 : 4,
            ),
            decoration: WesternCartoonTheme.woodPlankDecoration(
              fillColor: WesternCartoonTheme.sheriffGold,
              borderRadius: 10,
              borderWidth: 2.6,
              compactShadow: true,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.stars_rounded,
                  size: compact ? 14 : 17,
                  color: WesternCartoonTheme.inkBlack,
                ),
                const SizedBox(width: 4),
                Text(
                  'NVL $level',
                  style: TextStyle(
                    color: WesternCartoonTheme.inkBlack,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 12 : 13.5,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final totalW = constraints.maxWidth;
                final horizontalInset = (totalW * 0.055).clamp(10.0, 28.0);
                final trackWidth = (totalW - horizontalInset * 2).clamp(
                  0.0,
                  totalW,
                );
                final fillW = trackWidth * ratio;

                return Stack(
                  alignment: Alignment.centerLeft,
                  children: <Widget>[
                    Positioned.fill(
                      child: WesternAssetImage(
                        assetPath: AssetPaths.xpRailBar,
                        fit: BoxFit.fill,
                      ),
                    ),
                    Positioned(
                      left: horizontalInset,
                      width: fillW,
                      top: barHeight * 0.27,
                      bottom: barHeight * 0.27,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                WesternCartoonTheme.skyTurquoise,
                                WesternCartoonTheme.sheriffGold,
                                Color(0xFFFFF4B8),
                              ],
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                              height: 3,
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Text(
                        'XP $currentXp / $xpToNextLevel',
                        style: WesternCartoonTheme.outlinedLabelStyle(
                          fontSize: compact ? 10.5 : 12,
                          color: WesternCartoonTheme.parchmentCream,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Cartoon cowboy health bar integrating `hp_bar_frame.png` (heart medallion + brass channel).
class WesternHpBar extends StatelessWidget {
  const WesternHpBar({
    required this.currentHp,
    required this.maxHp,
    super.key,
    this.width = 210,
    this.height = 34,
  });

  final double currentHp;
  final double maxHp;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ratio = maxHp <= 0 ? 0.0 : (currentHp / maxHp).clamp(0.0, 1.0);
    final Color barColor;
    if (ratio > 0.55) {
      barColor = WesternCartoonTheme.cactusGreen;
    } else if (ratio > 0.28) {
      barColor = WesternCartoonTheme.sheriffGold;
    } else {
      barColor = WesternCartoonTheme.banditCrimson;
    }

    final leftInset = width * 0.165;
    final rightInset = width * 0.045;
    final maxChannelW = (width - leftInset - rightInset).clamp(0.0, width);
    final fillW = maxChannelW * ratio;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: <Widget>[
          Positioned.fill(
            child: WesternAssetImage(
              assetPath: AssetPaths.hpBarFrame,
              fit: BoxFit.fill,
            ),
          ),
          if (fillW > 0.5)
            Positioned(
              left: leftInset,
              width: fillW,
              top: height * 0.25,
              bottom: height * 0.25,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Color.lerp(barColor, Colors.white, 0.25) ?? barColor,
                        barColor,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: leftInset,
            right: rightInset,
            child: Text(
              'HP ${currentHp.ceil()}/${maxHp.ceil()}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WesternCartoonTheme.outlinedLabelStyle(
                fontSize: height < 30 ? 11 : 12.5,
                color: WesternCartoonTheme.parchmentCream,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
