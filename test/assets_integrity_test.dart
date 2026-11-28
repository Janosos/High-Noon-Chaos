import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/assets/asset_paths.dart';

const List<int> _pngSignature = <int>[137, 80, 78, 71, 13, 10, 26, 10];

const Set<String> _curatedClassicPortraits = <String>{
  AssetPaths.portraitArturoMorgan,
  AssetPaths.portraitComisarioLeno,
  AssetPaths.portraitTipoSinApodo,
  AssetPaths.portraitYangoDesencadenado,
  AssetPaths.portraitGringoCamaleon,
  AssetPaths.portraitMariachiSolitario,
  AssetPaths.portraitJineteCalavera,
};

const Map<String, (int, int)> _expectedDimensions = <String, (int, int)>{
  // UI, Vintage Slot Machine & Rarity Poster Frames (19)
  AssetPaths.logoHighNoonChaos: (800, 300),
  AssetPaths.creatorAvatar: (512, 512),
  AssetPaths.menuDesertBg: (1280, 720),
  AssetPaths.btnWoodPlank: (360, 96),
  AssetPaths.wantedPosterFrame: (360, 480),
  AssetPaths.wantedFrameCommon: (360, 480),
  AssetPaths.wantedFrameRare: (360, 480),
  AssetPaths.wantedFrameEpic: (360, 480),
  AssetPaths.wantedFrameLegendary: (360, 480),
  AssetPaths.slotMachineCabinet: (640, 560),
  AssetPaths.slotLeverBall: (96, 256),
  AssetPaths.slotReelsSheet: (320, 64),
  AssetPaths.iconCasinoToken: (64, 64),
  AssetPaths.pokerCardFrame: (300, 420),
  AssetPaths.pokerCardEvolved: (300, 420),
  AssetPaths.xpRailBar: (512, 48),
  AssetPaths.hpBarFrame: (256, 40),
  AssetPaths.iconGoldCoin: (64, 64),
  AssetPaths.iconSkullKill: (64, 64),

  // Classic 7 Curated Portraits (1254x1254)
  AssetPaths.portraitArturoMorgan: (1254, 1254),
  AssetPaths.portraitComisarioLeno: (1254, 1254),
  AssetPaths.portraitTipoSinApodo: (1254, 1254),
  AssetPaths.portraitYangoDesencadenado: (1254, 1254),
  AssetPaths.portraitGringoCamaleon: (1254, 1254),
  AssetPaths.portraitMariachiSolitario: (1254, 1254),
  AssetPaths.portraitJineteCalavera: (1254, 1254),

  // Expansion 22 Curated Portraits (1254x1254 in new_character_portraits/)
  AssetPaths.portraitJuanMarston: (1254, 1254),
  AssetPaths.portraitVaqueritaYodel: (1254, 1254),
  AssetPaths.portraitSamBigotes: (1254, 1254),
  AssetPaths.portraitCormanoRosa: (1254, 1254),
  AssetPaths.portraitPoltGalan: (1254, 1254),
  AssetPaths.portraitSaraFuria: (1254, 1254),
  AssetPaths.portraitLucasSuertudo: (1254, 1254),
  AssetPaths.portraitJessieMediodia: (1254, 1254),
  AssetPaths.portraitChupacabras: (1254, 1254),
  AssetPaths.portraitDonPlanes: (1254, 1254),
  AssetPaths.portraitBusterCantante: (1254, 1254),
  AssetPaths.portraitVaqueroAntifaz: (1254, 1254),
  AssetPaths.portraitGalloTuerto: (1254, 1254),
  AssetPaths.portraitElZorrillo: (1254, 1254),
  AssetPaths.portraitMartinFuturo: (1254, 1254),
  AssetPaths.portraitFierroNegro: (1254, 1254),
  AssetPaths.portraitDocFeriado: (1254, 1254),
  AssetPaths.portraitCaballoEntero: (1254, 1254),
  AssetPaths.portraitTifonRojo: (1254, 1254),
  AssetPaths.portraitBotasAcero: (1254, 1254),
  AssetPaths.portraitEspikeEspacial: (1254, 1254),
  AssetPaths.portraitDonCentauro: (1254, 1254),

  // Environment (3)
  AssetPaths.desertSandTile: (256, 256),
  AssetPaths.desertMesaParallax: (1024, 256),
  AssetPaths.desertPropsSheet: (256, 64),

  // Playable Character 8-Directional Spritesheets (29 - 512x512 = 8x8 cells)
  AssetPaths.arturoMorganSheet: (512, 512),
  AssetPaths.comisarioLenoSheet: (512, 512),
  AssetPaths.tipoSinApodoSheet: (512, 512),
  AssetPaths.yangoDesencadenadoSheet: (512, 512),
  AssetPaths.gringoCamaleonSheet: (512, 512),
  AssetPaths.mariachiSolitarioSheet: (512, 512),
  AssetPaths.jineteCalaveraSheet: (512, 512),
  AssetPaths.juanMarstonSheet: (512, 512),
  AssetPaths.vaqueritaYodelSheet: (512, 512),
  AssetPaths.samBigotesSheet: (512, 512),
  AssetPaths.cormanoRosaSheet: (512, 512),
  AssetPaths.poltGalanSheet: (512, 512),
  AssetPaths.saraFuriaSheet: (512, 512),
  AssetPaths.lucasSuertudoSheet: (512, 512),
  AssetPaths.jessieMediodiaSheet: (512, 512),
  AssetPaths.chupacabrasSheet: (512, 512),
  AssetPaths.donPlanesSheet: (512, 512),
  AssetPaths.busterCantanteSheet: (512, 512),
  AssetPaths.vaqueroAntifazSheet: (512, 512),
  AssetPaths.galloTuertoSheet: (512, 512),
  AssetPaths.elZorrilloSheet: (512, 512),
  AssetPaths.martinFuturoSheet: (512, 512),
  AssetPaths.fierroNegroSheet: (512, 512),
  AssetPaths.docFeriadoSheet: (512, 512),
  AssetPaths.caballoEnteroSheet: (512, 512),
  AssetPaths.tifonRojoSheet: (512, 512),
  AssetPaths.botasAceroSheet: (512, 512),
  AssetPaths.espikeEspacialSheet: (512, 512),
  AssetPaths.donCentauroSheet: (512, 512),

  // Enemy & Boss Spritesheets (7)
  AssetPaths.banditSheet: (512, 64),
  AssetPaths.scorpionSheet: (512, 64),
  AssetPaths.skeletonCowboySheet: (512, 64),
  AssetPaths.mutantCactusSheet: (512, 64),
  AssetPaths.vultureSheet: (512, 64),
  AssetPaths.bossSheriffSkullSheet: (768, 96),
  AssetPaths.bossScorpionKingSheet: (768, 96),

  // Weapon, Passive & Evolution Icons (45 - 64x64)
  AssetPaths.iconRevolverAccionSimple: (64, 64),
  AssetPaths.iconLazoGiratorio: (64, 64),
  AssetPaths.iconRifleFrancotirador: (64, 64),
  AssetPaths.iconDobleRevolver: (64, 64),
  AssetPaths.iconLenguetazoRapido: (64, 64),
  AssetPaths.iconEstucheLanzacohetes: (64, 64),
  AssetPaths.iconCadenaDeFuego: (64, 64),
  AssetPaths.iconEscopetaRecortada: (64, 64),
  AssetPaths.iconGritoYodel: (64, 64),
  AssetPaths.iconDoblesPistolasRetroceso: (64, 64),
  AssetPaths.iconEscopetaAbanico: (64, 64),
  AssetPaths.iconRafagaSeisBalas: (64, 64),
  AssetPaths.iconRifleRepeticion: (64, 64),
  AssetPaths.iconDisparoRelampago: (64, 64),
  AssetPaths.iconGranadaCegadora: (64, 64),
  AssetPaths.iconGarrasMordidas: (64, 64),
  AssetPaths.iconBolsasDineroExplosivas: (64, 64),
  AssetPaths.iconBanjoRevolverEspejo: (64, 64),
  AssetPaths.iconBalasDePlata: (64, 64),
  AssetPaths.iconWinchesterGiratorio: (64, 64),
  AssetPaths.iconEspadaYLatigo: (64, 64),
  AssetPaths.iconPatinetaFlotante: (64, 64),
  AssetPaths.iconMonedaDeRebote: (64, 64),
  AssetPaths.iconDobleDerringer: (64, 64),
  AssetPaths.iconPistolaFantasma: (64, 64),
  AssetPaths.iconRevolverColosal: (64, 64),
  AssetPaths.iconCanonBrazoCyborg: (64, 64),
  AssetPaths.iconPistolaGalacticaPatada: (64, 64),
  AssetPaths.iconDobleCarrilleraCarabina: (64, 64),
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

  // Projectiles, Hazards, Pickups & Summons (30 = 21 classic + 9 expansion)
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
  AssetPaths.shotgunPellet: (24, 24),
  AssetPaths.silverBullet: (36, 20),
  AssetPaths.ghostBullet: (36, 24),
  AssetPaths.plasmaBolt: (40, 24),
  AssetPaths.flashbangGrenade: (40, 40),
  AssetPaths.moneyBagBomb: (48, 48),
  AssetPaths.trickCoin: (32, 32),
  AssetPaths.hoverboardDisc: (64, 36),
  AssetPaths.stampedeHorse: (80, 64),
};

void main() {
  test('All 162 AssetPaths.allImages exist as valid RGBA PNGs with exact dimensions', () {
    final all = AssetPaths.allImages;
    expect(all.length, 162);
    expect(_expectedDimensions.length, 162);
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
      if (_curatedClassicPortraits.contains(relative) ||
          relative.startsWith('ui/portraits/new_character_portraits/')) {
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
