import 'dart:ui';

import 'package:flame/components.dart';

import '../../assets/asset_paths.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../high_noon_game.dart';

/// Camera backdrop rendering a warm sunset sky gradient and horizontally
/// wrapping Monument Valley mesas (`desert_mesa_parallax.png`).
class DesertMesaBackdrop extends Component with HasGameReference<HighNoonGame> {
  DesertMesaBackdrop() : super(priority: -200);

  static const double _parallaxWidth = 1024.0;
  static const double _parallaxHeight = 256.0;
  static const double _parallaxFactorX = 0.18;

  Sprite? _mesaSprite;
  final Vector2 _renderPos = Vector2.zero();
  final Vector2 _renderSize = Vector2(_parallaxWidth, _parallaxHeight);

  static final Paint _skyTopPaint = Paint()
    ..color = WesternCartoonTheme.sunsetOrange;
  static final Paint _skyMidPaint = Paint()
    ..color = WesternCartoonTheme.desertSandMid;
  static final Paint _floorFallbackPaint = Paint()
    ..color = WesternCartoonTheme.desertSandLight;
  static final Paint _mesaPaint = Paint()..filterQuality = FilterQuality.low;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_mesaSprite != null) {
      return;
    }
    final key = AssetPaths.flamePath(AssetPaths.desertMesaParallax);
    if (game.images.containsKey(key)) {
      _mesaSprite = Sprite(game.images.fromCache(key));
    }
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprite();
    final viewportSize = game.camera.viewport.virtualSize;
    final vw = viewportSize.x > 0 ? viewportSize.x : 1280.0;
    final vh = viewportSize.y > 0 ? viewportSize.y : 720.0;

    canvas.drawRect(Rect.fromLTWH(0, 0, vw, vh * 0.28), _skyTopPaint);
    canvas.drawRect(
      Rect.fromLTWH(0, vh * 0.28, vw, vh * 0.22),
      _skyMidPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, vh * 0.50, vw, vh * 0.50),
      _floorFallbackPaint,
    );

    final sprite = _mesaSprite;
    if (sprite == null) {
      return;
    }

    final camX = game.camera.viewfinder.position.x;
    var scrollX = -(camX * _parallaxFactorX) % _parallaxWidth;
    if (scrollX > 0) {
      scrollX -= _parallaxWidth;
    }

    final horizonY = (vh * 0.50) - _parallaxHeight + 24.0;
    for (var x = scrollX; x < vw + _parallaxWidth; x += _parallaxWidth) {
      _renderPos.setValues(x, horizonY);
      sprite.render(
        canvas,
        position: _renderPos,
        size: _renderSize,
        overridePaint: _mesaPaint,
        bleed: 0.5,
      );
    }
  }
}

/// Subtle viewport horizon strip (`desert_mesa_parallax.png`) rendered along the
/// top edge of the camera viewport so the player perceives canyon parallax
/// motion even while traversing the infinite sand plain.
class DesertHorizonStrip extends Component with HasGameReference<HighNoonGame> {
  DesertHorizonStrip() : super(priority: -50);

  static const double _stripWidth = 768.0;
  static const double _stripHeight = 92.0;
  static const double _parallaxFactorX = 0.16;

  Sprite? _mesaSprite;
  final Vector2 _renderPos = Vector2.zero();
  final Vector2 _renderSize = Vector2(_stripWidth, _stripHeight);

  static final Paint _horizonPaint = Paint()
    ..color = const Color(0x38FFFFFF)
    ..filterQuality = FilterQuality.low;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_mesaSprite != null) {
      return;
    }
    final key = AssetPaths.flamePath(AssetPaths.desertMesaParallax);
    if (game.images.containsKey(key)) {
      _mesaSprite = Sprite(game.images.fromCache(key));
    }
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprite();
    final sprite = _mesaSprite;
    if (sprite == null) {
      return;
    }

    final viewportSize = game.camera.viewport.virtualSize;
    final vw = viewportSize.x > 0 ? viewportSize.x : 1280.0;
    final camX = game.camera.viewfinder.position.x;

    var startX = -(camX * _parallaxFactorX) % _stripWidth;
    if (startX > 0) {
      startX -= _stripWidth;
    }

    for (var x = startX; x < vw + _stripWidth; x += _stripWidth) {
      _renderPos.setValues(x, -6.0);
      sprite.render(
        canvas,
        position: _renderPos,
        size: _renderSize,
        overridePaint: _horizonPaint,
        bleed: 0.5,
      );
    }
  }
}

/// Infinite, allocation-free Wild West desert arena rendered directly across
/// `camera.visibleWorldRect` with margin:
/// - Seamless `256x256` `desert_sand_tile.png` floor tiles.
/// - Deterministic cell decorations from `desert_props_sheet.png` (`4x 64x64`:
///   bull skull, saguaro cactus, desert rock + shrub, broken wagon wheel).
class InfiniteDesertMap extends Component with HasGameReference<HighNoonGame> {
  InfiniteDesertMap() : super(priority: -100);

  static const double tileSize = 256.0;
  static const double propBaseSize = AssetPaths.desertPropFrameSize;
  static const double _originClearRadiusSq = 128.0 * 128.0;

  Sprite? _sandTileSprite;
  final List<Sprite> _propSprites = <Sprite>[];

  final Vector2 _scratchPos = Vector2.zero();
  final Vector2 _scratchSize = Vector2(tileSize, tileSize);

  static final Paint _tilePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _propShadowPaint = Paint()
    ..color = const Color(0x341E120A);
  static final Paint _fallbackSandPaintA = Paint()
    ..color = WesternCartoonTheme.desertSandLight;
  static final Paint _fallbackSandPaintB = Paint()
    ..color = const Color(0xFFF0CB7E);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _tryBindSprites();
  }

  void _tryBindSprites() {
    if (_sandTileSprite == null) {
      final sandKey = AssetPaths.flamePath(AssetPaths.desertSandTile);
      if (game.images.containsKey(sandKey)) {
        _sandTileSprite = Sprite(game.images.fromCache(sandKey));
      }
    }

    if (_propSprites.isEmpty) {
      final propsKey = AssetPaths.flamePath(AssetPaths.desertPropsSheet);
      if (game.images.containsKey(propsKey)) {
        final sheet = game.images.fromCache(propsKey);
        for (var i = 0; i < AssetPaths.desertPropsCount; i++) {
          _propSprites.add(
            Sprite(
              sheet,
              srcPosition: Vector2(i * propBaseSize, 0),
              srcSize: Vector2.all(propBaseSize),
            ),
          );
        }
      }
    }
  }

  /// Pure deterministic 31-bit hash for integer grid coordinates `(cx, cy)`.
  static int cellHash(int cx, int cy, [int salt = 0]) {
    var h = (cx * 374761393) ^ (cy * 668265263) ^ (salt * 1442695041);
    h = (h ^ (h >> 13)) * 1274126177;
    return (h ^ (h >> 16)) & 0x7fffffff;
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprites();

    final visible = game.camera.visibleWorldRect;
    final double left;
    final double right;
    final double top;
    final double bottom;

    if (visible.width > 1.0 && visible.height > 1.0) {
      left = visible.left - tileSize;
      right = visible.right + tileSize;
      top = visible.top - tileSize;
      bottom = visible.bottom + tileSize;
    } else {
      final center = game.camera.viewfinder.position;
      left = center.x - 640.0 - tileSize;
      right = center.x + 640.0 + tileSize;
      top = center.y - 360.0 - tileSize;
      bottom = center.y + 360.0 + tileSize;
    }

    final minCellX = (left / tileSize).floor();
    final maxCellX = (right / tileSize).floor();
    final minCellY = (top / tileSize).floor();
    final maxCellY = (bottom / tileSize).floor();

    final sand = _sandTileSprite;
    _scratchSize.setValues(tileSize, tileSize);

    // Pass 1: Seamless desert sand tiles.
    for (var cy = minCellY; cy <= maxCellY; cy++) {
      final worldY = cy * tileSize;
      for (var cx = minCellX; cx <= maxCellX; cx++) {
        final worldX = cx * tileSize;
        if (sand != null) {
          _scratchPos.setValues(worldX, worldY);
          sand.render(
            canvas,
            position: _scratchPos,
            size: _scratchSize,
            overridePaint: _tilePaint,
            bleed: 0.5,
          );
        } else {
          final paint = ((cx + cy) & 1) == 0
              ? _fallbackSandPaintA
              : _fallbackSandPaintB;
          canvas.drawRect(
            Rect.fromLTWH(worldX, worldY, tileSize + 0.5, tileSize + 0.5),
            paint,
          );
        }
      }
    }

    if (_propSprites.length < AssetPaths.desertPropsCount) {
      return;
    }

    // Pass 2: Deterministic desert props drawn cleanly over tile seams.
    for (var cy = minCellY; cy <= maxCellY; cy++) {
      final baseY = cy * tileSize;
      for (var cx = minCellX; cx <= maxCellX; cx++) {
        final baseX = cx * tileSize;
        final hPrimary = cellHash(cx, cy, 17);

        // ~40% of cells contain a primary Western prop.
        if ((hPrimary % 100) < 40) {
          _renderDeterministicProp(canvas, baseX, baseY, hPrimary);
        }

        // ~9% of cells contain a secondary prop in a separate sub-region.
        final hSecondary = cellHash(cx, cy, 91);
        if ((hSecondary % 100) < 9) {
          _renderDeterministicProp(canvas, baseX, baseY, hSecondary);
        }
      }
    }
  }

  void _renderDeterministicProp(
    Canvas canvas,
    double cellBaseX,
    double cellBaseY,
    int hash,
  ) {
    final propIndex = (hash >> 7) & 3;
    final offsetX = 36.0 + (((hash >> 9) & 0xFF) / 255.0) * 184.0;
    final offsetY = 36.0 + (((hash >> 17) & 0xFF) / 255.0) * 184.0;
    final centerX = cellBaseX + offsetX;
    final centerY = cellBaseY + offsetY;

    // Keep immediate player spawn origin unobstructed.
    if ((centerX * centerX) + (centerY * centerY) < _originClearRadiusSq) {
      return;
    }

    final scaleFactor = 0.86 + (((hash >> 25) & 0x1F) / 31.0) * 0.26;
    final drawSize = propBaseSize * scaleFactor;

    canvas.save();
    canvas.translate(centerX, centerY);
    canvas.scale(drawSize * 0.36, drawSize * 0.14);
    canvas.drawCircle(const Offset(0.0, 2.2), 1.0, _propShadowPaint);
    canvas.restore();

    _scratchPos.setValues(centerX, centerY);
    _scratchSize.setValues(drawSize, drawSize);
    _propSprites[propIndex].render(
      canvas,
      position: _scratchPos,
      size: _scratchSize,
      anchor: Anchor.center,
      overridePaint: _tilePaint,
    );
  }
}
