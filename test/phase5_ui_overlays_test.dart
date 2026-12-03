import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/assets/asset_paths.dart';
import 'package:high_noon_chaos/game/high_noon_game.dart';
import 'package:high_noon_chaos/main.dart';
import 'package:high_noon_chaos/models/character_model.dart';
import 'package:high_noon_chaos/models/game_session_state.dart';
import 'package:high_noon_chaos/models/meta_progression.dart';
import 'package:high_noon_chaos/models/weapon_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Phase5UiHarnessGame extends HighNoonGame {
  _Phase5UiHarnessGame({
    required super.metaProgression,
    required super.sessionState,
    required CharacterCatalog preloadedCharacters,
    required WeaponCatalog preloadedWeapons,
  }) {
    characterCatalog = preloadedCharacters;
    weaponCatalog = preloadedWeapons;
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.center;
    camera.viewfinder.zoom = 1.0;

    await camera.backdrop.add(mesaBackdrop);
    await camera.viewport.add(horizonStrip);
    await world.add(desertMap);
    await world.add(playerCameraAnchor);
    await world.add(weaponManager);
    await world.add(progressionManager);
    await world.add(waveDirector);
    await world.add(juiceManager);
  }
}

class _Phase5Context {
  const _Phase5Context({
    required this.game,
    required this.meta,
    required this.session,
    required this.charCatalog,
    required this.weaponCatalog,
  });

  final _Phase5UiHarnessGame game;
  final MetaProgression meta;
  final GameSessionState session;
  final CharacterCatalog charCatalog;
  final WeaponCatalog weaponCatalog;
}

Future<_Phase5Context> _mountAppAtSize(
  WidgetTester tester, {
  required Size size,
  int initialGold = 2500,
  bool showIntroOnBoot = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  SharedPreferences.setMockInitialValues(<String, Object>{});
  final meta = MetaProgression();
  await meta.load();
  if (initialGold > 0) {
    await meta.addGold(initialGold);
  }

  final charCatalog = CharacterCatalog.fromJsonString(
    File('assets/data/characters.json').readAsStringSync(),
  );
  final weaponCatalog = WeaponCatalog.fromJsonString(
    File('assets/data/weapons_evolutions.json').readAsStringSync(),
  );

  final session = GameSessionState();
  final game = _Phase5UiHarnessGame(
    metaProgression: meta,
    sessionState: session,
    preloadedCharacters: charCatalog,
    preloadedWeapons: weaponCatalog,
  );

  await tester.pumpWidget(
    HighNoonChaosApp(
      game: game,
      metaProgression: meta,
      sessionState: session,
      showIntroOnBoot: showIntroOnBoot,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 32));

  return _Phase5Context(
    game: game,
    meta: meta,
    session: session,
    charCatalog: charCatalog,
    weaponCatalog: weaponCatalog,
  );
}

void _populateFull6x6Loadout(GameSessionState session) {
  session.setEquippedLoadout(
    weapons: const <EquippedSlotInfo>[
      EquippedSlotInfo(
        id: WeaponDefinition.idRevolverAccionSimple,
        name: 'Revólver de Acción Simple',
        iconAsset: AssetPaths.iconRevolverAccionSimple,
        level: 5,
        maxLevel: 5,
      ),
      EquippedSlotInfo(
        id: WeaponDefinition.idC4SigloXix,
        name: 'C4 del Siglo XIX',
        iconAsset: AssetPaths.iconC4SigloXix,
        level: 1,
        maxLevel: 1,
        isEvolved: true,
      ),
      EquippedSlotInfo(
        id: WeaponDefinition.idCoctelMolotov,
        name: 'Cóctel Molotov',
        iconAsset: AssetPaths.iconCoctelMolotov,
        level: 1,
        maxLevel: 1,
        isEvolved: true,
      ),
      EquippedSlotInfo(
        id: WeaponDefinition.idHerraduraMagnetica,
        name: 'Herradura Magnética',
        iconAsset: AssetPaths.iconHerraduraMagnetica,
        level: 1,
        maxLevel: 1,
        isEvolved: true,
      ),
      EquippedSlotInfo(
        id: WeaponDefinition.idCactusGatling,
        name: 'Cactus Gatling',
        iconAsset: AssetPaths.iconCactusGatling,
        level: 1,
        maxLevel: 1,
        isEvolved: true,
      ),
      EquippedSlotInfo(
        id: WeaponDefinition.idLazoGiratorio,
        name: 'Lazo Giratorio',
        iconAsset: AssetPaths.iconLazoGiratorio,
        level: 4,
        maxLevel: 5,
      ),
    ],
    passives: const <EquippedSlotInfo>[
      EquippedSlotInfo(
        id: PassiveDefinition.idRelojBolsillo,
        name: 'Reloj de Bolsillo',
        iconAsset: AssetPaths.iconRelojBolsillo,
        level: 5,
        maxLevel: 5,
      ),
      EquippedSlotInfo(
        id: PassiveDefinition.idCerillos,
        name: 'Cerillos',
        iconAsset: AssetPaths.iconCerillos,
        level: 4,
        maxLevel: 5,
      ),
      EquippedSlotInfo(
        id: PassiveDefinition.idIman,
        name: 'Imán',
        iconAsset: AssetPaths.iconIman,
        level: 3,
        maxLevel: 5,
      ),
      EquippedSlotInfo(
        id: PassiveDefinition.idFertilizante,
        name: 'Fertilizante',
        iconAsset: AssetPaths.iconFertilizante,
        level: 2,
        maxLevel: 5,
      ),
      EquippedSlotInfo(
        id: PassiveDefinition.idBotasEspuelas,
        name: 'Botas con Espuelas',
        iconAsset: AssetPaths.iconBotasEspuelas,
        level: 5,
        maxLevel: 5,
      ),
      EquippedSlotInfo(
        id: PassiveDefinition.idWhiskyAnejo,
        name: 'Whisky Añejo',
        iconAsset: AssetPaths.iconWhiskyAnejo,
        level: 3,
        maxLevel: 5,
      ),
    ],
  );
}

List<UpgradeChoice> _sampleThreePokerChoices() {
  return const <UpgradeChoice>[
    UpgradeChoice(
      itemId: WeaponDefinition.idC4SigloXix,
      title: 'C4 del Siglo XIX',
      subtitle: 'EVOLUCIÓN',
      description: 'Detonaciones masivas cuádruples que sacuden todo el cañón.',
      iconAsset: AssetPaths.iconC4SigloXix,
      currentLevel: 5,
      nextLevel: 1,
      category: WeaponCategory.evolvedWeapon,
      replacesWeaponId: WeaponDefinition.idDinamita,
      synergyPassiveId: PassiveDefinition.idRelojBolsillo,
      synergyHint: 'Dinamita Nvl 5 + Reloj de Bolsillo',
      hasSynergyOwned: true,
    ),
    UpgradeChoice(
      itemId: WeaponDefinition.idBotellaTequila,
      title: 'Botella de Tequila',
      subtitle: 'Arma Base',
      description: 'Arroja 2 botellas inflamables en direcciones distintas.',
      iconAsset: AssetPaths.iconBotellaTequila,
      currentLevel: 2,
      nextLevel: 3,
      category: WeaponCategory.baseWeapon,
      synergyPassiveId: PassiveDefinition.idCerillos,
      synergyHint: 'Evoluciona con Cerillos a Cóctel Molotov',
      hasSynergyOwned: true,
    ),
    UpgradeChoice(
      itemId: PassiveDefinition.idIman,
      title: 'Imán',
      subtitle: 'Pasiva',
      description: '+25% rango magnético de recolección.',
      iconAsset: AssetPaths.iconIman,
      currentLevel: 0,
      nextLevel: 1,
      category: WeaponCategory.passive,
      synergyHint: 'Catalizador de Herradura de la Suerte',
      hasSynergyOwned: false,
    ),
  ];
}

void main() {
  group('Phase 5 Cartoon 2D Overlays & Zero-Overflow Responsiveness', () {
    const targetResolutions = <(String, Size)>[
      ('Desktop 1280x720', Size(1280, 720)),
      ('Tablet Landscape 1024x768', Size(1024, 768)),
      ('Tablet Portrait 768x1024', Size(768, 1024)),
      ('Compact Mobile Landscape 800x380', Size(800, 380)),
      ('Phone Landscape 667x375', Size(667, 375)),
      ('Mobile Portrait 390x844', Size(390, 844)),
      ('Small Mobile Portrait 360x640', Size(360, 640)),
    ];

    for (final (label, resolution) in targetResolutions) {
      testWidgets(
        'All 10 Overlays (including Achievements & Creator IntroSplash) render with ZERO RenderFlex overflow on $label',
        (tester) async {
          final flutterErrors = <FlutterErrorDetails>[];
          final prevOnError = FlutterError.onError;
          FlutterError.onError = (details) {
            flutterErrors.add(details);
          };
          addTearDown(() {
            FlutterError.onError = prevOnError;
          });

          final ctx = await _mountAppAtSize(
            tester,
            size: resolution,
            showIntroOnBoot: true,
          );
          final game = ctx.game;
          final session = ctx.session;

          Future<void> verifyCleanFrame(String stageName) async {
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            final exc = tester.takeException();
            expect(
              exc,
              isNull,
              reason: 'Unexpected exception on $stageName ($label): $exc',
            );
            expect(
              flutterErrors,
              isEmpty,
              reason:
                  'Layout/overflow error on $stageName ($label): '
                  '${flutterErrors.map((e) => e.exceptionAsString()).join(" | ")}',
            );
          }

          // 0. IntroSplashOverlay (Creator JANOSOS + avatar + auto-advance)
          expect(game.overlays.isActive(HighNoonOverlays.introSplash), isTrue);
          await tester.pump(const Duration(milliseconds: 450));
          await verifyCleanFrame('IntroSplashOverlay');
          game.finishIntroSplash();
          await verifyCleanFrame('Transition Intro -> MainMenuOverlay');

          // 1. MainMenuOverlay (with animated desert tick)
          expect(game.overlays.isActive(HighNoonOverlays.mainMenu), isTrue);
          await tester.pump(const Duration(milliseconds: 600));
          await verifyCleanFrame('MainMenuOverlay');

          // 2. CharacterSelectOverlay (all 3 MVP + 4 Expansion posters)
          game.openCharacterSelect();
          await verifyCleanFrame('CharacterSelectOverlay');

          // 3. CantinaOverlay (all 5 permanent upgrades + Slot Machine shortcut)
          game.openCantina();
          await verifyCleanFrame('CantinaOverlay');

          // 3b. SlotMachineOverlay (idle + spinning + 3D card reveal)
          game.openSlotMachine();
          await verifyCleanFrame('SlotMachineOverlay (Idle)');
          expect(ctx.meta.casinoTokens, 0);
          await ctx.meta.addCasinoTokens(2);
          await game.slotMachineService.startSpin(ctx.charCatalog);
          await verifyCleanFrame('SlotMachineOverlay (Spinning)');
          game.slotMachineService.revealOutcomeCard();
          await verifyCleanFrame('SlotMachineOverlay (RevealingCard)');
          game.slotMachineService.dismissRevealAndReset();
          await verifyCleanFrame('SlotMachineOverlay (Reset Idle)');

          // 4. SettingsOverlay (from MainMenu + reset confirmation state)
          game.openSettings();
          await verifyCleanFrame('SettingsOverlay');

          // 4b. AchievementsOverlay (Vitrina de Logros)
          game.openAchievements();
          await verifyCleanFrame('AchievementsOverlay');

          // 5. HudOverlay (active 6+6 loadout + Boss HP bar + Mirada de Acero x2)
          game.startRun(
            characterId: CharacterModel.idTipoSinApodo,
            spawnInitialWave: false,
          );
          game.waveDirector.removeFromParent();
          _populateFull6x6Loadout(session);
          for (var i = 0; i < 22; i++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
          session.updateBossHud(bossName: 'Sheriff Calavera', hpRatio: 0.74);
          session.advanceClock(195.0);
          session.recordKill(count: 84);
          session.addRunGold(310);
          await verifyCleanFrame('HudOverlay (6+6 + Boss + Focus)');

          // 6. LevelUpOverlay (3 Poker cards including Evolution + Synergy)
          game.presentLevelUp(_sampleThreePokerChoices(), isBossChest: true);
          await verifyCleanFrame('LevelUpOverlay');
          game.selectUpgradeChoice(session.pendingUpgradeChoices.value.last);
          await verifyCleanFrame('Resume after LevelUpOverlay');

          // 7. PauseOverlay (with 4 Evolution Recipes + 6+6 Loadout)
          game.pauseRun();
          await verifyCleanFrame('PauseOverlay');

          // Settings opened from Pause
          game.openSettings(fromPause: true);
          await verifyCleanFrame('SettingsOverlay (from Pause)');
          game.closeSubMenuOverlay();
          await verifyCleanFrame('Back to PauseOverlay');
          game.resumeRun();

          // 8. GameOverOverlay (Defeat & Victory)
          await game.triggerGameOver(victory: false);
          await verifyCleanFrame('GameOverOverlay (Defeat)');

          game.restartRun(spawnInitialWave: false);
          game.waveDirector.removeFromParent();
          _populateFull6x6Loadout(session);
          session.advanceClock(600.0);
          await game.triggerGameOver(victory: true);
          await verifyCleanFrame('GameOverOverlay (Victory)');
        },
      );
    }

    testWidgets(
      'CharacterSelect ("SE BUSCA"), MainMenu & SlotMachine remove unwanted pills/icons and spin exclusively with Fichas',
      (tester) async {
        final ctx = await _mountAppAtSize(
          tester,
          size: const Size(1280, 720),
          initialGold: 600,
        );

        // MainMenuOverlay must NOT show 'VAQUERO LISTO' pill or lightning bolt icon on 'JUGAR DUELO'!
        expect(find.text('VAQUERO LISTO'), findsNothing);
        expect(find.byIcon(Icons.bolt_rounded), findsNothing);
        expect(find.text('JUGAR DUELO'), findsOneWidget);

        await tester.tap(find.text('VAQUEROS'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('CARTELES SE BUSCA'), findsOneWidget);

        // Arthur Morgan is unlocked; locked cowboys show mysterious silhouettes, rarity badges, NO 'SILUETA MISTERIOSA' pill, and zero direct gold purchase buttons!
        expect(find.text('Arthur Morgan'), findsOneWidget);
        expect(find.text('SILUETA MISTERIOSA'), findsNothing);
        expect(find.text('VAQUERO MISTERIOSO'), findsWidgets);
        expect(find.text('COMÚN'), findsWidgets);
        expect(find.text('DESBLOQUEAR'), findsNothing);
        expect(find.text('JUGAR'), findsNothing);
        expect(find.text('IR A TRAGAPERRAS'), findsWidgets);

        // Navigate directly from a locked poster to the Vintage Saloon Slot Machine!
        await tester.tap(find.text('IR A TRAGAPERRAS').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          ctx.game.overlays.isActive(HighNoonOverlays.slotMachine),
          isTrue,
        );
        expect(find.text('TRAGAPERRAS DE LA CANTINA'), findsOneWidget);
        expect(find.text('JACKPOT DEL SALOON'), findsNothing);

        // Brand-new players must start with 0 Fichas (not 3)!
        expect(ctx.meta.casinoTokens, 0);
        expect(ctx.meta.canAffordSlotSpin, isFalse);

        // Earn 3 Fichas, then pull lever via button!
        await ctx.meta.addCasinoTokens(3);
        await tester.pump();
        final tokensBeforeSpin = ctx.meta.casinoTokens;

        // Pull lever via button (spends 1 Ficha, NEVER gold!), fast-forward reel animation, and equip & play!
        await tester.tap(find.text('¡JALAR PALANCA!'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        await tester.tap(find.text('SALTAR ANIMACIÓN'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));

        final outcome = ctx.game.slotMachineService.lastOutcome;
        expect(outcome, isNotNull);
        expect(outcome!.isNewUnlock, isTrue);
        expect(ctx.meta.isCharacterUnlocked(outcome.character.id), isTrue);
        expect(ctx.meta.totalGold, 600);
        expect(
          ctx.meta.casinoTokens,
          tokensBeforeSpin - MetaProgression.slotSpinTokenCost,
        );
        expect(find.text('¡NUEVO VAQUERO DESBLOQUEADO!'), findsOneWidget);

        await tester.tap(find.text('EQUIPAR Y JUGAR'));
        await tester.pump();

        expect(ctx.session.phase.value, GameRunPhase.playing);
        expect(ctx.session.activeCharacterId, outcome.character.id);
        expect(ctx.game.overlays.isActive(HighNoonOverlays.hud), isTrue);
      },
    );

    testWidgets(
      'Cantina tracks independent 10-level doubled-cost upgrades per cowboy, unlocks cross-cowboy abilities, and persists',
      (tester) async {
        final ctx = await _mountAppAtSize(
          tester,
          size: const Size(1280, 720),
          initialGold: 1500,
        );

        expect(CantinaUpgradeType.damage.maxLevel, 10);
        expect(CantinaUpgradeType.damage.baseCost, 160);
        expect(CantinaUpgradeType.damage.bonusPerLevel, closeTo(0.025, 0.0001));

        // Unlock multiple cowboys so we verify horizontal sliding on both Mobile (touch) and PC (mouse)!
        for (final hero in ctx.charCatalog.all.take(12)) {
          await ctx.meta.unlockCharacterFromSlot(hero.id);
        }
        expect(ctx.meta.totalGold, 1500);

        await tester.tap(find.text('CANTINA'));
        await tester.pump();

        // Verify Cantina cowboy selector strip slides horizontally with PC mouse drag AND touch drag!
        final stripFinder = find.byKey(
          const Key('cantina_cowboy_selector_scroll'),
        );
        expect(stripFinder, findsOneWidget);
        final scrollableBefore = tester.widget<SingleChildScrollView>(
          stripFinder,
        );
        final stripCtrl = scrollableBefore.controller!;
        expect(stripCtrl.offset, 0.0);

        final mouseDrag = await tester.startGesture(
          tester.getCenter(stripFinder),
          kind: PointerDeviceKind.mouse,
        );
        await mouseDrag.moveBy(const Offset(-24, 0));
        await tester.pump(const Duration(milliseconds: 16));
        await mouseDrag.moveBy(const Offset(-220, 0));
        await tester.pump(const Duration(milliseconds: 16));
        await mouseDrag.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          stripCtrl.offset,
          greaterThan(40.0),
          reason: 'Cantina cowboy strip must slide horizontally with PC mouse',
        );

        final touchDrag = await tester.startGesture(
          tester.getCenter(stripFinder),
          kind: PointerDeviceKind.touch,
        );
        await touchDrag.moveBy(const Offset(24, 0));
        await tester.pump(const Duration(milliseconds: 16));
        await touchDrag.moveBy(const Offset(240, 0));
        await tester.pump(const Duration(milliseconds: 16));
        await touchDrag.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(stripCtrl.offset, lessThan(20.0));

        expect(find.text('LA CANTINA DEL SALOON'), findsOneWidget);
        expect(find.text('Pólvora Fina'), findsOneWidget);
        expect(find.text('Zarzaparrilla Doble'), findsOneWidget);
        expect(find.text('Espuelas de Plata'), findsOneWidget);
        expect(find.text('Herradura Imantada'), findsOneWidget);
        expect(find.text('As bajo la Manga'), findsOneWidget);

        // Purchase 1st level of Pólvora Fina (Daño, 160 gold) and Zarzaparrilla Doble (Vida Máx, 140 gold) for Arthur Morgan
        await tester.tap(find.text('MEJORAR (Daño)'));
        await tester.pump();
        await tester.tap(find.text('MEJORAR (Vida Máx)'));
        await tester.pump();

        expect(
          ctx.meta.cantinaLevel(
            CantinaUpgradeType.damage,
            characterId: CharacterModel.idArturoMorgan,
          ),
          1,
        );
        expect(
          ctx.meta.cantinaLevel(
            CantinaUpgradeType.maxHp,
            characterId: CharacterModel.idArturoMorgan,
          ),
          1,
        );
        // Woody's Cantina must remain completely independent at level 0!
        expect(
          ctx.meta.cantinaLevel(
            CantinaUpgradeType.damage,
            characterId: CharacterModel.idComisarioLeno,
          ),
          0,
        );
        expect(ctx.meta.totalGold, 1500 - 160 - 140); // 1200 gold

        // Scroll down to Cross-Character Abilities section:
        // - Locked cowboys' weapons (e.g. Sadie Adler) must be blocked with "REQUIERE A SADIE ADLER"
        // - Unlocked Woody's Lazo Giratorio (350 gold) can be purchased for Arthur Morgan!
        final buyLassoBtn = find.text('COMPRAR (Lazo Giratorio)');
        await tester.ensureVisible(buyLassoBtn);
        await tester.pump();
        expect(find.text('REQUIERE A SADIE ADLER'), findsOneWidget);
        await tester.tap(buyLassoBtn);
        await tester.pump();

        expect(
          ctx.meta.isCrossWeaponUnlockedFor(
            characterId: CharacterModel.idArturoMorgan,
            weaponId: WeaponDefinition.idLazoGiratorio,
            nativeStarterWeaponId: WeaponDefinition.idRevolverAccionSimple,
          ),
          isTrue,
        );
        expect(ctx.meta.totalGold, 1200 - 350); // 850 gold
        expect(find.text('EN BARAJA DE CARTAS'), findsOneWidget);

        // Switch cowboy tab in Cantina to Woody -> verify his stats are 0/10!
        final woodyChip = find.text('Woody').first;
        await tester.ensureVisible(woodyChip);
        await tester.pump();
        await tester.tap(woodyChip);
        await tester.pump();
        expect(
          find.textContaining('MEJORAS PERSONALES DE WOODY'),
          findsOneWidget,
        );

        // Verify persistence into a fresh MetaProgression instance
        final reloaded = MetaProgression();
        await reloaded.load();
        expect(
          reloaded.cantinaLevel(
            CantinaUpgradeType.damage,
            characterId: CharacterModel.idArturoMorgan,
          ),
          1,
        );
        expect(
          reloaded.cantinaLevel(
            CantinaUpgradeType.damage,
            characterId: CharacterModel.idComisarioLeno,
          ),
          0,
        );
        expect(
          reloaded.isCrossWeaponUnlockedFor(
            characterId: CharacterModel.idArturoMorgan,
            weaponId: WeaponDefinition.idLazoGiratorio,
            nativeStarterWeaponId: WeaponDefinition.idRevolverAccionSimple,
          ),
          isTrue,
        );
        expect(reloaded.totalGold, 850);
      },
    );

    testWidgets(
      'Voluntary retreat from PauseOverlay awards exact 50% of current run coins and shows retreat summary',
      (tester) async {
        final ctx = await _mountAppAtSize(
          tester,
          size: const Size(1280, 720),
          initialGold: 100,
        );
        final game = ctx.game;
        final session = ctx.session;

        game.startRun(spawnInitialWave: false);
        game.waveDirector.removeFromParent();
        await tester.pump(const Duration(milliseconds: 16));

        // Player collects 85 coins in the run -> voluntary retreat must bank 85 ~/ 2 = 42 coins!
        session.advanceClock(75.0);
        session.recordKill(count: 19);
        session.addRunGold(85);

        await tester.tap(find.text('PAUSA'));
        await tester.pump();
        expect(find.text('RETIRARSE'), findsOneWidget);
        expect(find.text('RETIRARSE (50% ORO)'), findsNothing);

        await tester.tap(find.text('RETIRARSE'));
        await tester.pump();
        expect(find.text('¿RETIRARSE DEL DUELO?'), findsOneWidget);
        expect(
          find.text(
            'Si te retiras ahora, solo obtendrás el 50% de lo obtenido en esta partida.',
          ),
          findsOneWidget,
        );
        expect(session.phase.value, GameRunPhase.paused);

        // Cancel keeps player in PauseOverlay
        await tester.tap(find.text('CANCELAR'));
        await tester.pump();
        expect(find.text('¿RETIRARSE DEL DUELO?'), findsNothing);
        expect(session.phase.value, GameRunPhase.paused);

        // Confirm retreat banks 50% of earned coins
        await tester.tap(find.text('RETIRARSE'));
        await tester.pump();
        await tester.tap(find.text('CONFIRMAR RETIRADA'));
        await tester.pump();

        expect(session.wasVoluntaryRetreat.value, isTrue);
        expect(session.bankedRunGold.value, 42);
        expect(ctx.meta.totalGold, 142); // 100 initial + 42 (half of 85)
        expect(find.text('RETIRADA AL SALOON'), findsOneWidget);
        expect(
          find.text('RETIRADA VOLUNTARIA • OBTIENES 50% DE MONEDAS'),
          findsOneWidget,
        );
        expect(find.text('+42'), findsOneWidget);
        expect(find.textContaining('50% de 85'), findsOneWidget);
      },
    );

    testWidgets(
      'HUD displays 6+6 slots, Boss bar, Mirada de Acero x2, passes joystick touches through, and pauses cleanly',
      (tester) async {
        final ctx = await _mountAppAtSize(
          tester,
          size: const Size(1280, 720),
          initialGold: 500,
        );
        final game = ctx.game;
        final session = ctx.session;

        game.startRun(
          characterId: CharacterModel.idTipoSinApodo,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        _populateFull6x6Loadout(session);
        session.updateBossHud(
          bossName: 'Rey Escorpión Dorado',
          hpRatio: 0.62,
        );
        // Stand still for 1.1s with El Tipo Sin Apodo so "Mirada de Acero x2" activates!
        for (var i = 0; i < 22; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }

        expect(find.textContaining('REY ESCORPIÓN DORADO'), findsOneWidget);
        expect(find.text('MIRADA DE ACERO x2'), findsOneWidget);

        // Verify floating WesternVirtualJoystick appears wherever the finger presses on screen (left OR right/center)!
        const firstTouch = Offset(94, 626);
        final gesture1 = await tester.startGesture(firstTouch);
        await tester.pump(const Duration(milliseconds: 16));
        expect(game.virtualJoystick!.isActiveTouch, isTrue);
        expect(game.virtualJoystick!.touchOrigin.x, closeTo(firstTouch.dx, 1.0));
        expect(game.virtualJoystick!.touchOrigin.y, closeTo(firstTouch.dy, 1.0));
        await gesture1.moveBy(const Offset(45, 0));
        await tester.pump(const Duration(milliseconds: 16));

        expect(
          game.virtualJoystick!.delta.x,
          greaterThan(0.2),
          reason:
              'HudOverlay must not block touch events on WesternVirtualJoystick',
        );
        await gesture1.up();
        await tester.pump();
        expect(game.virtualJoystick!.isActiveTouch, isFalse);

        // Press & drag on a completely different screen region (center-right) -> joystick spawns right there!
        const secondTouch = Offset(760, 410);
        final gesture2 = await tester.startGesture(secondTouch);
        await tester.pump(const Duration(milliseconds: 16));
        expect(game.virtualJoystick!.isActiveTouch, isTrue);
        expect(game.virtualJoystick!.touchOrigin.x, closeTo(secondTouch.dx, 1.0));
        expect(game.virtualJoystick!.touchOrigin.y, closeTo(secondTouch.dy, 1.0));
        await gesture2.moveBy(const Offset(-40, -30));
        await tester.pump(const Duration(milliseconds: 16));
        expect(game.virtualJoystick!.delta.x, lessThan(-10.0));
        expect(game.virtualJoystick!.delta.y, lessThan(-10.0));
        await gesture2.up();
        await tester.pump();
        expect(game.virtualJoystick!.isActiveTouch, isFalse);

        // Tap Pause button -> opens PauseOverlay with 4 Evolution Recipes
        await tester.tap(find.text('PAUSA'));
        await tester.pump();

        expect(session.phase.value, GameRunPhase.paused);
        expect(find.text('PARTIDA EN PAUSA'), findsOneWidget);
        expect(
          find.text('RECETAS DE EVOLUCIÓN (ARMA NVL 5 + PASIVA)'),
          findsOneWidget,
        );
        expect(find.text('C4 del Siglo XIX'), findsWidgets);
        expect(find.text('Cóctel Molotov'), findsWidgets);
        expect(find.text('Herradura Magnética'), findsWidgets);
        expect(find.text('Cactus Gatling'), findsWidgets);

        // Open Settings from Pause, toggle Screen Shake, and return to Pause
        await tester.tap(find.text('AJUSTES'));
        await tester.pump();
        expect(find.text('AJUSTES DEL DUELO'), findsOneWidget);
        await tester.tap(find.text('Screen Shake (Temblor)'));
        await tester.pump();
        expect(ctx.meta.screenShakeEnabled, isFalse);

        await tester.tap(find.text('VOLVER A PAUSA'));
        await tester.pump();
        expect(game.overlays.isActive(HighNoonOverlays.pause), isTrue);
      },
    );

    testWidgets(
      'LevelUpOverlay supports Poker card hotkeys (1/2/3) and GameOverOverlay supports instant retry',
      (tester) async {
        final ctx = await _mountAppAtSize(
          tester,
          size: const Size(1280, 720),
          initialGold: 100,
        );
        final game = ctx.game;
        final session = ctx.session;

        game.startRun(spawnInitialWave: false);
        game.waveDirector.removeFromParent();
        await tester.pump(const Duration(milliseconds: 16));

        // Present 3 Poker cards and select card #2 ('Botella de Tequila') via Digit2 hotkey!
        final choices = _sampleThreePokerChoices();
        UpgradeChoice? picked;
        game.onUpgradeSelected = (c) => picked = c;
        game.presentLevelUp(choices);
        await tester.pump();

        expect(find.text('¡SUBIDA DE NIVEL! ELIGE TU CARTA'), findsOneWidget);
        expect(find.text('A♠'), findsOneWidget);
        expect(find.text('K♦'), findsOneWidget);
        expect(find.text('Q♣'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
        await tester.pump();

        expect(picked?.itemId, WeaponDefinition.idBotellaTequila);
        expect(session.phase.value, GameRunPhase.playing);

        // Advance run stats, trigger GameOver, verify banked gold & new record, and instant retry!
        session.advanceClock(125.0);
        session.recordKill(count: 42);
        session.addRunGold(75);
        await game.triggerGameOver(victory: false);
        await tester.pump();

        expect(find.text('CAÍSTE AL MEDIODÍA'), findsOneWidget);
        expect(
          find.text('★ ¡NUEVO RÉCORD DE SUPERVIVENCIA! ★'),
          findsOneWidget,
        );
        expect(ctx.meta.totalGold, 175);

        await tester.tap(find.text('REINTENTAR DUELO'));
        await tester.pump();

        expect(session.phase.value, GameRunPhase.playing);
        expect(session.runKills.value, 0);
        expect(game.overlays.isActive(HighNoonOverlays.hud), isTrue);
        expect(game.overlays.isActive(HighNoonOverlays.gameOver), isFalse);
      },
    );

    testWidgets(
      'CharacterSelectOverlay enforces horizontal-only scrolling (zero vertical card scroll) and CantinaOverlay adapts cleanly on mobile',
      (tester) async {
        final ctx = await _mountAppAtSize(
          tester,
          size: const Size(390, 844),
          initialGold: 800,
        );

        for (final hero in ctx.charCatalog.all.take(10)) {
          await ctx.meta.unlockCharacterFromSlot(hero.id);
        }

        // 1. Open CharacterSelectOverlay on Mobile Portrait (390x844)
        ctx.game.openCharacterSelect();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final carouselFinder = find.byKey(
          const Key('character_select_horizontal_carousel'),
        );
        expect(carouselFinder, findsOneWidget);
        final horizontalScroll = tester.widget<SingleChildScrollView>(
          carouselFinder,
        );
        expect(horizontalScroll.scrollDirection, Axis.horizontal);

        // Verify ZERO vertical SingleChildScrollView widgets exist on Wanted Poster cards!
        final verticalScrollViews = tester
            .widgetList<SingleChildScrollView>(
              find.byType(SingleChildScrollView),
            )
            .where((s) => s.scrollDirection == Axis.vertical)
            .toList();
        expect(
          verticalScrollViews,
          isEmpty,
          reason:
              'CharacterSelectOverlay must only scroll horizontally, never vertically inside cards',
        );

        // Verify horizontal swipe scrolls the poster carousel cleanly on mobile
        final startOffset = horizontalScroll.controller!.offset;
        final touchSwipe = await tester.startGesture(
          tester.getCenter(carouselFinder),
          kind: PointerDeviceKind.touch,
        );
        await touchSwipe.moveBy(const Offset(-24, 0));
        await tester.pump(const Duration(milliseconds: 16));
        await touchSwipe.moveBy(const Offset(-220, 0));
        await tester.pump(const Duration(milliseconds: 16));
        await touchSwipe.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          horizontalScroll.controller!.offset,
          greaterThan(startOffset + 60.0),
        );

        // Also check Mobile Landscape (667x375) -> still zero vertical SingleChildScrollView!
        tester.view.physicalSize = const Size(667, 375);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final landscapeVerticalScrollViews = tester
            .widgetList<SingleChildScrollView>(
              find.byType(SingleChildScrollView),
            )
            .where((s) => s.scrollDirection == Axis.vertical)
            .toList();
        expect(landscapeVerticalScrollViews, isEmpty);
        expect(tester.takeException(), isNull);

        // 2. Open CantinaOverlay on Mobile Portrait (390x844) -> verify mobile layout & horizontal cowboy strip
        tester.view.physicalSize = const Size(390, 844);
        ctx.game.openCantina();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('LA CANTINA DEL SALOON'), findsOneWidget);
        expect(find.text('VOLVER AL SALOON'), findsOneWidget);
        expect(find.text('SALIR AL DUELO'), findsOneWidget);
        final cantinaStrip = find.byKey(
          const Key('cantina_cowboy_selector_scroll'),
        );
        expect(cantinaStrip, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Achievements unlock in real time, show subtle toast notification, and display in AchievementsOverlay',
      (tester) async {
        final ctx = await _mountAppAtSize(
          tester,
          size: const Size(1280, 720),
          initialGold: 0,
        );
        final game = ctx.game;
        final session = ctx.session;

        expect(game.achievementService.isUnlocked('primera_baja'), isFalse);

        game.startRun(spawnInitialWave: false);
        game.waveDirector.removeFromParent();
        await tester.pump(const Duration(milliseconds: 16));

        // Defeat 1st outlaw -> unlocks 'primera_baja' immediately in real time!
        session.recordKill(count: 1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 420));

        expect(game.achievementService.isUnlocked('primera_baja'), isTrue);
        expect(
          find.byKey(const Key('achievement_realtime_toast')),
          findsOneWidget,
        );
        expect(find.text('LOGRO DESBLOQUEADO'), findsOneWidget);
        expect(find.text('Primera Sangre'), findsOneWidget);

        // Let the subtle toast finish its 2.9s animation and auto-dismiss
        await tester.pump(const Duration(milliseconds: 2800));
        expect(
          find.byKey(const Key('achievement_realtime_toast')),
          findsNothing,
        );

        // Unlock all 29 characters -> unlocks 'coleccion_completa_29' ("Leyenda del Salvaje Oeste") in real time!
        expect(
          game.achievementService.isUnlocked('coleccion_completa_29'),
          isFalse,
        );
        for (final hero in ctx.charCatalog.all) {
          await ctx.meta.unlockCharacterFromSlot(hero.id);
        }
        await tester.pump();
        expect(
          game.achievementService.isUnlocked('coleccion_completa_29'),
          isTrue,
        );

        // Return to Main Menu and open Vitrina de Logros
        game.returnToMainMenu();
        await tester.pump();
        await tester.tap(find.text('LOGROS'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(game.overlays.isActive(HighNoonOverlays.achievements), isTrue);
        expect(find.text('LOGROS DEL VIEJO OESTE'), findsOneWidget);
        expect(find.text('COMPLETADO'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
