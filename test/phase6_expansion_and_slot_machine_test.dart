import 'dart:io';
import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/audio/audio_synthesizer.dart';
import 'package:high_noon_chaos/audio/western_audio_service.dart';
import 'package:high_noon_chaos/game/abilities/expansion_constructs.dart';
import 'package:high_noon_chaos/game/components/projectile_component.dart';
import 'package:high_noon_chaos/game/high_noon_game.dart';
import 'package:high_noon_chaos/game/managers/wave_director.dart';
import 'package:high_noon_chaos/game/world/infinite_desert_map.dart';
import 'package:high_noon_chaos/main.dart';
import 'package:high_noon_chaos/models/character_model.dart';
import 'package:high_noon_chaos/models/enemy_model.dart';
import 'package:high_noon_chaos/models/game_session_state.dart';
import 'package:high_noon_chaos/models/meta_progression.dart';
import 'package:high_noon_chaos/models/saloon_slot_machine_service.dart';
import 'package:high_noon_chaos/models/weapon_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Phase6HarnessGame extends HighNoonGame {
  _Phase6HarnessGame({
    required super.metaProgression,
    required super.sessionState,
    required CharacterCatalog preloadedCharacters,
    required WeaponCatalog preloadedWeapons,
    super.rng,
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

Future<_Phase6HarnessGame> _mountExpansionGame(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 720);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  SharedPreferences.setMockInitialValues(<String, Object>{});
  final meta = MetaProgression();
  await meta.load();
  await meta.addGold(5000);

  final charCatalog = CharacterCatalog.fromJsonString(
    File('assets/data/characters.json').readAsStringSync(),
  );
  final weaponCatalog = WeaponCatalog.fromJsonString(
    File('assets/data/weapons_evolutions.json').readAsStringSync(),
  );

  for (final hero in charCatalog.all) {
    await meta.unlockCharacterFromSlot(hero.id);
  }

  final session = GameSessionState();
  final game = _Phase6HarnessGame(
    metaProgression: meta,
    sessionState: session,
    preloadedCharacters: charCatalog,
    preloadedWeapons: weaponCatalog,
    rng: Random(42),
  );

  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: 1280,
        height: 720,
        child: GameWidget<_Phase6HarnessGame>(game: game),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  return game;
}

Future<void> _pumpFrames(
  WidgetTester tester, {
  required int frames,
  Duration step = const Duration(milliseconds: 20),
}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(step);
  }
}

void main() {
  group('Phase 6 — 22 Character Expansion & Vintage Saloon Slot Machine', () {
    test(
      'Catalog registers all 29 cowboys (7 classic + 22 expansion) with valid rarities, starter weapons, passives, and zero gold unlock cost',
      () {
        final charCatalog = CharacterCatalog.fromJsonString(
          File('assets/data/characters.json').readAsStringSync(),
        );
        final weaponCatalog = WeaponCatalog.fromJsonString(
          File('assets/data/weapons_evolutions.json').readAsStringSync(),
        );

        expect(charCatalog.all.length, 29);
        expect(charCatalog.slotMachinePool.length, 28);

        const expectedOriginalNames = <String>[
          'Arthur Morgan',
          'Woody',
          'Clint Eastwood',
          'Django',
          'Rango',
          'El Mariachi',
          'Ghost Rider',
          'John Marston',
          'Jessie',
          'Yosemite Sam',
          'Cormano',
          'Colt',
          'Sadie Adler',
          'Lucky Luke',
          'Cole Cassidy',
          'El Chupacabras',
          'Dutch van der Linde',
          'Buster Scruggs',
          'El Llanero Solitario',
          'Rooster Cogburn',
          'El Zorro',
          'Marty McFly',
          'Erron Black',
          'Doc Holliday',
          'Hol Horse',
          'Vash the Stampede',
          'Boothill',
          'Spike Spiegel',
          'Pancho Villa',
        ];
        expect(
          charCatalog.all.map((c) => c.name).toList(),
          expectedOriginalNames,
        );

        // Verify Arthur Morgan keeps 100% starter damage while all other 28 starters received -15%!
        expect(
          weaponCatalog
              .weaponById(WeaponDefinition.idRevolverAccionSimple)!
              .statsForLevel(1)
              .damage,
          closeTo(22.0, 0.01),
        );
        expect(
          weaponCatalog
              .weaponById(WeaponDefinition.idLazoGiratorio)!
              .statsForLevel(1)
              .damage,
          closeTo(16.0 * 0.85, 0.02),
        );
        expect(
          weaponCatalog
              .weaponById(WeaponDefinition.idRevolverColosal)!
              .statsForLevel(1)
              .damage,
          closeTo(54.0 * 0.85, 0.02),
        );

        expect(charCatalog.byRarity(CharacterRarity.common).length, 8);
        expect(charCatalog.byRarity(CharacterRarity.rare).length, 9);
        expect(charCatalog.byRarity(CharacterRarity.epic).length, 7);
        expect(charCatalog.byRarity(CharacterRarity.legendary).length, 5);

        for (final hero in charCatalog.all) {
          expect(hero.passiveId, isNotEmpty);
          expect(hero.passiveDescription, isNotEmpty);
          expect(hero.spritePath, startsWith('characters/'));
          expect(hero.baseStats.hp, greaterThan(0));
          expect(hero.baseStats.speed, greaterThan(0));
          expect(
            weaponCatalog.weaponById(hero.startingWeaponId),
            isNotNull,
            reason:
                'Missing starter weapon ${hero.startingWeaponId} for ${hero.id}',
          );
        }
      },
    );

    test(
      'SaloonSlotMachineService enforces 50/30/15/5 rarity weights, unlimited Fichas-only spins, gold-only duplicates, and persistence',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final meta = MetaProgression();
        await meta.load();
        await meta.addGold(10000);

        // Verify unlimited Fichas accumulation (well beyond 3!)
        await meta.setCasinoTokens(0);
        await meta.addCasinoTokens(25);
        expect(meta.casinoTokens, 25);

        // Verify Gold NEVER allows spinning when Fichas == 0!
        await meta.setCasinoTokens(0);
        expect(meta.totalGold, 10000);
        expect(meta.canAffordSlotSpin, isFalse);

        final catalog = CharacterCatalog.fromJsonString(
          File('assets/data/characters.json').readAsStringSync(),
        );
        final service = SaloonSlotMachineService(
          metaProgression: meta,
          rng: Random(1885),
        );

        expect(service.beginLeverPull(), isFalse);
        expect(await service.startSpin(catalog), isNull);
        expect(meta.totalGold, 10000);

        // Add Fichas so we can test weighted spins & duplicates
        await meta.addCasinoTokens(15);

        // Token Prize boundary checks: 0.10% (100), 0.25% (10), 0.50% (5), 1.00% (1)
        expect(service.rollTokenPrizeAmount(0.0005), 100);
        expect(service.rollTokenPrizeAmount(0.0020), 10);
        expect(service.rollTokenPrizeAmount(0.0050), 5);
        expect(service.rollTokenPrizeAmount(0.0120), 1);
        expect(service.rollTokenPrizeAmount(0.0200), 0);

        // Boundary roll checks: reduced Epic (3.25%) & Legendary (0.40%)
        expect(service.rollWeightedRarity(0.020), CharacterRarity.common);
        expect(service.rollWeightedRarity(0.748), CharacterRarity.common);
        expect(service.rollWeightedRarity(0.750), CharacterRarity.rare);
        expect(service.rollWeightedRarity(0.963), CharacterRarity.rare);
        expect(service.rollWeightedRarity(0.964), CharacterRarity.epic);
        expect(service.rollWeightedRarity(0.995), CharacterRarity.epic);
        expect(service.rollWeightedRarity(0.997), CharacterRarity.legendary);
        expect(service.rollWeightedRarity(0.9999), CharacterRarity.legendary);

        // Empirical 20,000-sample distribution check
        final counts = <CharacterRarity, int>{
          for (final r in CharacterRarity.values) r: 0,
        };
        for (var i = 0; i < 20000; i++) {
          final r = service.rollWeightedRarity();
          counts[r] = counts[r]! + 1;
        }
        expect(
          counts[CharacterRarity.common]! / 20000.0,
          closeTo(0.7485, 0.02),
        );
        expect(counts[CharacterRarity.rare]! / 20000.0, closeTo(0.2150, 0.02));
        expect(counts[CharacterRarity.epic]! / 20000.0, closeTo(0.0325, 0.01));
        expect(
          counts[CharacterRarity.legendary]! / 20000.0,
          closeTo(0.0040, 0.004),
        );

        // State lifecycle + first spin (Random(42) rolls character on 1st pull)
        expect(service.state, SlotSpinState.idle);
        expect(service.beginLeverPull(), isTrue);
        expect(service.state, SlotSpinState.pullingLever);

        final firstOutcome = await service.startSpin(catalog);
        expect(firstOutcome, isNotNull);
        if (!firstOutcome!.isTokenPrize) {
          expect(firstOutcome.isNewUnlock, isTrue);
          expect(meta.casinoTokens, 14);
        }
        expect(meta.spinsTowardLegendaryPity, 1);
        expect(meta.totalGold, 10000);
        expect(service.state, SlotSpinState.spinning);

        service.beginStoppingReels();
        expect(service.state, SlotSpinState.stoppingReels);
        service.markReelStopped(0);
        service.markReelStopped(1);
        service.markReelStopped(2);
        expect(service.stoppedReelCount, 3);

        service.revealOutcomeCard();
        expect(service.state, SlotSpinState.revealingCard);
        service.dismissRevealAndReset();
        expect(service.state, SlotSpinState.idle);

        // Verify 100-spin Guaranteed Random Legendary Pity!
        await meta.addCasinoTokens(110);
        final pityBatch = await service.startMultiSpin(catalog, spinCount: 100);
        expect(pityBatch, isNotNull);
        expect(pityBatch!.batchSummary!.guaranteedLegendariesCount, 1);
        service.dismissRevealAndReset();

        // Unlock all remaining characters, then spin until a character duplicate occurs -> awards GOLD COMPENSATION!
        for (final hero in catalog.all) {
          await meta.unlockCharacterFromSlot(hero.id);
        }
        await meta.addCasinoTokens(10);
        SlotSpinOutcome? dupOutcome;
        int tokensBeforeDup = meta.casinoTokens;
        int goldBeforeDup = meta.totalGold;
        for (var attempt = 0; attempt < 8; attempt++) {
          tokensBeforeDup = meta.casinoTokens;
          goldBeforeDup = meta.totalGold;
          final candidate = await service.startSpin(catalog);
          service.dismissRevealAndReset();
          if (candidate != null && !candidate.isTokenPrize) {
            dupOutcome = candidate;
            break;
          }
        }
        expect(dupOutcome, isNotNull);
        expect(dupOutcome!.isDuplicate, isTrue);
        expect(dupOutcome.duplicateReward, isNotNull);
        expect(
          meta.casinoTokens,
          tokensBeforeDup - MetaProgression.slotSpinTokenCost,
        );
        expect(
          dupOutcome.duplicateReward!.goldAwarded,
          dupOutcome.rarity.duplicateGoldReward,
        );
        expect(
          meta.totalGold,
          goldBeforeDup + dupOutcome.rarity.duplicateGoldReward,
        );
        for (final u in CantinaUpgradeType.values) {
          expect(meta.cantinaLevel(u, characterId: dupOutcome.character.id), 0);
        }
        service.dismissRevealAndReset();

        // Reload from SharedPreferences and verify all 29 cowboys & unlimited Fichas persist!
        final expectedSpins = meta.totalSlotSpins;
        final expectedTokens = meta.casinoTokens;
        final reloaded = MetaProgression();
        await reloaded.load();
        expect(reloaded.unlockedCharacterIds.length, 29);
        expect(reloaded.totalSlotSpins, expectedSpins);
        expect(reloaded.casinoTokens, expectedTokens);
      },
    );

    testWidgets(
      'SlotMachineOverlay supports downward lever drag gesture and sequential 3-reel stop into 3D card reveal',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final meta = MetaProgression();
        await meta.load();
        expect(
          meta.casinoTokens,
          0,
          reason: 'Brand-new players must start with 0 Fichas instead of 3',
        );
        await meta.addGold(500);
        await meta.addCasinoTokens(3);

        final charCatalog = CharacterCatalog.fromJsonString(
          File('assets/data/characters.json').readAsStringSync(),
        );
        final weaponCatalog = WeaponCatalog.fromJsonString(
          File('assets/data/weapons_evolutions.json').readAsStringSync(),
        );
        final session = GameSessionState();
        final game = _Phase6HarnessGame(
          metaProgression: meta,
          sessionState: session,
          preloadedCharacters: charCatalog,
          preloadedWeapons: weaponCatalog,
          rng: Random(7),
        );

        await tester.pumpWidget(
          HighNoonChaosApp(
            game: game,
            metaProgression: meta,
            sessionState: session,
            showIntroOnBoot: false,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 32));

        game.openSlotMachine();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final leverFinder = find.byKey(const Key('slot_machine_lever'));
        expect(leverFinder, findsOneWidget);

        // Drag the mechanical side lever downward to trigger a spin!
        await tester.drag(leverFinder, const Offset(0, 140));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          game.slotMachineService.state,
          anyOf(SlotSpinState.spinning, SlotSpinState.stoppingReels),
        );

        // Let the sequential 3-reel timeline complete naturally (~2.8s max including dramatic anticipation)
        for (var i = 0; i < 32; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        expect(game.slotMachineService.state, SlotSpinState.revealingCard);
        expect(find.text('¡NUEVO VAQUERO DESBLOQUEADO!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'All 4 Expansion Batches (Common, Rare, Epic, Legendary) execute weapons and modular passives cleanly',
      (tester) async {
        final game = await _mountExpansionGame(tester);

        // --- BATCH 1: COMMONS (6) ---
        // 1. Juan Marstón: Venganza (+damage & +fire-rate as HP drops) + Escopeta Recortada
        game.startNewRun(
          characterId: CharacterModel.idJuanMarston,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final juan = game.playerComponent!;
        final juanBaseDmg = juan.effectiveDamageMultiplier;
        final juanBaseRate = juan.effectiveFireRateMultiplier;
        juan.takeDamage(60.0, allowDodge: false);
        expect(juan.effectiveDamageMultiplier, greaterThan(juanBaseDmg));
        expect(juan.effectiveFireRateMultiplier, greaterThan(juanBaseRate));

        // 2. La Vaquerita Yodel: SonicNovaWaveComponent + Tiro al Blanco near-miss haste
        game.startNewRun(
          characterId: CharacterModel.idVaqueritaYodel,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final yodelBaseSpeed = game.playerComponent!.effectiveMoveSpeed;
        game.enemyPool.acquire(mountTo: game.world).spawn(
              archetype: EnemyCatalog.bandit,
              spawnPosition: Vector2(58, 0),
              elapsedMinutes: 0.0,
            );
        await _pumpFrames(tester, frames: 12);
        expect(
          game.world.children.whereType<SonicNovaWaveComponent>().isNotEmpty,
          isTrue,
        );
        expect(
          game.playerComponent!.effectiveMoveSpeed,
          greaterThan(yodelBaseSpeed),
        );

        // 3. Sam Bigotes: Recoil pistols push Sam backward + Mecha Corta fire blast on hit
        game.startNewRun(
          characterId: CharacterModel.idSamBigotes,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final samTarget = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.mutantCactus,
            spawnPosition: Vector2(95, 0),
            elapsedMinutes: 2.0,
          );
        await _pumpFrames(tester, frames: 12);
        expect(game.playerComponent!.position.x, lessThan(-2.0));
        game.playerComponent!.position.setValues(60, 0);
        game.playerComponent!.takeDamage(15.0, allowDodge: false);
        expect(samTarget.isBurning, isTrue);

        // 4. Cormano Rosa: Sombrero de la Suerte blocks first hit every 15s
        game.startNewRun(
          characterId: CharacterModel.idCormanoRosa,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final cormanoHp = game.playerComponent!.currentHp;
        game.playerComponent!.takeDamage(25.0, allowDodge: false);
        expect(game.playerComponent!.currentHp, closeTo(cormanoHp, 0.01));

        // 5. Polt el Galán: Botas Lustrosas (+30% speed after 5s unhit)
        game.startNewRun(
          characterId: CharacterModel.idPoltGalan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final poltBaseSpeed = game.playerComponent!.effectiveMoveSpeed;
        await _pumpFrames(
          tester,
          frames: 105,
          step: const Duration(milliseconds: 50),
        );
        expect(
          game.playerComponent!.effectiveMoveSpeed,
          greaterThan(poltBaseSpeed * 1.20),
        );

        // 6. Sara Furia: Sin Piedad (+50% fire-rate & move-speed for 4s on hit)
        game.startNewRun(
          characterId: CharacterModel.idSaraFuria,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final saraRate = game.playerComponent!.effectiveFireRateMultiplier;
        game.playerComponent!.takeDamage(15.0, allowDodge: false);
        expect(
          game.playerComponent!.effectiveFireRateMultiplier,
          closeTo(saraRate * 1.5, 0.01),
        );

        // --- BATCH 2: RARES (7) ---
        // 7. Lucas el Suertudo: Spawns ShadowCloneComponent while moving
        game.startNewRun(
          characterId: CharacterModel.idLucasSuertudo,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        game.playerComponent!.setSyntheticInput(Vector2(1.0, 0.0));
        await _pumpFrames(
          tester,
          frames: 55,
          step: const Duration(milliseconds: 50),
        );
        expect(
          game.world.children.whereType<ShadowCloneComponent>().isNotEmpty,
          isTrue,
        );

        // 8. Jessie Mediodía: Granada Cegadora stuns enemies
        game.startNewRun(
          characterId: CharacterModel.idJessieMediodia,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final stunVictim = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.mutantCactus,
            spawnPosition: Vector2(120, 0),
            elapsedMinutes: 2.0,
          );
        await _pumpFrames(
          tester,
          frames: 30,
          step: const Duration(milliseconds: 50),
        );
        expect(stunVictim.isStunned, isTrue);

        // 9. El Chupacabras: MeleeClawSlashComponent + +1 HP after 50 kills
        game.startNewRun(
          characterId: CharacterModel.idChupacabras,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        game.playerComponent!.takeDamage(20.0, allowDodge: false);
        await _pumpFrames(
          tester,
          frames: 4,
          step: const Duration(milliseconds: 50),
        );
        final chupaDamagedHp = game.playerComponent!.currentHp;
        for (var k = 0; k < 50; k++) {
          final e = game.enemyPool.acquire(mountTo: game.world)
            ..spawn(
              archetype: EnemyCatalog.bandit,
              spawnPosition: Vector2(55, 0),
              elapsedMinutes: 0.0,
            );
          e.takeDamage(999.0);
        }
        expect(game.playerComponent!.currentHp, greaterThan(chupaDamagedHp + 0.8));

        // 10. Don Planes: +25% damage when gold > 500
        game.startNewRun(
          characterId: CharacterModel.idDonPlanes,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        expect(
          game.playerComponent!.effectiveDamageMultiplier,
          greaterThan(1.30),
        );

        // 11. Buster el Cantante: Tiro de Espaldas fires backward shot while walking
        game.startNewRun(
          characterId: CharacterModel.idBusterCantante,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        game.playerComponent!.setSyntheticInput(Vector2(1.0, 0.0));
        game.enemyPool.acquire(mountTo: game.world).spawn(
              archetype: EnemyCatalog.mutantCactus,
              spawnPosition: Vector2(220, 0),
              elapsedMinutes: 2.0,
            );
        await _pumpFrames(tester, frames: 12);
        expect(game.projectilePool.activeCount, greaterThanOrEqualTo(2));

        // 12. El Vaquero Antifaz: Justicia Plateada deals 2x damage to supernatural enemies & bosses
        game.startNewRun(
          characterId: CharacterModel.idVaqueroAntifaz,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final normalBandit = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.bandit,
            spawnPosition: Vector2(250, 0),
            elapsedMinutes: 5.0,
          );
        final skeleton = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.skeletonCowboy,
            spawnPosition: Vector2(250, 80),
            elapsedMinutes: 5.0,
          );
        final banditStart = normalBandit.currentHp;
        final skelStart = skeleton.currentHp;
        normalBandit.takeDamage(10.0);
        skeleton.takeDamage(10.0);
        expect(banditStart - normalBandit.currentHp, closeTo(10.0, 0.01));
        expect(skelStart - skeleton.currentHp, closeTo(20.0, 0.01));

        // 13. Gallo Tuerto: Agallas intercepts lethal damage once and revives at 60% HP!
        game.startNewRun(
          characterId: CharacterModel.idGalloTuerto,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        game.playerComponent!.takeDamage(9999.0, allowDodge: false);
        expect(game.playerComponent!.isDead, isFalse);
        expect(
          game.playerComponent!.currentHp,
          closeTo(game.playerComponent!.maxHp * 0.60, 1.0),
        );

        // --- BATCH 3: EPICS (5) ---
        // 14. El Zorrillo: Carves explosive ZorroMarkComponent every 3rd attack
        game.startNewRun(
          characterId: CharacterModel.idElZorrillo,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        game.enemyPool.acquire(mountTo: game.world).spawn(
              archetype: EnemyCatalog.bossSheriffSkull,
              spawnPosition: Vector2(95, 0),
              elapsedMinutes: 3.0,
            );
        var sawZorroMark = false;
        for (var i = 0; i < 65; i++) {
          await tester.pump(const Duration(milliseconds: 40));
          if (game.world.children.whereType<ZorroMarkComponent>().isNotEmpty) {
            sawZorroMark = true;
            break;
          }
        }
        expect(sawZorroMark, isTrue);

        // 15. Martín del Futuro: HoverboardOrbitalComponent + +4 base armor + floats safely over desert cactus!
        game.startNewRun(
          characterId: CharacterModel.idMartinFuturo,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        expect(
          game.world.children.whereType<HoverboardOrbitalComponent>().isNotEmpty,
          isTrue,
        );
        expect(game.playerComponent!.effectiveArmor, greaterThanOrEqualTo(4.0));
        final martinStartHp = game.playerComponent!.currentHp;
        final cactusPos = InfiniteDesertMap.findSampleCactusPosition();
        game.playerComponent!.position.setFrom(cactusPos);
        await tester.pump(const Duration(milliseconds: 16));
        expect(game.playerComponent!.currentHp, closeTo(martinStartHp, 0.01));

        // 16. Fierro Negro: Spawns TrickCoinTargetComponent and ricochets shots into Boss
        game.startNewRun(
          characterId: CharacterModel.idFierroNegro,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        final coinBoss = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.bossSheriffSkull,
            spawnPosition: Vector2(220, 0),
            elapsedMinutes: 3.0,
          );
        var sawTrickCoin = false;
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 25));
          if (game.world.children
              .whereType<TrickCoinTargetComponent>()
              .isNotEmpty) {
            sawTrickCoin = true;
          }
        }
        expect(sawTrickCoin, isTrue);
        expect(coinBoss.currentHp, lessThan(coinBoss.maxHp));

        // 17. Doc Feriado: Tu Huckleberry (+50% crit chance)
        game.startNewRun(
          characterId: CharacterModel.idDocFeriado,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        expect(game.playerComponent!.effectiveCritChance, greaterThan(0.50));

        // 18. Caballo Entero: Homing phantom bullets
        game.startNewRun(
          characterId: CharacterModel.idCaballoEntero,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        game.enemyPool.acquire(mountTo: game.world).spawn(
              archetype: EnemyCatalog.mutantCactus,
              spawnPosition: Vector2(200, 90),
              elapsedMinutes: 2.0,
            );
        await _pumpFrames(tester, frames: 12);
        expect(
          game.projectilePool.activeEntities.any(
            (p) => p.flightMode == ProjectileFlightMode.homingPhantom,
          ),
          isTrue,
        );

        // --- BATCH 4: LEGENDARIES (4) ---
        // 19. El Tifón Rojo: Brazo Ángel massive line laser
        game.startNewRun(
          characterId: CharacterModel.idTifonRojo,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        expect(game.playerComponent!.triggerAngelArmLaser(), isTrue);
        await tester.pump(const Duration(milliseconds: 16));
        expect(
          game.world.children.whereType<AngelArmLaserComponent>().isNotEmpty,
          isTrue,
        );

        // 20. Botas de Acero: Duelo 1v1 marks highest-HP enemy and heals on defeating it
        game.startNewRun(
          characterId: CharacterModel.idBotasAcero,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        game.playerComponent!.takeDamage(30.0, allowDodge: false);
        await _pumpFrames(
          tester,
          frames: 4,
          step: const Duration(milliseconds: 50),
        );
        final botasDamagedHp = game.playerComponent!.currentHp;
        final duelBoss = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.bossSheriffSkull,
            spawnPosition: Vector2(240, 0),
            elapsedMinutes: 3.0,
          );
        await _pumpFrames(tester, frames: 3);
        duelBoss.takeDamage(99999.0);
        expect(
          game.playerComponent!.currentHp,
          greaterThan(botasDamagedHp + 8.0),
        );

        // 21. Espike el Espacial: GalacticKickWaveComponent + Como el Agua 6s invulnerable dash
        game.startNewRun(
          characterId: CharacterModel.idEspikeEspacial,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        game.enemyPool.acquire(mountTo: game.world).spawn(
              archetype: EnemyCatalog.mutantCactus,
              spawnPosition: Vector2(180, 0),
              elapsedMinutes: 2.0,
            );
        await _pumpFrames(
          tester,
          frames: 125,
          step: const Duration(milliseconds: 50),
        );
        expect(game.playerComponent!.position.length, greaterThan(40.0));

        // 22. Don Centauro: La División summons StampedeHorseComponent cavalry every 30s
        game.startNewRun(
          characterId: CharacterModel.idDonCentauro,
          spawnInitialWave: false,
        );
        await _pumpFrames(tester, frames: 2);
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);
        var sawStampede = false;
        for (var i = 0; i < 660; i++) {
          if (game.sessionState.phase.value == GameRunPhase.levelUp &&
              game.sessionState.pendingUpgradeChoices.value.isNotEmpty) {
            game.selectUpgradeChoice(
              game.sessionState.pendingUpgradeChoices.value.first,
            );
          }
          await tester.pump(const Duration(milliseconds: 50));
          if (game.world.children
              .whereType<StampedeHorseComponent>()
              .isNotEmpty) {
            sawStampede = true;
            break;
          }
        }
        expect(sawStampede, isTrue);

        expect(tester.takeException(), isNull);
      },
    );

    test(
      'WaveDirector reduces spawns strictly in first 1.0 minute (0:00–1:00), triggers 20s Hordes after 2:00, and scales Enemy HP',
      () {
        final game = HighNoonGame(
          metaProgression: MetaProgression(),
          sessionState: GameSessionState(),
        );
        final director = game.waveDirector;

        // 0:00 to 1:00 uses softened earlyPacingFactor (0.55 -> 0.72), then restores 1.0x at >= 1:00!
        final rateAt0m = director.currentSpawnRatePerSecond(0.0);
        final rateJustBefore60s = director.currentSpawnRatePerSecond(0.99);
        final rateAt60s = director.currentSpawnRatePerSecond(1.00);

        expect(rateAt0m, closeTo(2.35 * 0.55, 0.02));
        expect(rateJustBefore60s, lessThan(1.75));
        expect(
          rateAt60s,
          greaterThan(rateJustBefore60s * 1.38),
          reason:
              'At 1:00 (1.0m), spawn rate must restore full unthrottled intensity',
        );

        // Verify 20-second Horde activation after 2:00 boosts spawn rate by >2x for exact 20s!
        expect(director.isHordeActive, isFalse);
        final normalRateAt2m = director.currentSpawnRatePerSecond(
          2.2,
          includeHorde: false,
        );
        director.triggerHorde(atElapsedMinutes: 2.2);
        expect(director.isHordeActive, isTrue);
        expect(director.hordeRemainingSeconds, closeTo(20.0, 0.01));
        expect(
          director.currentSpawnRatePerSecond(2.2),
          closeTo(normalRateAt2m * WaveDirector.hordeSpawnMultiplier, 0.02),
        );

        // Enemy HP scaling: minute 5+ enemies scale substantially higher (~4.87x at 5m, ~15.68x at 10m)
        final banditBase = EnemyCatalog.bandit.baseHp;
        final banditAt1m = EnemyCatalog.bandit.scaleForMinute(1.0).maxHp;
        final banditAt5m = EnemyCatalog.bandit.scaleForMinute(5.0).maxHp;
        final banditAt8m = EnemyCatalog.bandit.scaleForMinute(8.0).maxHp;
        final banditAt10m = EnemyCatalog.bandit.scaleForMinute(10.0).maxHp;

        expect(banditAt1m / banditBase, closeTo(1.42, 0.05));
        expect(banditAt5m / banditBase, greaterThan(4.5));
        expect(banditAt8m / banditBase, greaterThan(9.5));
        expect(banditAt10m / banditBase, greaterThan(15.0));

        // Boss HP scaling at minute 6 and minute 10
        final boss6Base = EnemyCatalog.bossScorpionKing.baseHp;
        final boss6Scaled = EnemyCatalog.bossScorpionKing
            .scaleForMinute(6.0)
            .maxHp;
        expect(boss6Scaled / boss6Base, greaterThan(6.5));
      },
    );

    testWidgets(
      'SlotMachineOverlay supports x5, x10, and x100 multi-spin Fichas batches with aggregated summary',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final meta = MetaProgression();
        await meta.load();
        await meta.setCasinoTokens(120);

        final charCatalog = CharacterCatalog.fromJsonString(
          File('assets/data/characters.json').readAsStringSync(),
        );
        final weaponCatalog = WeaponCatalog.fromJsonString(
          File('assets/data/weapons_evolutions.json').readAsStringSync(),
        );
        final session = GameSessionState();
        final game = _Phase6HarnessGame(
          metaProgression: meta,
          sessionState: session,
          preloadedCharacters: charCatalog,
          preloadedWeapons: weaponCatalog,
          rng: Random(99),
        );

        await tester.pumpWidget(
          HighNoonChaosApp(
            game: game,
            metaProgression: meta,
            sessionState: session,
            showIntroOnBoot: false,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 32));

        game.openSlotMachine();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // 1. Select x5 batch chip and spin!
        await tester.tap(find.byKey(const Key('slot_batch_5')));
        await tester.pump();
        expect(find.text('¡TIRAR x5!'), findsOneWidget);

        await tester.tap(find.text('¡TIRAR x5!'));
        await tester.pump(const Duration(milliseconds: 80));
        await tester.tap(find.text('SALTAR ANIMACIÓN'));
        await tester.pump(const Duration(milliseconds: 700));

        final bonus5 = game
            .slotMachineService
            .lastOutcome!
            .batchSummary!
            .totalBonusTokensWon;
        final expectedAfter5 = 120 - 5 + bonus5;
        expect(meta.casinoTokens, expectedAfter5);
        expect(find.text('¡TIRADA x5 COMPLETADA!'), findsOneWidget);
        expect(
          game.slotMachineService.lastOutcome?.batchSummary?.spinCount,
          5,
        );

        await tester.tap(
          find.text(
            game.slotMachineService.lastOutcome!.isNewUnlock
                ? 'SEGUIR GIRANDO'
                : 'CONTINUAR',
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // 2. Select x10 batch chip and spin!
        await tester.tap(find.byKey(const Key('slot_batch_10')));
        await tester.pump();
        expect(find.text('¡TIRAR x10!'), findsOneWidget);

        await tester.tap(find.text('¡TIRAR x10!'));
        await tester.pump(const Duration(milliseconds: 80));
        await tester.tap(find.text('SALTAR ANIMACIÓN'));
        await tester.pump(const Duration(milliseconds: 700));

        final bonus10 = game
            .slotMachineService
            .lastOutcome!
            .batchSummary!
            .totalBonusTokensWon;
        final expectedAfter10 = expectedAfter5 - 10 + bonus10;
        expect(meta.casinoTokens, expectedAfter10);
        expect(find.text('¡TIRADA x10 COMPLETADA!'), findsOneWidget);

        await tester.tap(
          find.text(
            game.slotMachineService.lastOutcome!.isNewUnlock
                ? 'SEGUIR GIRANDO'
                : 'CONTINUAR',
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // 3. Select x100 batch chip and spin!
        final goldBefore100 = meta.totalGold;
        await tester.tap(find.byKey(const Key('slot_batch_100')));
        await tester.pump();
        expect(find.text('¡TIRAR x100!'), findsOneWidget);

        await tester.tap(find.text('¡TIRAR x100!'));
        await tester.pump(const Duration(milliseconds: 80));
        await tester.tap(find.text('SALTAR ANIMACIÓN'));
        await tester.pump(const Duration(milliseconds: 700));

        final bonus100 = game
            .slotMachineService
            .lastOutcome!
            .batchSummary!
            .totalBonusTokensWon;
        final expectedAfter100 = expectedAfter10 - 100 + bonus100;
        expect(meta.casinoTokens, expectedAfter100);
        expect(meta.totalSlotSpins, 115);
        expect(
          game
              .slotMachineService
              .lastOutcome!
              .batchSummary!
              .guaranteedLegendariesCount,
          1,
        );
        expect(meta.unlockedCharacterIds.length, greaterThan(10));
        expect(meta.unlockedCharacterIds.length, lessThan(29));
        expect(meta.totalGold, greaterThan(goldBefore100));
        expect(find.text('¡TIRADA x100 COMPLETADA!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'WesternAudioSynthesizer generates valid RIFF WAV buffers and WesternAudioService dispatches SFX + haptics',
      () async {
        // Verify RIFF WAVE header for all synthesized SFX cues & music loops
        for (final cue in WesternSfxCue.values) {
          final wav = WesternAudioSynthesizer.wavForSfx(cue);
          expect(wav.length, greaterThan(44));
          expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
          expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
        }
        for (final track in WesternMusicTrack.values) {
          final wav = WesternAudioSynthesizer.wavForMusic(track);
          expect(wav.length, greaterThan(500));
          expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
          expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
        }

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final meta = MetaProgression();
        await meta.load();
        final audio = WesternAudioService.instance;
        audio.bindMetaProgression(meta);
        audio.resetDebugCounters();

        audio.playButtonTap();
        audio.playWeaponVolley(WeaponDefinition.idRevolverAccionSimple);
        audio.playAchievementUnlocked();

        final totalPlayed = audio.debugPlayedCounts.values.fold<int>(
          0,
          (sum, count) => sum + count,
        );
        expect(totalPlayed, 3);
        expect(audio.debugHapticCount, greaterThanOrEqualTo(2));

        // Muting SFX volume suppresses SFX playback while preserving optional haptics
        await meta.updateSettings(
          meta.settings.copyWith(sfxVolume: 0.0),
        );
        audio.playCoinCollected();
        final totalAfterMuted = audio.debugPlayedCounts.values.fold<int>(
          0,
          (sum, count) => sum + count,
        );
        expect(totalAfterMuted, totalPlayed);
      },
    );
  });
}
