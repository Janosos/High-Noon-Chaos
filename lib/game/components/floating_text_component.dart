import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../ui/theme/western_cartoon_theme.dart';
import '../pools/object_pool.dart';

/// Visual flavor of a cartoon floating combat number.
enum FloatingTextKind {
  normal,
  critical,
  venom,
  burn,
  heal,
  playerHurt,
}

/// Pooled cartoon floating combat text (`PoolRegistry.keyFloatingTexts`)
/// rendered with thick `inkBlack` outline and zero per-frame layout allocations.
class FloatingTextComponent extends PositionComponent with Poolable {
  FloatingTextComponent() : super(priority: 60, anchor: Anchor.center);

  static const double _defaultLifetime = 0.68;

  static final Map<FloatingTextKind, TextStyle> _strokeStyles =
      <FloatingTextKind, TextStyle>{
        for (final kind in FloatingTextKind.values)
          kind: TextStyle(
            fontSize: _fontSizeFor(kind),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = kind == FloatingTextKind.critical ? 4.8 : 3.8
              ..strokeJoin = StrokeJoin.round
              ..color = WesternCartoonTheme.inkBlack,
          ),
      };

  static final Map<FloatingTextKind, TextStyle> _fillStyles =
      <FloatingTextKind, TextStyle>{
        for (final kind in FloatingTextKind.values)
          kind: TextStyle(
            fontSize: _fontSizeFor(kind),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
            color: _fillColorFor(kind),
          ),
      };

  static double _fontSizeFor(FloatingTextKind kind) {
    switch (kind) {
      case FloatingTextKind.critical:
        return 21.0;
      case FloatingTextKind.playerHurt:
      case FloatingTextKind.heal:
        return 17.0;
      case FloatingTextKind.normal:
      case FloatingTextKind.venom:
      case FloatingTextKind.burn:
        return 15.5;
    }
  }

  static Color _fillColorFor(FloatingTextKind kind) {
    switch (kind) {
      case FloatingTextKind.normal:
        return const Color(0xFFFFF6CC);
      case FloatingTextKind.critical:
        return const Color(0xFFFFB81C);
      case FloatingTextKind.venom:
        return const Color(0xFF5CE65C);
      case FloatingTextKind.burn:
        return const Color(0xFFFF7A29);
      case FloatingTextKind.heal:
        return const Color(0xFF2EE59D);
      case FloatingTextKind.playerHurt:
        return const Color(0xFFFF5252);
    }
  }

  final TextPainter _strokePainter = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  );
  final TextPainter _fillPainter = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  );

  double _elapsed = 0.0;
  double _lifetime = _defaultLifetime;
  double _velX = 0.0;
  double _velY = -58.0;
  double _baseScale = 1.0;
  double _currentScale = 1.0;
  Offset _paintOffset = Offset.zero;
  void Function(FloatingTextComponent self)? _onFinished;

  String _currentText = '';
  FloatingTextKind _kind = FloatingTextKind.normal;

  String get currentText => _currentText;
  FloatingTextKind get kind => _kind;

  @override
  void onAcquire() {
    _elapsed = 0.0;
    _lifetime = _defaultLifetime;
    _velX = 0.0;
    _velY = -58.0;
    _baseScale = 1.0;
    _currentScale = 1.0;
    _onFinished = null;
  }

  @override
  void onRelease() {
    _onFinished = null;
  }

  /// Configures and lays out text once upon acquisition from `FloatingTextPool`.
  void configure({
    required String label,
    required Vector2 worldPosition,
    required FloatingTextKind textKind,
    required void Function(FloatingTextComponent self) onFinished,
    double driftX = 0.0,
  }) {
    _currentText = label;
    _kind = textKind;
    _onFinished = onFinished;
    _elapsed = 0.0;
    _lifetime = textKind == FloatingTextKind.critical ? 0.78 : _defaultLifetime;
    _velX = driftX;
    _velY = textKind == FloatingTextKind.critical ? -76.0 : -58.0;
    _baseScale = textKind == FloatingTextKind.critical ? 1.35 : 1.08;
    _currentScale = _baseScale;

    position.setValues(worldPosition.x, worldPosition.y - 20.0);

    _strokePainter.text = TextSpan(text: label, style: _strokeStyles[textKind]);
    _strokePainter.layout();

    _fillPainter.text = TextSpan(text: label, style: _fillStyles[textKind]);
    _fillPainter.layout();

    size.setValues(_fillPainter.width, _fillPainter.height);
    _paintOffset = Offset(-_fillPainter.width * 0.5, -_fillPainter.height * 0.5);
  }

  @override
  void update(double dt) {
    if (!isPooledActive) {
      return;
    }

    _elapsed += dt;
    if (_elapsed >= _lifetime) {
      _onFinished?.call(this);
      return;
    }

    position.x += _velX * dt;
    position.y += _velY * dt;
    _velY *= 0.94;

    final progress = _elapsed / _lifetime;
    if (progress < 0.22) {
      final t = progress / 0.22;
      _currentScale = _baseScale * (0.78 + 0.34 * t);
    } else if (progress < 0.72) {
      _currentScale = 1.0;
    } else {
      final fadeT = (progress - 0.72) / 0.28;
      _currentScale = (1.0 - fadeT * 0.75).clamp(0.2, 1.0);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!isPooledActive || _currentText.isEmpty) {
      return;
    }

    canvas.save();
    canvas.scale(_currentScale, _currentScale);
    _strokePainter.paint(canvas, _paintOffset);
    _fillPainter.paint(canvas, _paintOffset);
    canvas.restore();
  }
}
