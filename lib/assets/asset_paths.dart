import 'package:flame/cache.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Typed registry of all game assets (JSON catalogs, UI, portraits,
/// environment tiles, 8-directional character sheets, enemy sheets, weapon
/// icons, and projectiles/pickups).
abstract final class AssetPaths {
  /// Default prefix configured on `Flame.images`.
  static const String flameImagesPrefix = 'assets/images/';

  /// Normalizes any image constant or relative path for `Flame.images`
  /// (strips leading `'assets/images/'` if present).
  static String flamePath(String path) {
    final normalized = path.replaceAll('\\', '/');
    if (normalized.startsWith(flameImagesPrefix)) {
      return normalized.substring(flameImagesPrefix.length);
    }
    return normalized;
  }

  /// Normalizes any image constant or relative path for Flutter `Image.asset()`
  /// (ensures leading `'assets/images/'` prefix).
  static String flutterPath(String path) {
    final normalized = path.replaceAll('\\', '/');
    if (normalized.startsWith('assets/')) {
      return normalized;
    }
    return '$flameImagesPrefix$normalized';
  }

  // ---------------------------------------------------------------------------
  // Data Catalogs (rootBundle paths)
  // ---------------------------------------------------------------------------
  static const String charactersJson = 'assets/data/characters.json';
  static const String weaponsEvolutionsJson =
      'assets/data/weapons_evolutions.json';

  // ---------------------------------------------------------------------------
  // Spritesheet Frame Conventions
  // ---------------------------------------------------------------------------
  /// Standard character & regular enemy frame size (`64x64` px).
  static const double standardFrameSize = 64.0;

  /// Boss spritesheet frame size (`96x96` px).
  static const double bossFrameSize = 96.0;

  /// Total horizontal frames per row in character & enemy sheets (0..3 idle, 4..7 walk).
  static const int sheetTotalFrames = 8;
  static const int idleStartFrame = 0;
  static const int idleFrameCount = 4;
  static const int walkStartFrame = 4;
  static const int walkFrameCount = 4;

  /// Total directional rows in playable character sheets (`512x512` = 8 dirs x 8 frames).
  /// Row 0: down, 1: downRight, 2: right, 3: upRight, 4: up, 5: upLeft, 6: left, 7: downLeft.
  static const int characterDirectionRows = 8;

  /// Environment props sheet (`256x64` = 4 horizontal cells of `64x64`).
  static const double desertPropFrameSize = 64.0;
  static const int desertPropsCount = 4;

  /// Explosion VFX spritesheet (`384x96` = 4 horizontal frames of `96x96`).
  static const double explosionFrameSize = 96.0;
  static const int explosionFrameCount = 4;

  /// Fire puddle hazard spritesheet (`256x64` = 4 horizontal frames of `64x64`).
  static const double firePuddleFrameSize = 64.0;
  static const int firePuddleFrameCount = 4;

  // ---------------------------------------------------------------------------
  // UI Assets (assets/images/ui/)
  // ---------------------------------------------------------------------------
  static const String logoHighNoonChaos = 'ui/logo_high_noon_chaos.png';
  static const String creatorAvatar = 'ui/creator_janosos.png';
  static const String menuDesertBg = 'ui/menu_desert_bg.png';
  static const String btnWoodPlank = 'ui/btn_wood_plank.png';
  static const String wantedPosterFrame = 'ui/wanted_poster_frame.png';
  static const String pokerCardFrame = 'ui/poker_card_frame.png';
  static const String pokerCardEvolved = 'ui/poker_card_evolved.png';
  static const String xpRailBar = 'ui/xp_rail_bar.png';
  static const String hpBarFrame = 'ui/hp_bar_frame.png';
  static const String iconGoldCoin = 'ui/icon_gold_coin.png';
  static const String iconSkullKill = 'ui/icon_skull_kill.png';

  // ---------------------------------------------------------------------------
  // Character Portraits (assets/images/ui/portraits/new_portraits/ - 1254x1254)
  // ---------------------------------------------------------------------------
  static const String portraitArturoMorgan =
      'ui/portraits/new_portraits/arturo.png';
  static const String portraitComisarioLeno =
      'ui/portraits/new_portraits/comisario.png';
  static const String portraitTipoSinApodo =
      'ui/portraits/new_portraits/tiposinapodo.png';
  static const String portraitYangoDesencadenado =
      'ui/portraits/new_portraits/yango.png';
  static const String portraitGringoCamaleon =
      'ui/portraits/new_portraits/gringo.png';
  static const String portraitMariachiSolitario =
      'ui/portraits/new_portraits/mariachi.png';
  static const String portraitJineteCalavera =
      'ui/portraits/new_portraits/jinete.png';

  /// Resolves the portrait relative path for any character ID.
  static String portraitForCharacter(String characterId) {
    switch (characterId) {
      case 'arturo_morgan':
        return portraitArturoMorgan;
      case 'comisario_leno':
        return portraitComisarioLeno;
      case 'tipo_sin_apodo':
        return portraitTipoSinApodo;
      case 'yango':
      case 'yango_desencadenado':
        return portraitYangoDesencadenado;
      case 'gringo_camaleon':
        return portraitGringoCamaleon;
      case 'mariachi_solitario':
        return portraitMariachiSolitario;
      case 'jinete_calavera':
        return portraitJineteCalavera;
      default:
        return 'ui/portraits/new_portraits/$characterId.png';
    }
  }

  // ---------------------------------------------------------------------------
  // Environment Assets (assets/images/environment/)
  // ---------------------------------------------------------------------------
  static const String desertSandTile = 'environment/desert_sand_tile.png';
  static const String desertMesaParallax =
      'environment/desert_mesa_parallax.png';
  static const String desertPropsSheet = 'environment/desert_props_sheet.png';

  // ---------------------------------------------------------------------------
  // Playable Character Spritesheets (assets/images/characters/ - 512x512 8-dir)
  // ---------------------------------------------------------------------------
  static const String arturoMorganSheet = 'characters/arturo_morgan_sheet.png';
  static const String comisarioLenoSheet =
      'characters/comisario_leno_sheet.png';
  static const String tipoSinApodoSheet = 'characters/tipo_sin_apodo_sheet.png';
  static const String yangoDesencadenadoSheet =
      'characters/yango_desencadenado_sheet.png';
  static const String gringoCamaleonSheet =
      'characters/gringo_camaleon_sheet.png';
  static const String mariachiSolitarioSheet =
      'characters/mariachi_solitario_sheet.png';
  static const String jineteCalaveraSheet =
      'characters/jinete_calavera_sheet.png';

  /// Resolves the 8-directional gameplay spritesheet for any playable character ID.
  static String sheetForCharacter(String characterId) {
    switch (characterId) {
      case 'arturo_morgan':
        return arturoMorganSheet;
      case 'comisario_leno':
        return comisarioLenoSheet;
      case 'tipo_sin_apodo':
        return tipoSinApodoSheet;
      case 'yango':
      case 'yango_desencadenado':
        return yangoDesencadenadoSheet;
      case 'gringo_camaleon':
        return gringoCamaleonSheet;
      case 'mariachi_solitario':
        return mariachiSolitarioSheet;
      case 'jinete_calavera':
        return jineteCalaveraSheet;
      default:
        return arturoMorganSheet;
    }
  }

  // ---------------------------------------------------------------------------
  // Enemy & Boss Spritesheets (assets/images/enemies/)
  // Regular: 8x 64x64 | Bosses: 8x 96x96
  // ---------------------------------------------------------------------------
  static const String banditSheet = 'enemies/bandit_sheet.png';
  static const String scorpionSheet = 'enemies/scorpion_sheet.png';
  static const String skeletonCowboySheet = 'enemies/skeleton_cowboy_sheet.png';
  static const String mutantCactusSheet = 'enemies/mutant_cactus_sheet.png';
  static const String vultureSheet = 'enemies/vulture_sheet.png';
  static const String bossSheriffSkullSheet =
      'enemies/boss_sheriff_skull_sheet.png';
  static const String bossScorpionKingSheet =
      'enemies/boss_scorpion_king_sheet.png';

  // ---------------------------------------------------------------------------
  // Weapon, Passive & Evolution Icons (assets/images/weapons/icons/ - 64x64)
  // ---------------------------------------------------------------------------
  // Starter weapons (7)
  static const String iconRevolverAccionSimple =
      'weapons/icons/revolver_accion_simple.png';
  static const String iconLazoGiratorio = 'weapons/icons/lazo_giratorio.png';
  static const String iconRifleFrancotirador =
      'weapons/icons/rifle_francotirador.png';
  static const String iconDobleRevolver = 'weapons/icons/doble_revolver.png';
  static const String iconLenguetazoRapido =
      'weapons/icons/lenguetazo_rapido.png';
  static const String iconEstucheLanzacohetes =
      'weapons/icons/estuche_lanzacohetes.png';
  static const String iconCadenaDeFuego = 'weapons/icons/cadena_de_fuego.png';

  // Base combinable weapons (4)
  static const String iconDinamita = 'weapons/icons/dinamita.png';
  static const String iconBotellaTequila = 'weapons/icons/botella_tequila.png';
  static const String iconHerraduraSuerte =
      'weapons/icons/herradura_suerte.png';
  static const String iconCactusMaceta = 'weapons/icons/cactus_maceta.png';

  // Passives (8)
  static const String iconRelojBolsillo = 'weapons/icons/reloj_bolsillo.png';
  static const String iconCerillos = 'weapons/icons/cerillos.png';
  static const String iconIman = 'weapons/icons/iman.png';
  static const String iconFertilizante = 'weapons/icons/fertilizante.png';
  static const String iconBotasEspuelas = 'weapons/icons/botas_espuelas.png';
  static const String iconPlacaHierro = 'weapons/icons/placa_hierro.png';
  static const String iconWhiskyAnejo = 'weapons/icons/whisky_anejo.png';
  static const String iconBolsaPepitas = 'weapons/icons/bolsa_pepitas.png';

  // Evolved weapons (4)
  static const String iconC4SigloXix = 'weapons/icons/c4_siglo_xix.png';
  static const String iconCoctelMolotov = 'weapons/icons/coctel_molotov.png';
  static const String iconHerraduraMagnetica =
      'weapons/icons/herradura_magnetica.png';
  static const String iconCactusGatling = 'weapons/icons/cactus_gatling.png';

  /// Resolves the 64x64 icon path (`weapons/icons/<id>.png`) for any item ID.
  static String weaponOrPassiveIcon(String itemId) =>
      'weapons/icons/$itemId.png';

  // ---------------------------------------------------------------------------
  // Projectiles, Hazards & Pickups (assets/images/weapons/projectiles/)
  // ---------------------------------------------------------------------------
  static const String bullet = 'weapons/projectiles/bullet.png';
  static const String sniperBullet = 'weapons/projectiles/sniper_bullet.png';
  static const String rocketWarhead = 'weapons/projectiles/rocket_warhead.png';
  static const String lassoRing = 'weapons/projectiles/lasso_ring.png';
  static const String dynamite = 'weapons/projectiles/dynamite.png';
  static const String c4Pack = 'weapons/projectiles/c4_pack.png';
  static const String explosionSheet =
      'weapons/projectiles/explosion_sheet.png';
  static const String tequilaBottle = 'weapons/projectiles/tequila_bottle.png';
  static const String molotovBottle = 'weapons/projectiles/molotov_bottle.png';
  static const String firePuddleSheet =
      'weapons/projectiles/fire_puddle_sheet.png';
  static const String horseshoe = 'weapons/projectiles/horseshoe.png';
  static const String magnetHorseshoe =
      'weapons/projectiles/magnet_horseshoe.png';
  static const String cactusTurret = 'weapons/projectiles/cactus_turret.png';
  static const String cactusGatling = 'weapons/projectiles/cactus_gatling.png';
  static const String cactusSpine = 'weapons/projectiles/cactus_spine.png';
  static const String venomSnake = 'weapons/projectiles/venom_snake.png';
  static const String xpStarBronze = 'weapons/projectiles/xp_star_bronze.png';
  static const String xpStarSilver = 'weapons/projectiles/xp_star_silver.png';
  static const String xpStarGold = 'weapons/projectiles/xp_star_gold.png';
  static const String goldCoinPickup =
      'weapons/projectiles/gold_coin_pickup.png';
  static const String bossChest = 'weapons/projectiles/boss_chest.png';

  /// Complete manifest of Flame-loaded gameplay images (environment, actors,
  /// projectiles, hazards, pickups).
  static const List<String> gameplayFlameImages = <String>[
    desertSandTile,
    desertMesaParallax,
    desertPropsSheet,
    arturoMorganSheet,
    comisarioLenoSheet,
    tipoSinApodoSheet,
    yangoDesencadenadoSheet,
    gringoCamaleonSheet,
    mariachiSolitarioSheet,
    jineteCalaveraSheet,
    banditSheet,
    scorpionSheet,
    skeletonCowboySheet,
    mutantCactusSheet,
    vultureSheet,
    bossSheriffSkullSheet,
    bossScorpionKingSheet,
    bullet,
    sniperBullet,
    rocketWarhead,
    lassoRing,
    dynamite,
    c4Pack,
    explosionSheet,
    tequilaBottle,
    molotovBottle,
    firePuddleSheet,
    horseshoe,
    magnetHorseshoe,
    cactusTurret,
    cactusGatling,
    cactusSpine,
    venomSnake,
    xpStarBronze,
    xpStarSilver,
    xpStarGold,
    goldCoinPickup,
    bossChest,
  ];

  /// Complete manifest of UI & icon assets across the entire game.
  static const List<String> uiAndIconImages = <String>[
    logoHighNoonChaos,
    creatorAvatar,
    menuDesertBg,
    btnWoodPlank,
    wantedPosterFrame,
    pokerCardFrame,
    pokerCardEvolved,
    xpRailBar,
    hpBarFrame,
    iconGoldCoin,
    iconSkullKill,
    portraitArturoMorgan,
    portraitComisarioLeno,
    portraitTipoSinApodo,
    portraitYangoDesencadenado,
    portraitGringoCamaleon,
    portraitMariachiSolitario,
    portraitJineteCalavera,
    iconRevolverAccionSimple,
    iconLazoGiratorio,
    iconRifleFrancotirador,
    iconDobleRevolver,
    iconLenguetazoRapido,
    iconEstucheLanzacohetes,
    iconCadenaDeFuego,
    iconDinamita,
    iconBotellaTequila,
    iconHerraduraSuerte,
    iconCactusMaceta,
    iconRelojBolsillo,
    iconCerillos,
    iconIman,
    iconFertilizante,
    iconBotasEspuelas,
    iconPlacaHierro,
    iconWhiskyAnejo,
    iconBolsaPepitas,
    iconC4SigloXix,
    iconCoctelMolotov,
    iconHerraduraMagnetica,
    iconCactusGatling,
  ];

  /// All 79 expected image assets in Flame-relative format.
  static List<String> get allImages => <String>[
    ...gameplayFlameImages,
    ...uiAndIconImages,
  ];

  /// Preloads all available gameplay images into [images] (`game.images`),
  /// tolerating missing PNGs gracefully and reporting incremental progress.
  static Future<int> preloadAvailableFlameImages(
    Images images, {
    AssetBundle? bundle,
    void Function(int loadedCount, int totalCount)? onProgress,
  }) async {
    final assetBundle = bundle ?? rootBundle;
    final total = gameplayFlameImages.length;
    var completed = 0;
    var succeeded = 0;

    for (final relative in gameplayFlameImages) {
      final flameKey = flamePath(relative);
      if (images.containsKey(flameKey)) {
        succeeded += 1;
      } else {
        final fullKey = flutterPath(relative);
        try {
          await assetBundle.load(fullKey);
          await images.load(flameKey);
          succeeded += 1;
        } catch (_) {
          debugPrint('[AssetPaths] Skipping not-yet-generated asset: $fullKey');
        }
      }
      completed += 1;
      onProgress?.call(completed, total);
    }
    return succeeded;
  }
}
