import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/assets/asset_paths.dart';

const List<int> _pngSignature = <int>[137, 80, 78, 71, 13, 10, 26, 10];

const Map<String, (int, int)> _expectedDimensions = <String, (int, int)>{
  // UI (11)
  AssetPaths.logoHighNoonChaos: (800, 300),
  AssetPaths.creatorAvatar: (512, 512),
  AssetPaths.menuDesertBg: (1280, 720),
  AssetPaths.btnWoodPlank: (360, 96),
  AssetPaths.wantedPosterFrame: (360, 480),
  AssetPaths.pokerCardFrame: (300, 420),
  AssetPaths.pokerCardEvolved: (300, 420),
  AssetPaths.xpRailBar: (512, 48),
  AssetPaths.hpBarFrame: (256, 40),
  AssetPaths.iconGoldCoin: (64, 64),
  AssetPaths.iconSkullKill: (64, 64),
  // Portraits (7 - 1254x1254 curated Western Cartoon cards in new_portraits/)
  AssetPaths.portraitArturoMorgan: (1254, 1254),
  AssetPaths.portraitComisarioLeno: (1254, 1254),
  AssetPaths.portraitTipoSinApodo: (1254, 1254),
  AssetPaths.portraitYangoDesencadenado: (1254, 1254),
  AssetPaths.portraitGringoCamaleon: (1254, 1254),
  AssetPaths.portraitMariachiSolitario: (1254, 1254),
  AssetPaths.portraitJineteCalavera: (1254, 1254),
  // Environment (3)
  AssetPaths.desertSandTile: (256, 256),
  AssetPaths.desertMesaParallax: (1024, 256),
  AssetPaths.desertPropsSheet: (256, 64),
  // Playable Character 8-Directional Spritesheets (7 - 512x512 = 8x8 cells)
  AssetPaths.arturoMorganSheet: (512, 512),
  AssetPaths.comisarioLenoSheet: (512, 512),
  AssetPaths.tipoSinApodoSheet: (512, 512),
  AssetPaths.yangoDesencadenadoSheet: (512, 512),
  AssetPaths.gringoCamaleonSheet: (512, 512),
  AssetPaths.mariachiSolitarioSheet: (512, 512),
  AssetPaths.jineteCalaveraSheet: (512, 512),
  // Enemy & Boss Spritesheets (7)
  AssetPaths.banditSheet: (512, 64),
  AssetPaths.scorpionSheet: (512, 64),
  AssetPaths.skeletonCowboySheet: (512, 64),
  AssetPaths.mutantCactusSheet: (512, 64),
  AssetPaths.vultureSheet: (512, 64),
  AssetPaths.bossSheriffSkullSheet: (768, 96),
  AssetPaths.bossScorpionKingSheet: (768, 96),
  // Weapon, Passive & Evolution Icons (23)
  AssetPaths.iconRevolverAccionSimple: (64, 64),
  AssetPaths.iconLazoGiratorio: (64, 64),
  AssetPaths.iconRifleFrancotirador: (64, 64),
  AssetPaths.iconDobleRevolver: (64, 64),
  AssetPaths.iconLenguetazoRapido: (64, 64),
  AssetPaths.iconEstucheLanzacohetes: (64, 64),
  AssetPaths.iconCadenaDeFuego: (64, 64),
  AssetPaths.iconDinamita: (64, 64),
  AssetPaths.iconBotellaTequila: (64, 64),
  AssetPaths.iconHerraduraSuerte: (64, 64),
  AssetPaths.iconCactusMaceta: (64, 64),
  AssetPaths.iconRelojBolsillo: (64, 64),
  AssetPaths.iconCerillos: (64, 64),
  AssetPaths.iconIman: (64, 64),
  AssetPaths.iconFertilizante: (64, 64),
  AssetPaths.iconBotasEspuelas: (64, 64),
  AssetPaths.iconPlacaHierro: (64, 64),
  AssetPaths.iconWhiskyAnejo: (64, 64),
  AssetPaths.iconBolsaPepitas: (64, 64),
  AssetPaths.iconC4SigloXix: (64, 64),
  AssetPaths.iconCoctelMolotov: (64, 64),
  AssetPaths.iconHerraduraMagnetica: (64, 64),
  AssetPaths.iconCactusGatling: (64, 64),
  // Projectiles, Hazards & Pickups (21)
  AssetPaths.bullet: (32, 32),
  AssetPaths.sniperBullet: (48, 24),
  AssetPaths.rocketWarhead: (48, 24),
  AssetPaths.lassoRing: (128, 128),
  AssetPaths.dynamite: (48, 48),
  AssetPaths.c4Pack: (48, 48),
  AssetPaths.explosionSheet: (384, 96),
  AssetPaths.tequilaBottle: (48, 48),
  AssetPaths.molotovBottle: (48, 48),
  AssetPaths.firePuddleSheet: (256, 64),
  AssetPaths.horseshoe: (48, 48),
  AssetPaths.magnetHorseshoe: (48, 48),
  AssetPaths.cactusTurret: (64, 64),
  AssetPaths.cactusGatling: (64, 64),
  AssetPaths.cactusSpine: (32, 32),
  AssetPaths.venomSnake: (48, 48),
  AssetPaths.xpStarBronze: (32, 32),
  AssetPaths.xpStarSilver: (32, 32),
  AssetPaths.xpStarGold: (32, 32),
  AssetPaths.goldCoinPickup: (32, 32),
  AssetPaths.bossChest: (64, 64),
};

void main() {
  test('All 79 AssetPaths.allImages exist as valid RGBA PNGs with exact dimensions', () {
    final all = AssetPaths.allImages;
    expect(all.length, 79);
    expect(_expectedDimensions.length, 79);
    expect(all.toSet(), _expectedDimensions.keys.toSet());

    for (final relative in all) {
      final diskPath = AssetPaths.flutterPath(relative);
      final file = File(diskPath);
      expect(file.existsSync(), isTrue, reason: 'Missing asset on disk: $diskPath');

      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(64), reason: 'Empty or truncated PNG: $diskPath');

      expect(
        bytes.sublist(0, 8),
        equals(_pngSignature),
        reason: 'Invalid PNG header signature in $diskPath',
      );

      final ihdrTag = String.fromCharCodes(bytes.sublist(12, 16));
      expect(ihdrTag, 'IHDR', reason: 'First chunk must be IHDR in $diskPath');

      final view = ByteData.sublistView(bytes);
      final width = view.getUint32(16);
      final height = view.getUint32(20);
      final bitDepth = view.getUint8(24);
      final colorType = view.getUint8(25);

      final expected = _expectedDimensions[relative]!;
      expect(
        (width, height),
        equals(expected),
        reason: 'Unexpected dimensions for $diskPath',
      );
      expect(bitDepth, 8, reason: 'Expected 8-bit depth for $diskPath');
      if (relative.startsWith('ui/portraits/new_portraits/')) {
        expect(
          colorType,
          anyOf(2, 6),
          reason: 'Expected PNG colorType=2 (RGB) or 6 (RGBA) for $diskPath',
        );
      } else {
        expect(
          colorType,
          6,
          reason:
              'Expected PNG colorType=6 (Truecolor RGBA with alpha) for $diskPath',
        );
      }
    }
  });
}
