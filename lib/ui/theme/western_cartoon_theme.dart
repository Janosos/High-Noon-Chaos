import 'package:material_ui/material_ui.dart';

/// Warm cel-shaded Wild West Cartoon 2D color palette, thick ink borders,
/// typography, and reusable saloon plank decorations for High Noon Chaos.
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

  static BoxDecoration woodPlankDecoration({
    Color fillColor = saloonWoodMid,
    double borderRadius = 14.0,
  }) {
    return BoxDecoration(
      color: fillColor,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: inkBlack, width: outlineWidth),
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

  static TextStyle outlinedDisplayStyle({
    double fontSize = 36.0,
    Color color = sheriffGold,
    FontWeight fontWeight = FontWeight.w900,
    double letterSpacing = 1.2,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color,
      shadows: const <Shadow>[
        Shadow(color: inkBlack, offset: Offset(-2, -2), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(2, -2), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(-2, 2), blurRadius: 0),
        Shadow(color: inkBlack, offset: Offset(2, 3), blurRadius: 0),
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

/// Reusable cel-shaded wooden saloon button widget with hard cartoon shadow.
class WesternPlankButton extends StatelessWidget {
  const WesternPlankButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.fillColor = WesternCartoonTheme.saloonWoodMid,
    this.textColor = WesternCartoonTheme.parchmentCream,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color fillColor;
  final Color textColor;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14.0),
          onTap: onPressed,
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
            decoration: WesternCartoonTheme.woodPlankDecoration(
              fillColor: enabled
                  ? fillColor
                  : fillColor.withValues(alpha: 0.45),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, color: textColor, size: 22),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: WesternCartoonTheme.outlinedDisplayStyle(
                      fontSize: 18,
                      color: textColor,
                      letterSpacing: 0.9,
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
}
