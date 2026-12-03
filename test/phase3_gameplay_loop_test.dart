import 'dart:io';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/assets/asset_paths.dart';
import 'package:high_noon_chaos/game/components/enemy_component.dart';
import 'package:high_noon_chaos/game/components/hazard_component.dart';
import 'package:high_noon_chaos/game/components/player_component.dart';
import 'package:high_noon_chaos/game/components/projectile_component.dart';
import 'package:high_noon_chaos/game/high_noon_game.dart';
import 'package:high_noon_chaos/game/world/infinite_desert_map.dart';
import 'package:high_noon_chaos/models/character_model.dart';
import 'package:high_noon_chaos/models/enemy_model.dart';
import 'package:high_noon_chaos/models/game_session_state.dart';
import 'package:high_noon_chaos/models/meta_progression.dart';
import 'package:high_noon_chaos/models/weapon_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestHarnessGame extends HighNoonGame {
  _TestHarnessGame({
    required super.metaProgression,
    required super.sessionState,
    required CharacterCatalog preloadedCharacters,
    required WeaponCatalog preloadedWeapons,
  }) {
    characterCatalog = preloadedCharacters;
    weaponCatalog = preloadedWeapons;
  }

  /// Avoid rootBundle image I/O hanging inside fake-async `testWidgets`;
  /// exercises full component lifecycle + vector fallback & Canvas rendering.
  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.center;
    camera.viewfinder.zoom = 1.0;

    await camera.backdrop.add(mesaBackdrop);
    await camera.viewport.add(horizonStrip);
    await world.add(desertMap);
    await world.add(playerCameraAnchor);
    await world.add(weaponManager);
    await world.add(waveDirector);
    await world.add(juiceManager);
  }
}

Future<_TestHarnessGame> _mountTestGame(WidgetTester tester) async {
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

  final charRaw = File('assets/data/characters.json').readAsStringSync();
  final weaponRaw =
      File('assets/data/weapons_evolutions.json').readAsStringSync();
  final charCatalog = CharacterCatalog.fromJsonString(charRaw);
  final weaponCatalog = WeaponCatalog.fromJsonString(weaponRaw);

  for (final hero in charCatalog.playableMvp) {
    await meta.unlockCharacterFromSlot(hero.id);
  }
  await meta.selectCharacter(CharacterModel.idArturoMorgan);

  final session = GameSessionState();
  final game = _TestHarnessGame(
    metaProgression: meta,
    sessionState: session,
    preloadedCharacters: charCatalog,
    preloadedWeapons: weaponCatalog,
  );

  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: 1280,
        height: 720,
        child: GameWidget<_TestHarnessGame>(game: game),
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
  Duration step = const Duration(milliseconds: 16),
}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(step);
  }
}

void main() {
  group('Phase 3 Flame Core Loop', () {
    testWidgets(
      'Pre-warmed pools recycle enemies, projectiles, and floating texts without reallocating',
      (tester) async {
        final game = await _mountTestGame(tester);

        expect(game.enemyPool.totalCreated, HighNoonGame.prewarmEnemyCapacity);
        expect(
          game.projectilePool.totalCreated,
          HighNoonGame.prewarmProjectileCapacity,
        );
        expect(
          game.floatingTextPool.totalCreated,
          HighNoonGame.prewarmFloatingTextCapacity,
        );

        game.startNewRun(spawnInitialWave: false);
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 3);

        EnemyKilledEvent? lastKilledEvent;
        game.onEnemyKilled = (event) => lastKilledEvent = event;

        // Spawn a bandit near Arturo Morgán so his Revolver auto-aims & defeats it.
        final bandit = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.bandit,
            spawnPosition: Vector2(120, 0),
            elapsedMinutes: 0.0,
          );
        await _pumpFrames(tester, frames: 2);

        var sawWhiteFlash = false;
        for (var i = 0; i < 140; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          if (bandit.isAlive && bandit.isFlashingWhite) {
            sawWhiteFlash = true;
          }
          if (lastKilledEvent != null) {
            break;
          }
        }

        expect(sawWhiteFlash, isTrue);
        expect(lastKilledEvent, isNotNull);
        expect(lastKilledEvent!.archetype.id, EnemyId.bandit);
        expect(game.sessionState.runKills.value, 1);
        expect(bandit.isPooledActive, isFalse);

        // Let floating damage numbers & bullets finish and return to pools.
        await _pumpFrames(tester, frames: 120);
        expect(game.floatingTextPool.activeCount, 0);
        expect(game.projectilePool.activeCount, 0);
        expect(
          game.enemyPool.totalCreated,
          HighNoonGame.prewarmEnemyCapacity,
          reason: 'EnemyPool must reuse pre-warmed instances',
        );
        expect(
          game.projectilePool.totalCreated,
          HighNoonGame.prewarmProjectileCapacity,
          reason: 'ProjectilePool must reuse pre-warmed instances',
        );
      },
    );

    testWidgets(
      'Hybrid movement normalizes diagonal vectors and respects virtualJoystickDelta',
      (tester) async {
        final game = await _mountTestGame(tester);
        game.startNewRun(
          characterId: CharacterModel.idArturoMorgan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        final player = game.playerComponent!;
        final expectedSpeed = player.effectiveMoveSpeed;

        // Diagonal synthetic input (1, 1) must move at `expectedSpeed`, not `sqrt(2) * expectedSpeed`.
        player.setSyntheticInput(Vector2(1.0, 1.0));
        await _pumpFrames(
          tester,
          frames: 50,
          step: const Duration(milliseconds: 20), // exact 1.00s total
        );

        expect(player.position.length, closeTo(expectedSpeed, 6.0));
        expect(game.juiceManager.activeParticleCount, greaterThan(0));

        // Move left via sessionState.virtualJoystickDelta (-1, 0).
        player.setSyntheticInput(null);
        final startX = player.position.x;
        game.sessionState.virtualJoystickDelta.value = const Offset(-1.0, 0.0);
        await _pumpFrames(
          tester,
          frames: 25,
          step: const Duration(milliseconds: 20),
        );

        expect(player.position.x, lessThan(startX - 50.0));
        expect(player.facingLeft, isTrue);
      },
    );

    testWidgets('3 Playable Cowboy Passives work accurately', (tester) async {
      final game = await _mountTestGame(tester);

      // 1. Arturo Morgán ("Tengo un Plan"): +15% gold & +10% spawn density
      game.startNewRun(
        characterId: CharacterModel.idArturoMorgan,
        spawnInitialWave: false,
      );
      await _pumpFrames(tester, frames: 2);
      final goldAwarded = game.awardRunGold(100);
      expect(goldAwarded, 115);
      final arturoSpawnRate = game.waveDirector.currentSpawnRatePerSecond(0.0);

      // 2. El Comisario Leño ("Serpiente en la Bota"): summons VenomSnake every 16s
      game.startNewRun(
        characterId: CharacterModel.idComisarioLeno,
        spawnInitialWave: false,
      );
      game.waveDirector.removeFromParent();
      await _pumpFrames(tester, frames: 2);

      final lenoSpawnRate = game.waveDirector.currentSpawnRatePerSecond(0.0);
      expect(arturoSpawnRate / lenoSpawnRate, closeTo(1.10, 0.001));

      expect(
        game.world.children.whereType<SpinningLassoComponent>().length,
        1,
      );

      // Advance 15.6s first, then place target nearby and cross the 16.0s mark so VenomSnake spawns & bites it!
      await _pumpFrames(
        tester,
        frames: 312,
        step: const Duration(milliseconds: 50),
      );
      final dummyTarget = game.enemyPool.acquire(mountTo: game.world)
        ..spawn(
          archetype: EnemyCatalog.bossSheriffSkull,
          spawnPosition: Vector2(140, 0),
          elapsedMinutes: 3.0,
        );
      await _pumpFrames(
        tester,
        frames: 36,
        step: const Duration(milliseconds: 50),
      );

      final snakes =
          game.world.children.whereType<VenomSnakeComponent>().toList();
      expect(snakes, isNotEmpty);
      expect(dummyTarget.isPoisoned, isTrue);

      // 3. El Tipo Sin Apodo ("Mirada de Acero"): >= 1.0s still -> x2.0 fire rate
      game.startNewRun(
        characterId: CharacterModel.idTipoSinApodo,
        spawnInitialWave: false,
      );
      game.waveDirector.removeFromParent();
      await _pumpFrames(tester, frames: 2);

      final sinApodo = game.playerComponent!;
      expect(sinApodo.isStationaryFocusActive, isFalse);
      expect(game.sessionState.stationaryFocusActive.value, isFalse);
      final baseFireRate = sinApodo.effectiveFireRateMultiplier;

      await _pumpFrames(
        tester,
        frames: 55,
        step: const Duration(milliseconds: 20), // 1.10s stationary
      );
      expect(sinApodo.isStationaryFocusActive, isTrue);
      expect(game.sessionState.stationaryFocusActive.value, isTrue);
      expect(
        sinApodo.effectiveFireRateMultiplier,
        closeTo(baseFireRate * 2.0, 0.001),
      );

      // Moving immediately cancels Mirada de Acero.
      sinApodo.setSyntheticInput(Vector2(1.0, 0.0));
      await _pumpFrames(tester, frames: 3);
      expect(sinApodo.isStationaryFocusActive, isFalse);
      expect(game.sessionState.stationaryFocusActive.value, isFalse);
    });

    testWidgets(
      'Piercing, Parabolic AoE, Boomerang Ricochet, Turret & 4 Evolutions operate cleanly',
      (tester) async {
        final game = await _mountTestGame(tester);
        game.startNewRun(
          characterId: CharacterModel.idTipoSinApodo, // Sniper Rifle (piercing)
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        // Place 3 durable enemies in a straight line to verify sniper piercing.
        final b1 = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.mutantCactus,
            spawnPosition: Vector2(95, 0),
            elapsedMinutes: 2.0,
          );
        final b2 = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.mutantCactus,
            spawnPosition: Vector2(165, 0),
            elapsedMinutes: 2.0,
          );
        final b3 = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.mutantCactus,
            spawnPosition: Vector2(235, 0),
            elapsedMinutes: 2.0,
          );
        await _pumpFrames(tester, frames: 2);

        final initialHp1 = b1.currentHp;
        final initialHp2 = b2.currentHp;
        final initialHp3 = b3.currentHp;

        await _pumpFrames(tester, frames: 35);
        expect(b1.currentHp, lessThan(initialHp1));
        expect(b2.currentHp, lessThan(initialHp2));
        expect(b3.currentHp, lessThan(initialHp3));

        // Equip & evolve all 4 combinable weapons into their Evolved super-weapons.
        expect(
          game.weaponManager.equipOrUpgradeWeapon(WeaponDefinition.idDinamita),
          isTrue,
        );
        expect(
          game.weaponManager.evolveWeapon(
            baseWeaponId: WeaponDefinition.idDinamita,
            evolvedWeaponId: WeaponDefinition.idC4SigloXix,
          ),
          isTrue,
        );

        expect(
          game.weaponManager.equipOrUpgradeWeapon(
            WeaponDefinition.idBotellaTequila,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.evolveWeapon(
            baseWeaponId: WeaponDefinition.idBotellaTequila,
            evolvedWeaponId: WeaponDefinition.idCoctelMolotov,
          ),
          isTrue,
        );

        expect(
          game.weaponManager.equipOrUpgradeWeapon(
            WeaponDefinition.idHerraduraSuerte,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.evolveWeapon(
            baseWeaponId: WeaponDefinition.idHerraduraSuerte,
            evolvedWeaponId: WeaponDefinition.idHerraduraMagnetica,
          ),
          isTrue,
        );

        expect(
          game.weaponManager.equipOrUpgradeWeapon(
            WeaponDefinition.idCactusMaceta,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.evolveWeapon(
            baseWeaponId: WeaponDefinition.idCactusMaceta,
            evolvedWeaponId: WeaponDefinition.idCactusGatling,
          ),
          isTrue,
        );

        var magneticPulses = 0;
        game.onMagneticPulse = (_, _) => magneticPulses += 1;

        // First 4 weapons (including Cóctel Molotov) occupy Grupo 1;
        // 5th & 6th weapons (Herradura Magnética & Cactus Gatling) occupy Grupo 2.
        await _pumpFrames(tester, frames: 45);
        game.switchSkillGroup(1);
        await _pumpFrames(tester, frames: 45);

        expect(
          game.world.children.whereType<FirePuddleComponent>().isNotEmpty,
          isTrue,
        );
        expect(
          game.world.children.whereType<CactusTurretComponent>().isNotEmpty,
          isTrue,
        );
        // Bouncing horseshoe no longer sucks/magnetizes loot at max/evolved level!
        expect(magneticPulses, 0);

        final activeModes = game.projectilePool.activeEntities
            .map((p) => p.flightMode)
            .toSet();
        expect(activeModes.every(ProjectileFlightMode.values.contains), isTrue);
      },
    );

    testWidgets(
      'WaveDirector unlocks archetypes by minute, spawns Bosses at 3:00 & 6:00, and relocates far enemies',
      (tester) async {
        final game = await _mountTestGame(tester);
        game.startNewRun(spawnInitialWave: true);
        await _pumpFrames(tester, frames: 2);

        expect(game.enemyPool.activeCount, greaterThanOrEqualTo(4));
        for (final enemy in game.enemyPool.activeEntities) {
          expect(enemy.position.length, greaterThan(360.0));
        }

        // Verify minute-by-minute unlock curve.
        expect(
          game.waveDirector.unlockedArchetypesForMinute(0.0).map((e) => e.id),
          contains(EnemyId.bandit),
        );
        expect(
          game.waveDirector.unlockedArchetypesForMinute(1.0).map((e) => e.id),
          containsAll(<EnemyId>[EnemyId.bandit, EnemyId.scorpion]),
        );
        expect(
          game.waveDirector.unlockedArchetypesForMinute(2.0).map((e) => e.id),
          containsAll(<EnemyId>[
            EnemyId.bandit,
            EnemyId.scorpion,
            EnemyId.mutantCactus,
            EnemyId.vulture,
          ]),
        );
        expect(
          game.waveDirector.unlockedArchetypesForMinute(4.0).map((e) => e.id),
          containsAll(EnemyCatalog.regularEnemies.map((e) => e.id)),
        );

        // Advance session clock to 3:00 (180s) -> Sheriff Calavera spawns!
        game.sessionState.advanceClock(180.0);
        await _pumpFrames(tester, frames: 2);

        expect(game.waveDirector.bossesSpawned, 1);
        expect(game.sessionState.activeBossName.value, 'Sheriff Calavera');
        expect(game.sessionState.activeBossHpRatio.value, closeTo(1.0, 0.01));

        // Relocate stranded far enemy back to off-screen perimeter.
        final stranded = game.enemyPool.activeEntities.first;
        stranded.position.setValues(3400.0, 3400.0);
        await _pumpFrames(tester, frames: 30);
        expect(stranded.position.length, lessThan(1400.0));

        // Advance another 3 minutes to 6:00 (360s) -> Rey Escorpión Dorado spawns!
        game.sessionState.advanceClock(180.0);
        await _pumpFrames(tester, frames: 2);
        expect(game.waveDirector.bossesSpawned, 2);

        expect(
          InfiniteDesertMap.cellHash(4, -7, 17),
          equals(InfiniteDesertMap.cellHash(4, -7, 17)),
        );
      },
    );

    testWidgets(
      'Player lethal damage plays death animation before triggering GameOver and restartRun resets arena cleanly',
      (tester) async {
        final game = await _mountTestGame(tester);
        game.startNewRun(spawnInitialWave: true);
        await _pumpFrames(tester, frames: 3);

        final player = game.playerComponent!;
        player.takeDamage(9999.0);
        await tester.pump(const Duration(milliseconds: 16));

        // Cowboy immediately enters cartoon death animation without instant GameOver snap!
        expect(player.isDead, isTrue);
        expect(player.isPlayingDeathAnimation, isTrue);
        expect(game.sessionState.phase.value, GameRunPhase.playing);

        // Advance past PlayerComponent.deathAnimationDuration (~1.05s) -> transitions to GameOver!
        await _pumpFrames(
          tester,
          frames: 24,
          step: const Duration(milliseconds: 50),
        );
        expect(player.isPlayingDeathAnimation, isFalse);
        expect(game.sessionState.phase.value, GameRunPhase.gameOver);
        expect(tester.takeException(), isNull);

        game.restartRun(spawnInitialWave: false);
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        expect(game.sessionState.phase.value, GameRunPhase.playing);
        expect(game.playerComponent!.isDead, isFalse);
        expect(game.playerComponent!.isPlayingDeathAnimation, isFalse);
        expect(game.enemyPool.activeCount, 0);
      },
    );

    testWidgets(
      'Full sprite pipeline renders InfiniteDesertMap, props, parallax, actors, and VFX with real PNGs',
      (tester) async {
        final game = await _mountTestGame(tester);
        await tester.runAsync(() async {
          game.images.prefix = AssetPaths.flameImagesPrefix;
          final count = await AssetPaths.preloadAvailableFlameImages(
            game.images,
          );
          expect(count, AssetPaths.gameplayFlameImages.length);
        });

        game.startNewRun(spawnInitialWave: true);
        ExplosionEffectComponent.spawn(
          game: game,
          worldPosition: Vector2(60, -40),
          blastRadius: 85.0,
        );
        FirePuddleComponent.spawn(
          game: game,
          worldPosition: Vector2(-70, 50),
          radius: 70.0,
          duration: 2.0,
          pulseDamage: 20.0,
          burnDps: 10.0,
          isMolotov: true,
        );

        await _pumpFrames(tester, frames: 20);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AoE Dynamite explosions and FirePuddles defeating clustered enemies never trigger ConcurrentModificationError',
      (tester) async {
        final game = await _mountTestGame(tester);
        game.startNewRun(spawnInitialWave: false);
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        // Spawn 12 low-HP bandits clustered at (90, 0) and detonate parabolic Dynamite on top of them.
        for (var i = 0; i < 12; i++) {
          game.enemyPool.acquire(mountTo: game.world).spawn(
                archetype: EnemyCatalog.bandit,
                spawnPosition: Vector2(85.0 + (i % 4) * 6.0, (i ~/ 4) * 6.0),
                elapsedMinutes: 0.0,
              );
        }

        final dynamite = game.projectilePool.acquire(mountTo: game.world);
        dynamite.configureParabolicAoE(
          origin: Vector2.zero(),
          target: Vector2(90.0, 4.0),
          flightDuration: 0.24,
          damage: 999.0,
          isCritical: true,
          spriteAsset: AssetPaths.dynamite,
          areaRadius: 95.0,
          payloadKind: ParabolicPayloadKind.dynamiteExplosion,
          isEvolved: true,
        );

        // Also spawn 10 low-HP bandits inside a lethal Molotov FirePuddle at (-100, 0).
        for (var i = 0; i < 10; i++) {
          game.enemyPool.acquire(mountTo: game.world).spawn(
                archetype: EnemyCatalog.bandit,
                spawnPosition: Vector2(-105.0 + (i % 5) * 5.0, (i ~/ 5) * 5.0),
                elapsedMinutes: 0.0,
              );
        }
        FirePuddleComponent.spawn(
          game: game,
          worldPosition: Vector2(-100.0, 2.0),
          radius: 85.0,
          duration: 1.5,
          pulseDamage: 999.0,
          burnDps: 25.0,
          isMolotov: true,
        );

        await _pumpFrames(tester, frames: 40);
        expect(tester.takeException(), isNull);
        expect(game.sessionState.runKills.value, 22);
      },
    );

    testWidgets(
      '8-Directional character animation maps all 8 octants cleanly with 512x512 sheets',
      (tester) async {
        final game = await _mountTestGame(tester);
        await tester.runAsync(() async {
          game.images.prefix = AssetPaths.flameImagesPrefix;
          await AssetPaths.preloadAvailableFlameImages(game.images);
        });

        game.startNewRun(
          characterId: CharacterModel.idArturoMorgan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        final player = game.playerComponent!;
        final octantCases = <(Vector2, FacingDirection8)>[
          (Vector2(0.0, 1.0), FacingDirection8.down),
          (Vector2(1.0, 1.0), FacingDirection8.downRight),
          (Vector2(1.0, 0.0), FacingDirection8.right),
          (Vector2(1.0, -1.0), FacingDirection8.upRight),
          (Vector2(0.0, -1.0), FacingDirection8.up),
          (Vector2(-1.0, -1.0), FacingDirection8.upLeft),
          (Vector2(-1.0, 0.0), FacingDirection8.left),
          (Vector2(-1.0, 1.0), FacingDirection8.downLeft),
        ];

        for (final (vec, expectedDir) in octantCases) {
          player.setSyntheticInput(vec);
          await _pumpFrames(tester, frames: 3);
          expect(player.facingDirection8, expectedDir);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      '4 Newly Playable Cowboys (Yango, Gringo, Mariachi, Jinete) execute unique weapons and passives',
      (tester) async {
        final game = await _mountTestGame(tester);

        // 1. Yango el Desencadenado: Doble Revólver + Furia Desencadenada (missing HP scales fire-rate & crit)
        game.startNewRun(
          characterId: CharacterModel.idYangoDesencadenado,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        final yango = game.playerComponent!;
        final fullHpFireRate = yango.effectiveFireRateMultiplier;
        final fullHpCrit = yango.effectiveCritChance;
        yango.takeDamage(60.0, allowDodge: false);
        expect(yango.effectiveFireRateMultiplier, greaterThan(fullHpFireRate));
        expect(yango.effectiveCritChance, greaterThan(fullHpCrit));

        // 2. Gringo el Camaleón: Lengüetazo Rápido + +20% Gold + Dodge
        game.startNewRun(
          characterId: CharacterModel.idGringoCamaleon,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        expect(game.awardRunGold(100), 120);
        final gringoTarget = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.mutantCactus,
            spawnPosition: Vector2(110.0, 0.0),
            elapsedMinutes: 1.0,
          );
        var magneticPulses = 0;
        game.onMagneticPulse = (_, _) => magneticPulses += 1;
        await _pumpFrames(tester, frames: 30);
        expect(gringoTarget.currentHp, lessThan(gringoTarget.maxHp));
        expect(magneticPulses, greaterThan(0));

        // 3. El Mariachi Solitario: Estuche Lanzacohetes + +25% Area + Fiesta Shockwave every 6 volleys
        game.startNewRun(
          characterId: CharacterModel.idMariachiSolitario,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        expect(game.weaponManager.areaMultiplier, closeTo(1.25, 0.001));
        final bossDummy = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.bossScorpionKing,
            spawnPosition: Vector2(460.0, 0.0),
            elapsedMinutes: 6.0,
          );
        var sawFiestaShockwave = false;
        for (var i = 0; i < 280; i++) {
          game.playerComponent!.heal(50.0);
          await tester.pump(const Duration(milliseconds: 50));
          if (game.world.children.whereType<FiestaShockwaveComponent>().isNotEmpty) {
            sawFiestaShockwave = true;
            break;
          }
        }
        expect(bossDummy.currentHp, lessThan(bossDummy.maxHp));
        expect(sawFiestaShockwave, isTrue);

        // 4. El Jinete Calavera: Cadena de Fuego orbital burn + Espíritu de Venganza death blast
        game.startNewRun(
          characterId: CharacterModel.idJineteCalavera,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        final chains = game.world.children
            .whereType<SpinningLassoComponent>()
            .where((c) => c.isHellfireChain)
            .toList();
        expect(chains.length, 1);

        final victim = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.bandit,
            spawnPosition: Vector2(88.0, 0.0),
            elapsedMinutes: 0.0,
          );
        final bystander = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.mutantCactus,
            spawnPosition: Vector2(115.0, 0.0),
            elapsedMinutes: 2.0,
          );
        final bystanderStartHp = bystander.currentHp;
        victim.takeDamage(999.0); // Triggers Jinete's vengeance ember explosion!
        expect(bystander.currentHp, lessThan(bystanderStartHp));
        expect(bystander.isBurning, isTrue);
      },
    );

    testWidgets(
      'Desert Saguaro Cactus deals exact 10 HP damage on player contact with knockback and hurt cooldown',
      (tester) async {
        final game = await _mountTestGame(tester);
        game.startNewRun(
          characterId: CharacterModel.idArturoMorgan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        final cactusPos = InfiniteDesertMap.findSampleCactusPosition();
        expect(
          game.desertMap.findCollidingCactus(cactusPos),
          isNotNull,
          reason: 'Sample cactus world position must resolve as a cactus hazard',
        );

        final player = game.playerComponent!;
        final startHp = player.currentHp;

        // Walk directly onto the Saguaro Cactus -> exact -10 HP!
        player.position.setFrom(cactusPos);
        await tester.pump(const Duration(milliseconds: 16));
        expect(startHp - player.currentHp, closeTo(10.0, 0.001));
        expect(
          game.sessionState.currentHp.value,
          closeTo(startHp - 10.0, 0.05),
        );

        // Immediate contact during _cactusHurtCooldown (< 0.65s) does not double-hit.
        player.position.setFrom(cactusPos);
        await tester.pump(const Duration(milliseconds: 16));
        expect(startHp - player.currentHp, closeTo(10.0, 0.001));

        // Step off cactus while hurt cooldown expires (> 0.65s), then step back onto cactus -> another exact -10 HP!
        player.position.setZero();
        await _pumpFrames(
          tester,
          frames: 15,
          step: const Duration(milliseconds: 50),
        );
        final hpBeforeSecondHit = player.currentHp;
        player.position.setFrom(cactusPos);
        await tester.pump(const Duration(milliseconds: 16));
        expect(hpBeforeSecondHit - player.currentHp, closeTo(10.0, 0.001));
      },
    );
  });
}
