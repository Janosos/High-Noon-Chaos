import 'package:flame/cache.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Typed registry of all game assets (JSON catalogs, UI, Slot Machine, Rarity
/// Wanted frames, 29 character portraits, environment tiles, 29 8-directional
/// character sheets, enemy sheets, 29 starter + base/evolved weapon icons, and
/// pooled projectiles/pickups).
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
  // Data Catalogs & Music (rootBundle paths)
  // ---------------------------------------------------------------------------
  static const String charactersJson = 'assets/data/characters.json';
  static const String weaponsEvolutionsJson =
      'assets/data/weapons_evolutions.json';
  static const String menuBackgroundMusic = 'assets/music/background.m4a';

  // ---------------------------------------------------------------------------
  // Spritesheet Frame Conventions
  // ---------------------------------------------------------------------------
  static const double standardFrameSize = 64.0;
  static const double bossFrameSize = 96.0;
  static const int sheetTotalFrames = 8;
  static const int idleStartFrame = 0;
  static const int idleFrameCount = 4;
  static const int walkStartFrame = 4;
  static const int walkFrameCount = 4;
  static const int characterDirectionRows = 8;
  static const double desertPropFrameSize = 64.0;
  static const int desertPropsCount = 4;
  static const double explosionFrameSize = 96.0;
  static const int explosionFrameCount = 4;
  static const double firePuddleFrameSize = 64.0;
  static const int firePuddleFrameCount = 4;

  /// Slot machine reels spritesheet (`320x64` = 5 symbols of `64x64`:
  /// 0: Sheriff Star, 1: Horseshoe, 2: Cowboy Hat, 3: Skull, 4: Diamond).
  static const double slotReelSymbolSize = 64.0;
  static const int slotReelSymbolCount = 5;

  // ---------------------------------------------------------------------------
  // UI, Vintage Slot Machine & Rarity Poster Frames (assets/images/ui/)
  // ---------------------------------------------------------------------------
  static const String logoHighNoonChaos = 'ui/logo_high_noon_chaos.png';
  static const String creatorAvatar = 'ui/creator_janosos.png';
  static const String menuDesertBg = 'ui/menu_desert_bg.png';
  static const String btnWoodPlank = 'ui/btn_wood_plank.png';
  static const String wantedPosterFrame = 'ui/wanted_poster_frame.png';
  static const String wantedFrameCommon = 'ui/wanted_frame_common.png';
  static const String wantedFrameRare = 'ui/wanted_frame_rare.png';
  static const String wantedFrameEpic = 'ui/wanted_frame_epic.png';
  static const String wantedFrameLegendary = 'ui/wanted_frame_legendary.png';
  static const String slotMachineCabinet = 'ui/slot_machine_cabinet.png';
  static const String slotLeverBall = 'ui/slot_lever_ball.png';
  static const String slotReelsSheet = 'ui/slot_reels_sheet.png';
  static const String iconCasinoToken = 'ui/icon_casino_token.png';
  static const String pokerCardFrame = 'ui/poker_card_frame.png';
  static const String pokerCardEvolved = 'ui/poker_card_evolved.png';
  static const String xpRailBar = 'ui/xp_rail_bar.png';
  static const String hpBarFrame = 'ui/hp_bar_frame.png';
  static const String iconGoldCoin = 'ui/icon_gold_coin.png';
  static const String iconSkullKill = 'ui/icon_skull_kill.png';

  // ---------------------------------------------------------------------------
  // Character Portraits (assets/images/ui/portraits/new_portraits/)
  // ---------------------------------------------------------------------------
  // Classic 7 (1254x1254)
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

  // Expansion 22 Curated Portraits (1254x1254 in new_character_portraits/)
  static const String portraitJuanMarston =
      'ui/portraits/new_character_portraits/marston.png';
  static const String portraitVaqueritaYodel =
      'ui/portraits/new_character_portraits/La Vaquerita Yodel.png';
  static const String portraitSamBigotes =
      'ui/portraits/new_character_portraits/sam bigotes.png';
  static const String portraitCormanoRosa =
      'ui/portraits/new_character_portraits/cormano.png';
  static const String portraitPoltGalan =
      'ui/portraits/new_character_portraits/Polt.png';
  static const String portraitSaraFuria =
      'ui/portraits/new_character_portraits/sara furia.png';
  static const String portraitLucasSuertudo =
      'ui/portraits/new_character_portraits/Lucas.png';
  static const String portraitJessieMediodia =
      'ui/portraits/new_character_portraits/jessie mediodia.png';
  static const String portraitChupacabras =
      'ui/portraits/new_character_portraits/Chupacabras.png';
  static const String portraitDonPlanes =
      'ui/portraits/new_character_portraits/don planes.png';
  static const String portraitBusterCantante =
      'ui/portraits/new_character_portraits/buster.png';
  static const String portraitVaqueroAntifaz =
      'ui/portraits/new_character_portraits/el vaquero antifaz.png';
  static const String portraitGalloTuerto =
      'ui/portraits/new_character_portraits/gallo tuerto.png';
  static const String portraitElZorrillo =
      'ui/portraits/new_character_portraits/zorrillo.png';
  static const String portraitMartinFuturo =
      'ui/portraits/new_character_portraits/martin del futuro.png';
  static const String portraitFierroNegro =
      'ui/portraits/new_character_portraits/fierro negro.png';
  static const String portraitDocFeriado =
      'ui/portraits/new_character_portraits/doc feriado.png';
  static const String portraitCaballoEntero =
      'ui/portraits/new_character_portraits/caballo entero.png';
  static const String portraitTifonRojo =
      'ui/portraits/new_character_portraits/tifon rojo.png';
  static const String portraitBotasAcero =
      'ui/portraits/new_character_portraits/Botas de acero.png';
  static const String portraitEspikeEspacial =
      'ui/portraits/new_character_portraits/espike el espacial.png';
  static const String portraitDonCentauro =
      'ui/portraits/new_character_portraits/Don centauro.png';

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
      case 'juan_marston':
        return portraitJuanMarston;
      case 'vaquerita_yodel':
        return portraitVaqueritaYodel;
      case 'sam_bigotes':
        return portraitSamBigotes;
      case 'cormano_rosa':
        return portraitCormanoRosa;
      case 'polt_galan':
        return portraitPoltGalan;
      case 'sara_furia':
        return portraitSaraFuria;
      case 'lucas_suertudo':
        return portraitLucasSuertudo;
      case 'jessie_mediodia':
        return portraitJessieMediodia;
      case 'chupacabras':
        return portraitChupacabras;
      case 'don_planes':
        return portraitDonPlanes;
      case 'buster_cantante':
        return portraitBusterCantante;
      case 'vaquero_antifaz':
        return portraitVaqueroAntifaz;
      case 'gallo_tuerto':
        return portraitGalloTuerto;
      case 'el_zorrillo':
        return portraitElZorrillo;
      case 'martin_futuro':
        return portraitMartinFuturo;
      case 'fierro_negro':
        return portraitFierroNegro;
      case 'doc_feriado':
        return portraitDocFeriado;
      case 'caballo_entero':
        return portraitCaballoEntero;
      case 'tifon_rojo':
        return portraitTifonRojo;
      case 'botas_acero':
        return portraitBotasAcero;
      case 'espike_espacial':
        return portraitEspikeEspacial;
      case 'don_centauro':
        return portraitDonCentauro;
      default:
        return portraitArturoMorgan;
    }
  }

  /// Resolves the rarity-themed Wanted Poster frame asset.
  static String wantedFrameForRarity(String rarityKey) {
    switch (rarityKey) {
      case 'legendary':
        return wantedFrameLegendary;
      case 'epic':
        return wantedFrameEpic;
      case 'rare':
        return wantedFrameRare;
      case 'common':
      default:
        return wantedFrameCommon;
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

  // Expansion 22 (512x512 8-dir)
  static const String juanMarstonSheet = 'characters/juan_marston_sheet.png';
  static const String vaqueritaYodelSheet =
      'characters/vaquerita_yodel_sheet.png';
  static const String samBigotesSheet = 'characters/sam_bigotes_sheet.png';
  static const String cormanoRosaSheet = 'characters/cormano_rosa_sheet.png';
  static const String poltGalanSheet = 'characters/polt_galan_sheet.png';
  static const String saraFuriaSheet = 'characters/sara_furia_sheet.png';
  static const String lucasSuertudoSheet =
      'characters/lucas_suertudo_sheet.png';
  static const String jessieMediodiaSheet =
      'characters/jessie_mediodia_sheet.png';
  static const String chupacabrasSheet = 'characters/chupacabras_sheet.png';
  static const String donPlanesSheet = 'characters/don_planes_sheet.png';
  static const String busterCantanteSheet =
      'characters/buster_cantante_sheet.png';
  static const String vaqueroAntifazSheet =
      'characters/vaquero_antifaz_sheet.png';
  static const String galloTuertoSheet = 'characters/gallo_tuerto_sheet.png';
  static const String elZorrilloSheet = 'characters/el_zorrillo_sheet.png';
  static const String martinFuturoSheet = 'characters/martin_futuro_sheet.png';
  static const String fierroNegroSheet = 'characters/fierro_negro_sheet.png';
  static const String docFeriadoSheet = 'characters/doc_feriado_sheet.png';
  static const String caballoEnteroSheet =
      'characters/caballo_entero_sheet.png';
  static const String tifonRojoSheet = 'characters/tifon_rojo_sheet.png';
  static const String botasAceroSheet = 'characters/botas_acero_sheet.png';
  static const String espikeEspacialSheet =
      'characters/espike_espacial_sheet.png';
  static const String donCentauroSheet = 'characters/don_centauro_sheet.png';

  /// Resolves the 8-directional gameplay spritesheet for any playable character ID.
  static String sheetForCharacter(String characterId) {
    if (characterId == 'yango') {
      return yangoDesencadenadoSheet;
    }
    return 'characters/${characterId}_sheet.png';
  }

  // ---------------------------------------------------------------------------
  // Enemy & Boss Spritesheets (assets/images/enemies/)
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
  // Classic Starter weapons (7)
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

  // Expansion Starter weapons (22)
  static const String iconEscopetaRecortada =
      'weapons/icons/escopeta_recortada.png';
  static const String iconGritoYodel = 'weapons/icons/grito_yodel.png';
  static const String iconDoblesPistolasRetroceso =
      'weapons/icons/dobles_pistolas_retroceso.png';
  static const String iconEscopetaAbanico =
      'weapons/icons/escopeta_abanico.png';
  static const String iconRafagaSeisBalas =
      'weapons/icons/rafaga_seis_balas.png';
  static const String iconRifleRepeticion =
      'weapons/icons/rifle_repeticion.png';
  static const String iconDisparoRelampago =
      'weapons/icons/disparo_relampago.png';
  static const String iconGranadaCegadora =
      'weapons/icons/granada_cegadora.png';
  static const String iconGarrasMordidas = 'weapons/icons/garras_mordidas.png';
  static const String iconBolsasDineroExplosivas =
      'weapons/icons/bolsas_dinero_explosivas.png';
  static const String iconBanjoRevolverEspejo =
      'weapons/icons/banjo_revolver_espejo.png';
  static const String iconBalasDePlata = 'weapons/icons/balas_de_plata.png';
  static const String iconWinchesterGiratorio =
      'weapons/icons/winchester_giratorio.png';
  static const String iconEspadaYLatigo = 'weapons/icons/espada_y_latigo.png';
  static const String iconPatinetaFlotante =
      'weapons/icons/patineta_flotante.png';
  static const String iconMonedaDeRebote =
      'weapons/icons/moneda_de_rebote.png';
  static const String iconDobleDerringer = 'weapons/icons/doble_derringer.png';
  static const String iconPistolaFantasma =
      'weapons/icons/pistola_fantasma.png';
  static const String iconRevolverColosal =
      'weapons/icons/revolver_colosal.png';
  static const String iconCanonBrazoCyborg =
      'weapons/icons/canon_brazo_cyborg.png';
  static const String iconPistolaGalacticaPatada =
      'weapons/icons/pistola_galactica_patada.png';
  static const String iconDobleCarrilleraCarabina =
      'weapons/icons/doble_carrillera_carabina.png';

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

  // Expansion Pooled Projectiles & Summons (9)
  static const String shotgunPellet = 'weapons/projectiles/shotgun_pellet.png';
  static const String silverBullet = 'weapons/projectiles/silver_bullet.png';
  static const String ghostBullet = 'weapons/projectiles/ghost_bullet.png';
  static const String plasmaBolt = 'weapons/projectiles/plasma_bolt.png';
  static const String flashbangGrenade =
      'weapons/projectiles/flashbang_grenade.png';
  static const String moneyBagBomb = 'weapons/projectiles/money_bag_bomb.png';
  static const String trickCoin = 'weapons/projectiles/trick_coin.png';
  static const String hoverboardDisc =
      'weapons/projectiles/hoverboard_disc.png';
  static const String stampedeHorse = 'weapons/projectiles/stampede_horse.png';

  /// Complete manifest of Flame-loaded gameplay images (environment, 29 heroes,
  /// 7 enemies/bosses, projectiles, hazards, pickups).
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
    juanMarstonSheet,
    vaqueritaYodelSheet,
    samBigotesSheet,
    cormanoRosaSheet,
    poltGalanSheet,
    saraFuriaSheet,
    lucasSuertudoSheet,
    jessieMediodiaSheet,
    chupacabrasSheet,
    donPlanesSheet,
    busterCantanteSheet,
    vaqueroAntifazSheet,
    galloTuertoSheet,
    elZorrilloSheet,
    martinFuturoSheet,
    fierroNegroSheet,
    docFeriadoSheet,
    caballoEnteroSheet,
    tifonRojoSheet,
    botasAceroSheet,
    espikeEspacialSheet,
    donCentauroSheet,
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
    shotgunPellet,
    silverBullet,
    ghostBullet,
    plasmaBolt,
    flashbangGrenade,
    moneyBagBomb,
    trickCoin,
    hoverboardDisc,
    stampedeHorse,
  ];

  /// Complete manifest of UI, Slot Machine, Rarity frames, 29 portraits & 45 icons.
  static const List<String> uiAndIconImages = <String>[
    logoHighNoonChaos,
    creatorAvatar,
    menuDesertBg,
    btnWoodPlank,
    wantedPosterFrame,
    wantedFrameCommon,
    wantedFrameRare,
    wantedFrameEpic,
    wantedFrameLegendary,
    slotMachineCabinet,
    slotLeverBall,
    slotReelsSheet,
    iconCasinoToken,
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
    portraitJuanMarston,
    portraitVaqueritaYodel,
    portraitSamBigotes,
    portraitCormanoRosa,
    portraitPoltGalan,
    portraitSaraFuria,
    portraitLucasSuertudo,
    portraitJessieMediodia,
    portraitChupacabras,
    portraitDonPlanes,
    portraitBusterCantante,
    portraitVaqueroAntifaz,
    portraitGalloTuerto,
    portraitElZorrillo,
    portraitMartinFuturo,
    portraitFierroNegro,
    portraitDocFeriado,
    portraitCaballoEntero,
    portraitTifonRojo,
    portraitBotasAcero,
    portraitEspikeEspacial,
    portraitDonCentauro,
    iconRevolverAccionSimple,
    iconLazoGiratorio,
    iconRifleFrancotirador,
    iconDobleRevolver,
    iconLenguetazoRapido,
    iconEstucheLanzacohetes,
    iconCadenaDeFuego,
    iconEscopetaRecortada,
    iconGritoYodel,
    iconDoblesPistolasRetroceso,
    iconEscopetaAbanico,
    iconRafagaSeisBalas,
    iconRifleRepeticion,
    iconDisparoRelampago,
    iconGranadaCegadora,
    iconGarrasMordidas,
    iconBolsasDineroExplosivas,
    iconBanjoRevolverEspejo,
    iconBalasDePlata,
    iconWinchesterGiratorio,
    iconEspadaYLatigo,
    iconPatinetaFlotante,
    iconMonedaDeRebote,
    iconDobleDerringer,
    iconPistolaFantasma,
    iconRevolverColosal,
    iconCanonBrazoCyborg,
    iconPistolaGalacticaPatada,
    iconDobleCarrilleraCarabina,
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

  /// All expected image assets in Flame-relative format.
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
