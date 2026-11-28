import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../assets/asset_paths.dart';
import '../../models/enemy_model.dart';
import '../../models/game_session_state.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../high_noon_game.dart';
import '../pools/object_pool.dart';

/// Collectible arena loot categories stored in `PoolRegistry.keyPickups`.
enum PickupKind {
  xpStar,
  goldCoin,
  casinoToken,
  bossChest,
}

/// Pooled arena collectible (`PoolRegistry.keyPickups`) representing:
/// - **Sheriff XP Stars** (`xp_star_bronze.png`, `xp_star_silver.png`, `xp_star_gold.png`)
/// - **Gold Coins** (`gold_coin_pickup.png`)
/// - **Boss Treasure Chests** (`boss_chest.png`)
///
/// Features cartoon bobbing, drop scatter impulse, passive magnet radius
/// detection, `Herradura Magnética` pulse attraction, and two-stage
/// kickback-then-accelerate magnetic flight into the player.
class PickupComponent extends PositionComponent
    with HasGameReference<HighNoonGame>, Poolable {
  PickupComponent()
    : super(
        size: Vector2.all(28.0),
        anchor: Anchor.center,
        priority: -10,
      );

  static const double collectionRadius = 24.0;
  static const double bossChestCollectionRadius = 40.0;
  static const double _kickbackDuration = 0.11;

  static final Map<String, Sprite> _spriteCache = <String, Sprite>{};

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _shadowPaint = Paint()..color = const Color(0x361E120A);
  static final Paint _glintPaint = Paint()
    ..color = const Color(0x40FFC933)
    ..style = PaintingStyle.fill;
  static final Paint _chestBeaconFillPaint = Paint()
    ..color = const Color(0x30FFC933)
    ..style = PaintingStyle.fill;
  static final Paint _chestBeaconStrokePaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;
  static final Paint _fallbackGoldPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold;
  static final Paint _fallbackSilverPaint = Paint()
    ..color = const Color(0xFFD8E6F2);
  static final Paint _fallbackBronzePaint = Paint()
    ..color = const Color(0xFFD68945);
  static final Paint _fallbackChestPaint = Paint()
    ..color = WesternCartoonTheme.evolvedViolet;
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4;

  PickupKind _kind = PickupKind.xpStar;
  XpStarTier _xpTier = XpStarTier.bronze;
  int _amount = 6;
  Sprite? _sprite;

  bool _isCollected = false;
  bool _isMagnetized = false;
  double _magnetElapsed = 0.0;
  double _homingSpeed = 280.0;
  double _age = 0.0;
  double _bobPhase = 0.0;

  final Vector2 _scatterVelocity = Vector2.zero();
  final Vector2 _kickbackDir = Vector2.zero();
  final Vector2 _zeroPos = Vector2.zero();

  PickupKind get kind => _kind;
  XpStarTier get xpTier => _xpTier;
  int get amount => _amount;
  bool get isMagnetized => _isMagnetized;
  bool get isActivePickup => isPooledActive && !_isCollected;

  @override
  void onAcquire() {
    _isCollected = false;
    _isMagnetized = false;
    _magnetElapsed = 0.0;
    _homingSpeed = 280.0;
    _age = 0.0;
    _scatterVelocity.setZero();
    _kickbackDir.setZero();
  }

  @override
  void onRelease() {
    _isCollected = true;
    _isMagnetized = false;
    _scatterVelocity.setZero();
  }

  Sprite? _resolveSprite(String relativeAsset) {
    final key = AssetPaths.flamePath(relativeAsset);
    final cached = _spriteCache[key];
    if (cached != null) {
      return cached;
    }
    if (game.images.containsKey(key)) {
      final loaded = Sprite(game.images.fromCache(key));
      _spriteCache[key] = loaded;
      return loaded;
    }
    return null;
  }

  /// Resolves the visual Sheriff Star tier for a given XP value.
  static XpStarTier tierForXpAmount(int xpValue, {XpStarTier? minimumTier}) {
    XpStarTier computed;
    if (xpValue >= 70) {
      computed = XpStarTier.gold;
    } else if (xpValue >= 18) {
      computed = XpStarTier.silver;
    } else {
      computed = XpStarTier.bronze;
    }
    if (minimumTier != null && minimumTier.index > computed.index) {
      return minimumTier;
    }
    return computed;
  }

  void configureXpStar({
    required Vector2 worldPosition,
    required int xpAmount,
    required XpStarTier initialTier,
    Vector2? scatterImpulse,
    double bobPhase = 0.0,
  }) {
    _kind = PickupKind.xpStar;
    _amount = max(1, xpAmount);
    _xpTier = tierForXpAmount(_amount, minimumTier: initialTier);
    _bobPhase = bobPhase;
    priority = -10;
    _applyStarVisuals();

    position.setFrom(worldPosition);
    if (scatterImpulse != null) {
      _scatterVelocity.setFrom(scatterImpulse);
    }
  }

  void configureGoldCoin({
    required Vector2 worldPosition,
    required int goldAmount,
    Vector2? scatterImpulse,
    double bobPhase = 0.0,
  }) {
    _kind = PickupKind.goldCoin;
    _amount = max(1, goldAmount);
    _bobPhase = bobPhase;
    priority = -9;
    size.setAll(26.0);
    _sprite = _resolveSprite(AssetPaths.goldCoinPickup);

    position.setFrom(worldPosition);
    if (scatterImpulse != null) {
      _scatterVelocity.setFrom(scatterImpulse);
    }
  }

  void configureCasinoToken({
    required Vector2 worldPosition,
    int tokenAmount = 1,
    Vector2? scatterImpulse,
    double bobPhase = 0.0,
  }) {
    _kind = PickupKind.casinoToken;
    _amount = max(1, tokenAmount);
    _bobPhase = bobPhase;
    priority = -8;
    size.setAll(28.0);
    _sprite = _resolveSprite(AssetPaths.iconCasinoToken);

    position.setFrom(worldPosition);
    if (scatterImpulse != null) {
      _scatterVelocity.setFrom(scatterImpulse);
    }
  }

  void configureBossChest({
    required Vector2 worldPosition,
    double bobPhase = 0.0,
  }) {
    _kind = PickupKind.bossChest;
    _amount = 1;
    _bobPhase = bobPhase;
    priority = 6;
    size.setAll(54.0);
    _sprite = _resolveSprite(AssetPaths.bossChest);
    position.setFrom(worldPosition);
  }

  void _applyStarVisuals() {
    switch (_xpTier) {
      case XpStarTier.bronze:
        size.setAll(26.0);
      case XpStarTier.silver:
        size.setAll(30.0);
      case XpStarTier.gold:
        size.setAll(34.0);
    }
    _sprite = _resolveSprite(_xpTier.spriteAsset);
  }

  /// Combines [extraXp] from a merged off-screen XP star without losing XP,
  /// upgrading visual tier (`bronze -> silver -> gold`) automatically.
  void absorbMergedXp(int extraXp) {
    if (_kind != PickupKind.xpStar || extraXp <= 0) {
      return;
    }
    _amount += extraXp;
    final nextTier = tierForXpAmount(_amount, minimumTier: _xpTier);
    if (nextTier != _xpTier) {
      _xpTier = nextTier;
      _applyStarVisuals();
    }
  }

  /// Initiates magnetic attraction toward the active cowboy.
  void magnetizeTowardPlayer({bool fromPulse = false}) {
    if (!isActivePickup ||
        _isMagnetized ||
        _kind == PickupKind.bossChest) {
      return;
    }
    _isMagnetized = true;
    _magnetElapsed = 0.0;
    _homingSpeed = fromPulse ? 420.0 : 300.0;

    final heroPos = game.followedTarget.position;
    final awayX = position.x - heroPos.x;
    final awayY = position.y - heroPos.y;
    final len = sqrt(awayX * awayX + awayY * awayY);
    if (len > 0.01) {
      _kickbackDir.setValues(awayX / len, awayY / len);
    } else {
      _kickbackDir.setValues(0.0, -1.0);
    }
  }

  @override
  void update(double dt) {
    if (!isActivePickup ||
        game.sessionState.phase.value != GameRunPhase.playing ||
        (game.playerComponent?.isDead ?? false)) {
      return;
    }

    _age += dt;

    // Damp initial drop scatter impulse.
    if (_scatterVelocity.length2 > 1.0) {
      position.x += _scatterVelocity.x * dt;
      position.y += _scatterVelocity.y * dt;
      _scatterVelocity.scale(exp(-11.0 * dt));
    }

    final heroPos = game.followedTarget.position;
    final dx = heroPos.x - position.x;
    final dy = heroPos.y - position.y;
    final distSq = dx * dx + dy * dy;

    if (_kind == PickupKind.bossChest) {
      // Boss chest is collected when the cowboy steps onto it (with gentle close pull).
      if (distSq <= bossChestCollectionRadius * bossChestCollectionRadius) {
        _collect();
        return;
      }
      if (distSq <= 76.0 * 76.0 && distSq > 1.0) {
        final dist = sqrt(distSq);
        position.x += (dx / dist) * 145.0 * dt;
        position.y += (dy / dist) * 145.0 * dt;
      }
      return;
    }

    if (!_isMagnetized) {
      final magnetR = game.playerComponent?.effectivePickupRadius ?? 85.0;
      if (distSq <= magnetR * magnetR) {
        magnetizeTowardPlayer();
      }
    }

    if (_isMagnetized) {
      _magnetElapsed += dt;
      if (_magnetElapsed < _kickbackDuration) {
        // Brief outward cartoon pop before zipping into the cowboy!
        final popSpeed = 115.0 * (1.0 - (_magnetElapsed / _kickbackDuration));
        position.x += _kickbackDir.x * popSpeed * dt;
        position.y += _kickbackDir.y * popSpeed * dt;
      } else {
        if (distSq <= collectionRadius * collectionRadius) {
          _collect();
          return;
        }
        _homingSpeed = min(980.0, _homingSpeed + 1150.0 * dt);
        final dist = sqrt(max(0.001, distSq));
        final step = min(dist, _homingSpeed * dt);
        position.x += (dx / dist) * step;
        position.y += (dy / dist) * step;

        final remainDx = heroPos.x - position.x;
        final remainDy = heroPos.y - position.y;
        if (remainDx * remainDx + remainDy * remainDy <=
            collectionRadius * collectionRadius) {
          _collect();
        }
      }
    } else if (distSq <= collectionRadius * collectionRadius) {
      _collect();
    }
  }

  void _collect() {
    if (_isCollected || !isPooledActive) {
      return;
    }
    _isCollected = true;
    game.progressionManager.handlePickupCollected(this);
  }

  @override
  void render(Canvas canvas) {
    if (!isActivePickup) {
      return;
    }

    final halfW = size.x * 0.5;
    final halfH = size.y * 0.5;
    final bobOffset = _isMagnetized
        ? 0.0
        : sin(_age * 4.6 + _bobPhase) * (_kind == PickupKind.bossChest ? 2.0 : 2.8);

    // Ground shadow oval.
    canvas.save();
    canvas.translate(halfW, size.y * 0.88);
    canvas.scale(size.x * 0.34, size.y * 0.13);
    canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
    canvas.restore();

    if (_kind == PickupKind.bossChest) {
      final pulseR = 30.0 + sin(_age * 5.0) * 4.5;
      final center = Offset(halfW, halfH);
      canvas.drawCircle(center, pulseR, _chestBeaconFillPaint);
      canvas.drawCircle(center, pulseR, _chestBeaconStrokePaint);
    } else if (_kind == PickupKind.xpStar && _xpTier == XpStarTier.gold) {
      canvas.drawCircle(
        Offset(halfW, halfH + bobOffset),
        size.x * 0.52,
        _glintPaint,
      );
    }

    canvas.save();
    canvas.translate(0.0, bobOffset);

    final sprite = _sprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    } else {
      final c = Offset(halfW, halfH);
      final Paint fill;
      if (_kind == PickupKind.bossChest || _kind == PickupKind.casinoToken) {
        fill = _fallbackChestPaint;
      } else if (_kind == PickupKind.goldCoin || _xpTier == XpStarTier.gold) {
        fill = _fallbackGoldPaint;
      } else if (_xpTier == XpStarTier.silver) {
        fill = _fallbackSilverPaint;
      } else {
        fill = _fallbackBronzePaint;
      }
      canvas.drawCircle(c, size.x * 0.36, fill);
      canvas.drawCircle(c, size.x * 0.36, _outlinePaint);
    }
    canvas.restore();
  }
}
