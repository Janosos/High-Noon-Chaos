import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../audio/western_audio_service.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../high_noon_game.dart';

class _CartoonParticle {
  bool active = false;
  double x = 0.0;
  double y = 0.0;
  double vx = 0.0;
  double vy = 0.0;
  double gravityY = 0.0;
  double drag = 1.0;
  double startRadius = 4.0;
  double endRadius = 0.5;
  double elapsed = 0.0;
  double lifetime = 0.4;
  Color fillColor = const Color(0xFFFFFFFF);
  bool drawOutline = true;
}

/// Centralized Game Feel / Juice coordinator (`priority: 40` in `world`):
/// - Drift-free camera screen shake (respecting `metaProgression.screenShakeEnabled`).
/// - Fixed-capacity (`192` slots), zero-GC cartoon particle buffer for walk dust,
///   gunsmoke, bullet sparks, explosions, fire embers, and venom bubbles.
class JuiceManager extends Component with HasGameReference<HighNoonGame> {
  JuiceManager({Random? rng}) : _rng = rng ?? Random(1889), super(priority: 40);

  static const int _maxParticles = 192;

  final Random _rng;
  final List<_CartoonParticle> _particles = List<_CartoonParticle>.generate(
    _maxParticles,
    (_) => _CartoonParticle(),
    growable: false,
  );
  int _cursor = 0;

  double _shakeIntensity = 0.0;
  double _shakeDuration = 0.0;
  double _shakeElapsed = 0.0;
  double _shakePhase = 0.0;
  final Vector2 _lastShakeOffset = Vector2.zero();

  final Paint _fillPaint = Paint();
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  bool get isShaking => _shakeElapsed < _shakeDuration && _shakeIntensity > 0.0;
  Vector2 get currentShakeOffset => _lastShakeOffset;

  int get activeParticleCount {
    var count = 0;
    for (var i = 0; i < _maxParticles; i++) {
      if (_particles[i].active) {
        count += 1;
      }
    }
    return count;
  }

  /// Clears all active particles and camera shake state.
  void reset() {
    _shakeIntensity = 0.0;
    _shakeDuration = 0.0;
    _shakeElapsed = 0.0;
    _lastShakeOffset.setZero();
    for (var i = 0; i < _maxParticles; i++) {
      _particles[i].active = false;
    }
  }

  /// Triggers a damped camera shake (ignored if disabled in settings).
  void triggerScreenShake({double intensity = 6.5, double duration = 0.22}) {
    if (!game.metaProgression.screenShakeEnabled) {
      return;
    }
    if (intensity >= _shakeIntensity || _shakeElapsed >= _shakeDuration) {
      _shakeIntensity = intensity;
      _shakeDuration = duration;
      _shakeElapsed = 0.0;
    } else {
      // Extend ongoing heavier shake slightly.
      _shakeDuration = max(_shakeDuration, _shakeElapsed + duration * 0.65);
    }
  }

  /// Called by `HighNoonGame.update(dt)` immediately after `super.update(dt)`
  /// so `FollowBehavior` has centered `camera.viewfinder.position` on the hero,
  /// allowing drift-free shake offset overlays.
  void applyCameraShake(double dt) {
    if (!game.metaProgression.screenShakeEnabled ||
        _shakeIntensity <= 0.0 ||
        _shakeElapsed >= _shakeDuration) {
      _lastShakeOffset.setZero();
      _shakeIntensity = 0.0;
      return;
    }

    _shakeElapsed += dt;
    if (_shakeElapsed >= _shakeDuration) {
      _shakeIntensity = 0.0;
      _lastShakeOffset.setZero();
      return;
    }

    _shakePhase += dt * 52.0;
    final decay = 1.0 - (_shakeElapsed / _shakeDuration);
    final amp = _shakeIntensity * decay * decay;
    final ox = (sin(_shakePhase * 1.7) + (_rng.nextDouble() - 0.5) * 0.7) * amp;
    final oy = (cos(_shakePhase * 2.3) + (_rng.nextDouble() - 0.5) * 0.7) * amp;

    _lastShakeOffset.setValues(ox, oy);
    game.camera.viewfinder.position.add(_lastShakeOffset);
  }

  // ---------------------------------------------------------------------------
  // Cartoon Particle Emitters (Zero Heap Allocation)
  // ---------------------------------------------------------------------------

  void emitWalkDust(Vector2 feetPosition) {
    for (var i = 0; i < 2; i++) {
      final p = _nextSlot();
      p.active = true;
      p.x = feetPosition.x + (_rng.nextDouble() - 0.5) * 14.0;
      p.y = feetPosition.y + 22.0 + (_rng.nextDouble() - 0.5) * 6.0;
      p.vx = (_rng.nextDouble() - 0.5) * 28.0;
      p.vy = -10.0 - _rng.nextDouble() * 18.0;
      p.gravityY = -6.0;
      p.drag = 0.92;
      p.startRadius = 4.2 + _rng.nextDouble() * 2.4;
      p.endRadius = 0.8;
      p.elapsed = 0.0;
      p.lifetime = 0.30 + _rng.nextDouble() * 0.12;
      p.fillColor = i.isEven
          ? const Color(0xFFEBD096)
          : const Color(0xFFD9B26F);
      p.drawOutline = true;
    }
  }

  void emitGunSmoke(
    Vector2 origin,
    Vector2 direction, {
    bool heavy = false,
  }) {
    final muzzleX = origin.x + direction.x * 22.0;
    final muzzleY = origin.y + direction.y * 22.0;

    // Crisp muzzle flash spark.
    final flash = _nextSlot();
    flash.active = true;
    flash.x = muzzleX;
    flash.y = muzzleY;
    flash.vx = direction.x * 45.0;
    flash.vy = direction.y * 45.0;
    flash.gravityY = 0.0;
    flash.drag = 0.82;
    flash.startRadius = heavy ? 8.5 : 6.0;
    flash.endRadius = 1.0;
    flash.elapsed = 0.0;
    flash.lifetime = 0.11;
    flash.fillColor = const Color(0xFFFFE566);
    flash.drawOutline = true;

    // Cartoon gunsmoke puffs.
    final count = heavy ? 4 : 2;
    for (var i = 0; i < count; i++) {
      final p = _nextSlot();
      p.active = true;
      p.x = muzzleX + (_rng.nextDouble() - 0.5) * 6.0;
      p.y = muzzleY + (_rng.nextDouble() - 0.5) * 6.0;
      p.vx = direction.x * (24.0 + _rng.nextDouble() * 34.0) +
          (_rng.nextDouble() - 0.5) * 26.0;
      p.vy = direction.y * (24.0 + _rng.nextDouble() * 34.0) -
          14.0 -
          _rng.nextDouble() * 18.0;
      p.gravityY = -18.0;
      p.drag = 0.90;
      p.startRadius = (heavy ? 5.8 : 4.2) + _rng.nextDouble() * 2.0;
      p.endRadius = 1.2;
      p.elapsed = 0.0;
      p.lifetime = 0.28 + _rng.nextDouble() * 0.14;
      p.fillColor = i.isEven
          ? const Color(0xFFF2EFE9)
          : const Color(0xFFC7C2B8);
      p.drawOutline = true;
    }
  }

  void emitHitSparks(Vector2 hitPos, {bool isCrit = false}) {
    WesternAudioService.instance.playEnemyImpact(isCrit: isCrit);
    final count = isCrit ? 6 : 3;
    for (var i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * pi * 2.0;
      final speed = (isCrit ? 95.0 : 65.0) + _rng.nextDouble() * 70.0;
      final p = _nextSlot();
      p.active = true;
      p.x = hitPos.x;
      p.y = hitPos.y;
      p.vx = cos(angle) * speed;
      p.vy = sin(angle) * speed;
      p.gravityY = 90.0;
      p.drag = 0.88;
      p.startRadius = isCrit ? 4.6 : 3.2;
      p.endRadius = 0.5;
      p.elapsed = 0.0;
      p.lifetime = 0.20 + _rng.nextDouble() * 0.10;
      p.fillColor = isCrit
          ? const Color(0xFFFFC933)
          : const Color(0xFFFFF3D6);
      p.drawOutline = true;
    }
  }

  void emitExplosion(
    Vector2 center, {
    double radius = 80.0,
    bool isHeavy = false,
  }) {
    WesternAudioService.instance.playExplosion(heavy: isHeavy);
    triggerScreenShake(
      intensity: isHeavy ? 12.5 : 7.5,
      duration: isHeavy ? 0.34 : 0.22,
    );

    final sparkCount = isHeavy ? 18 : 12;
    for (var i = 0; i < sparkCount; i++) {
      final angle = (pi * 2.0 * i / sparkCount) + (_rng.nextDouble() - 0.5) * 0.3;
      final speed = (radius * 1.35) + _rng.nextDouble() * 90.0;
      final p = _nextSlot();
      p.active = true;
      p.x = center.x + cos(angle) * 8.0;
      p.y = center.y + sin(angle) * 8.0;
      p.vx = cos(angle) * speed;
      p.vy = sin(angle) * speed;
      p.gravityY = 45.0;
      p.drag = 0.89;
      p.startRadius = (isHeavy ? 7.5 : 5.5) + _rng.nextDouble() * 3.0;
      p.endRadius = 1.0;
      p.elapsed = 0.0;
      p.lifetime = 0.32 + _rng.nextDouble() * 0.18;
      if (i % 3 == 0) {
        p.fillColor = const Color(0xFFFFE047);
      } else if (i % 3 == 1) {
        p.fillColor = const Color(0xFFFF6E27);
      } else {
        p.fillColor = const Color(0xFF5A524C);
      }
      p.drawOutline = true;
    }
  }

  void emitFireEmbers(Vector2 center, {double radius = 42.0, int count = 3}) {
    for (var i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * pi * 2.0;
      final dist = _rng.nextDouble() * radius * 0.78;
      final p = _nextSlot();
      p.active = true;
      p.x = center.x + cos(angle) * dist;
      p.y = center.y + sin(angle) * dist;
      p.vx = (_rng.nextDouble() - 0.5) * 24.0;
      p.vy = -34.0 - _rng.nextDouble() * 32.0;
      p.gravityY = -20.0;
      p.drag = 0.95;
      p.startRadius = 3.8 + _rng.nextDouble() * 2.2;
      p.endRadius = 0.6;
      p.elapsed = 0.0;
      p.lifetime = 0.34 + _rng.nextDouble() * 0.16;
      p.fillColor = i.isEven
          ? const Color(0xFFFF8C24)
          : const Color(0xFFFFDD3C);
      p.drawOutline = true;
    }
  }

  void emitVenomBubbles(Vector2 center, {int count = 3}) {
    for (var i = 0; i < count; i++) {
      final p = _nextSlot();
      p.active = true;
      p.x = center.x + (_rng.nextDouble() - 0.5) * 22.0;
      p.y = center.y + (_rng.nextDouble() - 0.5) * 16.0;
      p.vx = (_rng.nextDouble() - 0.5) * 20.0;
      p.vy = -26.0 - _rng.nextDouble() * 22.0;
      p.gravityY = -12.0;
      p.drag = 0.94;
      p.startRadius = 4.0 + _rng.nextDouble() * 2.2;
      p.endRadius = 0.8;
      p.elapsed = 0.0;
      p.lifetime = 0.36 + _rng.nextDouble() * 0.16;
      p.fillColor = i.isEven
          ? const Color(0xFF5CE65C)
          : const Color(0xFFA2FF5E);
      p.drawOutline = true;
    }
  }

  void emitEnemyDeathBurst(Vector2 pos, {bool isBoss = false}) {
    if (isBoss) {
      emitExplosion(pos, radius: 130.0, isHeavy: true);
      return;
    }
    for (var i = 0; i < 6; i++) {
      final angle = (pi * 2.0 * i / 6.0) + _rng.nextDouble() * 0.4;
      final speed = 50.0 + _rng.nextDouble() * 55.0;
      final p = _nextSlot();
      p.active = true;
      p.x = pos.x;
      p.y = pos.y;
      p.vx = cos(angle) * speed;
      p.vy = sin(angle) * speed;
      p.gravityY = 30.0;
      p.drag = 0.88;
      p.startRadius = 5.0 + _rng.nextDouble() * 2.0;
      p.endRadius = 0.8;
      p.elapsed = 0.0;
      p.lifetime = 0.26 + _rng.nextDouble() * 0.12;
      p.fillColor = i.isEven
          ? const Color(0xFFFFF3D6)
          : const Color(0xFFE5A952);
      p.drawOutline = true;
    }
  }

  void emitCelebrationBurst(Vector2 pos, {bool isEvolutionOrChest = false}) {
    if (isEvolutionOrChest) {
      triggerScreenShake(intensity: 7.0, duration: 0.24);
    }
    final count = isEvolutionOrChest ? 20 : 12;
    for (var i = 0; i < count; i++) {
      final angle = (pi * 2.0 * i / count) + (_rng.nextDouble() - 0.5) * 0.25;
      final speed =
          (isEvolutionOrChest ? 115.0 : 80.0) + _rng.nextDouble() * 85.0;
      final p = _nextSlot();
      p.active = true;
      p.x = pos.x;
      p.y = pos.y;
      p.vx = cos(angle) * speed;
      p.vy = sin(angle) * speed - 20.0;
      p.gravityY = 40.0;
      p.drag = 0.90;
      p.startRadius = (isEvolutionOrChest ? 6.4 : 4.8) + _rng.nextDouble() * 2.2;
      p.endRadius = 0.8;
      p.elapsed = 0.0;
      p.lifetime = 0.36 + _rng.nextDouble() * 0.18;
      if (i % 3 == 0) {
        p.fillColor = WesternCartoonTheme.sheriffGold;
      } else if (i % 3 == 1) {
        p.fillColor = isEvolutionOrChest
            ? WesternCartoonTheme.evolvedViolet
            : WesternCartoonTheme.parchmentCream;
      } else {
        p.fillColor = WesternCartoonTheme.skyTurquoise;
      }
      p.drawOutline = true;
    }
  }

  _CartoonParticle _nextSlot() {
    final slot = _particles[_cursor];
    _cursor = (_cursor + 1) % _maxParticles;
    return slot;
  }

  @override
  void update(double dt) {
    for (var i = 0; i < _maxParticles; i++) {
      final p = _particles[i];
      if (!p.active) {
        continue;
      }
      p.elapsed += dt;
      if (p.elapsed >= p.lifetime) {
        p.active = false;
        continue;
      }
      p.vy += p.gravityY * dt;
      p.vx *= p.drag;
      p.vy *= p.drag;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
    }
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < _maxParticles; i++) {
      final p = _particles[i];
      if (!p.active) {
        continue;
      }
      final t = (p.elapsed / p.lifetime).clamp(0.0, 1.0);
      final r = p.startRadius + (p.endRadius - p.startRadius) * t;
      if (r <= 0.4) {
        continue;
      }
      final center = Offset(p.x, p.y);
      _fillPaint.color = p.fillColor;
      canvas.drawCircle(center, r, _fillPaint);
      if (p.drawOutline && r >= 1.8) {
        canvas.drawCircle(center, r, _outlinePaint);
      }
    }
  }
}
