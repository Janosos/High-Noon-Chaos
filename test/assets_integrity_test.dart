import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/assets/asset_paths.dart';

const List<int> _pngSignature = <int>[137, 80, 78, 71, 13, 10, 26, 10];

const Map<String, (int, int)> _expectedDimensions = <String, (int, int)>{
  // UI (10)
  AssetPaths.logoHighNoonChaos: (800, 300),
  AssetPaths.menuDesertBg: (1280, 720),
  AssetPaths.btnWoodPlank: (360, 96),
  AssetPaths.wantedPosterFrame: (360, 480),
  AssetPaths.pokerCardFrame: (300, 420),
  AssetPaths.pokerCardEvolved: (300, 420),
  AssetPaths.xpRailBar: (512, 48),
  AssetPaths.hpBarFrame: (256, 40),
  AssetPaths.iconGoldCoin: (64, 64),
  AssetPaths.iconSkullKill: (64, 64),
  // Portraits (7 - 512x512 scenic Western Cartoon RGBA cards)
  AssetPaths.portraitArturoMorgan: (512, 512),
  AssetPaths.portraitComisarioLeno: (512, 512),
  AssetPaths.portraitTipoSinApodo: (512, 512),
  AssetPaths.portraitYangoDesencadenado: (512, 512),
  AssetPaths.portraitGringoCamaleon: (512, 512),
  AssetPaths.portraitMariachiSolitario: (512, 512),
  AssetPaths.portraitJineteCalavera: (512, 512),
  // Environment (3)
  AssetPaths.desertSandTile: (256, 256),
  AssetPaths.desertMesaParallax: (1024, 256),
  AssetPaths.desertPropsSheet: (256, 64),
  // Playable Character Spritesheets (3)
  AssetPaths.arturoMorganSheet: (512, 64),
  AssetPaths.comisarioLenoSheet: (512, 64),
  AssetPaths.tipoSinApodoSheet: (512, 64),
  // Enemy & Boss Spritesheets (7)
  AssetPaths.banditSheet: (512, 64),
  AssetPaths.scorpionSheet: (512, 64),
  AssetPaths.skeletonCowboySheet: (512, 64),
  AssetPaths.mutantCactusSheet: (512, 64),
  AssetPaths.vultureSheet: (512, 64),
  AssetPaths.bossSheriffSkullSheet: (768, 96),
  AssetPaths.bossScorpionKingSheet: (768, 96),
  // Weapon, Passive & Evolution Icons (19)
  AssetPaths.iconRevolverAccionSimple: (64, 64),
  AssetPaths.iconLazoGiratorio: (64, 64),
  AssetPaths.iconRifleFrancotirador: (64, 64),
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
  // Projectiles, Hazards & Pickups (20)
  AssetPaths.bullet: (32, 32),
  AssetPaths.sniperBullet: (48, 24),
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
  test('All 69 AssetPaths.allImages exist as valid RGBA PNGs with exact dimensions', () {
    final all = AssetPaths.allImages;
    expect(all.length, 69);
    expect(_expectedDimensions.length, 69);
    expect(all.toSet(), _expectedDimensions.keys.toSet());

    for (final relative in all) {
      final diskPath = AssetPaths.flutterPath(relative);
      final file = File(diskPath);
      expect(file.existsSync(), isTrue, reason: 'Missing asset on disk: $diskPath');

      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(64), reason: 'Empty or truncated PNG: $diskPath');

      // Validate 8-byte PNG signature
      expect(
        bytes.sublist(0, 8),
        equals(_pngSignature),
        reason: 'Invalid PNG header signature in $diskPath',
      );

      // Parse IHDR chunk (offset 12..16 == "IHDR", 16..20 width, 20..24 height, 24 bitDepth, 25 colorType)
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
      expect(
        colorType,
        6,
        reason: 'Expected PNG colorType=6 (Truecolor RGBA with alpha) for $diskPath',
      );
    }
  });
}
