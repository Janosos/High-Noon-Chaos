import 'dart:io';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/game/components/pickup_component.dart';
import 'package:high_noon_chaos/game/high_noon_game.dart';
import 'package:high_noon_chaos/main.dart';
import 'package:high_noon_chaos/models/character_model.dart';
import 'package:high_noon_chaos/models/enemy_model.dart';
import 'package:high_noon_chaos/models/game_session_state.dart';
import 'package:high_noon_chaos/models/meta_progression.dart';
import 'package:high_noon_chaos/models/weapon_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Phase4HarnessGame extends HighNoonGame {
  _Phase4HarnessGame({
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

Future<_Phase4HarnessGame> _mountPhase4Game(WidgetTester tester) async {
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
  final game = _Phase4HarnessGame(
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
        child: GameWidget<_Phase4HarnessGame>(game: game),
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
  group('Phase 4 In-Run Progression, Pickups, Magnet & Evolutions', () {
    testWidgets(
      'PickupPool recycles XP stars & gold coins, applies Imán radius, and compacts offscreen stars',
      (tester) async {
        final game = await _mountPhase4Game(tester);
        expect(
          game.pickupPool.totalCreated,
          HighNoonGame.prewarmPickupCapacity,
        );

        game.startNewRun(
          characterId: CharacterModel.idArturoMorgan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        // Defeating an enemy drops a pooled XP star outside Arturo's base 85px pickup radius.
        final bandit = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.bandit,
            spawnPosition: Vector2(130, 0),
            elapsedMinutes: 0.0,
          );
        await _pumpFrames(tester, frames: 2);
        bandit.takeDamage(500.0);
        await _pumpFrames(tester, frames: 3);

        final star = game.pickupPool.activeEntities
            .firstWhere((p) => p.kind == PickupKind.xpStar);
        expect(star.isMagnetized, isFalse);

        // Equipping 3 levels of Imán (+75% radius -> 85 * 1.75 = 148.75px) pulls the star at ~130px!
        for (var i = 0; i < 3; i++) {
          game.weaponManager.equipOrUpgradePassive(PassiveDefinition.idIman);
        }
        await _pumpFrames(tester, frames: 35);

        expect(game.sessionState.currentXp.value, greaterThanOrEqualTo(6));

        // Spawn a gold coin directly within magnet range and verify +15% Arturo Morgán bonus.
        final goldBefore = game.sessionState.runGold.value;
        game.progressionManager.spawnGoldCoin(
          worldPosition: Vector2(40, 0),
          goldAmount: 20,
        );
        await _pumpFrames(tester, frames: 30);
        expect(game.sessionState.runGold.value - goldBefore, 23); // 20 * 1.15

        // Verify off-screen star merging preserves 100% XP while promoting bronze -> gold tier.
        for (var i = 0; i < 8; i++) {
          game.progressionManager.spawnXpStar(
            worldPosition: Vector2(900.0 + i * 12.0, 900.0),
            xpAmount: 12,
            tier: XpStarTier.bronze,
          );
        }
        final activeBeforeMerge = game.pickupPool.activeCount;
        final merged = game.progressionManager.compactOffscreenXpStars();
        expect(merged, 7);
        expect(game.pickupPool.activeCount, activeBeforeMerge - 7);

        final mergedStar = game.pickupPool.activeEntities.firstWhere(
          (p) => p.position.x > 800.0,
        );
        expect(mergedStar.amount, 8 * 12); // 96 XP preserved!
        expect(mergedStar.xpTier, XpStarTier.gold);

        expect(
          game.pickupPool.totalCreated,
          HighNoonGame.prewarmPickupCapacity,
          reason: 'PickupPool must recycle pre-warmed instances with 0 new allocations',
        );
      },
    );

    testWidgets(
      'Bouncing Horseshoe no longer vacuums loot at max/evolved level, while Basic Cards (+40 de Vida & Inmunidad 3s) heal and grant blinking damage immunity',
      (tester) async {
        final game = await _mountPhase4Game(tester);
        game.startNewRun(spawnInitialWave: false);
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        // 1. Place enemy + nearby XP star & Gold Coin outside passive magnet radius (~190px away)
        final targetBandit = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.mutantCactus,
            spawnPosition: Vector2(190, 0),
            elapsedMinutes: 2.0,
          );
        final farStar = game.progressionManager.spawnXpStar(
          worldPosition: Vector2(195, 18),
          xpAmount: 10,
        );
        final farCoin = game.progressionManager.spawnGoldCoin(
          worldPosition: Vector2(195, -18),
          goldAmount: 10,
        );
        await _pumpFrames(tester, frames: 2);

        // Equip & evolve Herradura de la Suerte -> Herradura Magnética and let it bounce off the enemy!
        game.weaponManager.equipOrUpgradeWeapon(
          WeaponDefinition.idHerraduraSuerte,
        );
        game.weaponManager.evolveWeapon(
          baseWeaponId: WeaponDefinition.idHerraduraSuerte,
          evolvedWeaponId: WeaponDefinition.idHerraduraMagnetica,
        );
        await _pumpFrames(tester, frames: 25);

        expect(targetBandit.currentHp, lessThan(targetBandit.maxHp));
        expect(
          farStar.isMagnetized,
          isFalse,
          reason: 'Bouncing horseshoe must NOT vacuum XP stars on bounce',
        );
        expect(
          farCoin.isMagnetized,
          isFalse,
          reason: 'Bouncing horseshoe must NOT vacuum gold coins on bounce',
        );

        // 2. Verify Basic Card "+40 de Vida" heals exact +40 HP!
        final player = game.playerComponent!;
        player.takeDamage(60.0, allowDodge: false);
        await _pumpFrames(
          tester,
          frames: 12,
          step: const Duration(milliseconds: 50),
        );
        final hpBeforeCard = player.currentHp;

        const heal40Card = UpgradeChoice(
          itemId: UpgradeChoice.idFallbackSarsaparillaHeal,
          title: '+40 de Vida',
          subtitle: 'Tónico del Saloon',
          description: 'Recupera +40 puntos de vida al instante.',
          iconAsset: 'weapons/icons/placa_hierro.png',
          currentLevel: 0,
          nextLevel: 0,
          category: WeaponCategory.passive,
          isFallbackReward: true,
          fallbackHealAmount: 40.0,
        );
        game.progressionManager.applySelectedChoice(heal40Card);
        expect(player.currentHp - hpBeforeCard, closeTo(40.0, 0.5));

        // 3. Verify Basic Card "Inmunidad durante 3 segundos" prevents ALL damage and blinks!
        const immunity3sCard = UpgradeChoice(
          itemId: UpgradeChoice.idBasicImmunity3s,
          title: 'Inmunidad durante 3 segundos',
          subtitle: 'Poncho Bendito',
          description:
              'Durante 3 segundos tu personaje no recibe ningún daño y parpadea.',
          iconAsset: 'weapons/icons/reloj_bolsillo.png',
          currentLevel: 0,
          nextLevel: 0,
          category: WeaponCategory.passive,
          isFallbackReward: true,
          immunitySeconds: 3.0,
        );
        game.progressionManager.applySelectedChoice(immunity3sCard);
        expect(player.hasDamageImmunity, isTrue);
        expect(player.immunityRemainingSeconds, closeTo(3.0, 0.01));

        final hpWhileImmune = player.currentHp;
        var sawBlinkTrue = false;
        var sawBlinkFalse = false;

        // Attempt heavy enemy damage & cactus damage across 2.5s of immunity -> 0 HP lost & blinks!
        for (var i = 0; i < 50; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          if (player.isBlinkingFromImmunity) {
            sawBlinkTrue = true;
          } else {
            sawBlinkFalse = true;
          }
          player.takeDamage(45.0, allowDodge: false);
          player.takeCactusDamage(Vector2(player.position.x + 4, player.position.y));
        }
        expect(sawBlinkTrue, isTrue);
        expect(sawBlinkFalse, isTrue);
        expect(player.currentHp, greaterThanOrEqualTo(hpWhileImmune));
        expect(player.hasDamageImmunity, isTrue);

        // Advance past 3.0s -> immunity ends cleanly!
        await _pumpFrames(
          tester,
          frames: 15,
          step: const Duration(milliseconds: 50),
        );
        expect(player.hasDamageImmunity, isFalse);
      },
    );

    testWidgets(
      '5 bandits trigger Level 2, multi-level XP bursts queue consecutive drafts, and _BootstrapLevelUpOverlay works',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final meta = MetaProgression();
        await meta.load();
        final session = GameSessionState();

        final charCatalog = CharacterCatalog.fromJsonString(
          File('assets/data/characters.json').readAsStringSync(),
        );
        final weaponCatalog = WeaponCatalog.fromJsonString(
          File('assets/data/weapons_evolutions.json').readAsStringSync(),
        );
        final game = _Phase4HarnessGame(
          metaProgression: meta,
          sessionState: session,
          preloadedCharacters: charCatalog,
          preloadedWeapons: weaponCatalog,
        );

        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          HighNoonChaosApp(
            game: game,
            metaProgression: meta,
            sessionState: session,
          ),
        );
        await tester.pump();

        game.startNewRun(spawnInitialWave: false);
        game.waveDirector.removeFromParent();
        await tester.pump(const Duration(milliseconds: 16));

        // 5 initial bandits * 6 XP = 30 XP >= 25 XP -> Level 2!
        final gained = game.progressionManager.collectXp(30);
        expect(gained, 1);
        expect(session.playerLevel.value, 2);
        expect(session.phase.value, GameRunPhase.levelUp);
        expect(game.paused, isTrue);
        expect(session.pendingUpgradeChoices.value.length, 3);

        await tester.pump();
        expect(find.text('¡SUBIDA DE NIVEL! ELIGE TU CARTA'), findsOneWidget);

        // Tap the first Poker card widget in LevelUpOverlay!
        final firstChoice = session.pendingUpgradeChoices.value.first;
        await tester.tap(find.text(firstChoice.title).first);
        await tester.pump();
        if (firstChoice.isNewAcquisition) {
          expect(find.text('ELIGE EL GRUPO DE HABILIDAD'), findsOneWidget);
          await tester.tap(find.byKey(const Key('assign_skill_group_1')));
          await tester.pump();
        }

        expect(session.phase.value, GameRunPhase.playing);
        expect(game.paused, isFalse);

        // Now grant a massive XP burst (+160 XP -> jumps multiple levels at once!).
        final multiLevels = game.progressionManager.collectXp(160);
        expect(multiLevels, greaterThanOrEqualTo(2));
        expect(session.phase.value, GameRunPhase.levelUp);
        expect(
          game.progressionManager.pendingLevelUps,
          multiLevels - 1,
        );

        // Resolve all queued level-ups one by one.
        for (var i = 0; i < multiLevels; i++) {
          expect(session.phase.value, GameRunPhase.levelUp);
          final card = session.pendingUpgradeChoices.value.first;
          game.selectUpgradeChoice(card);
        }

        expect(game.progressionManager.pendingLevelUps, 0);
        expect(session.phase.value, GameRunPhase.playing);
        expect(game.paused, isFalse);
      },
    );

    testWidgets(
      'All 4 exact Weapon Evolution recipes appear at Lvl 5 + Catalyst and replace base weapon in-place',
      (tester) async {
        final game = await _mountPhase4Game(tester);

        const recipesToVerify = <(String, String, String)>[
          (
            WeaponDefinition.idDinamita,
            PassiveDefinition.idRelojBolsillo,
            WeaponDefinition.idC4SigloXix,
          ),
          (
            WeaponDefinition.idBotellaTequila,
            PassiveDefinition.idCerillos,
            WeaponDefinition.idCoctelMolotov,
          ),
          (
            WeaponDefinition.idHerraduraSuerte,
            PassiveDefinition.idIman,
            WeaponDefinition.idHerraduraMagnetica,
          ),
          (
            WeaponDefinition.idCactusMaceta,
            PassiveDefinition.idFertilizante,
            WeaponDefinition.idCactusGatling,
          ),
        ];

        for (final (baseId, passiveId, evolvedId) in recipesToVerify) {
          game.startNewRun(
            characterId: CharacterModel.idArturoMorgan,
            spawnInitialWave: false,
          );
          game.waveDirector.removeFromParent();
          await _pumpFrames(tester, frames: 2);

          // Equip base weapon to Level 4 + catalyst passive Level 1 -> NOT ready yet!
          for (var lvl = 0; lvl < 4; lvl++) {
            expect(game.weaponManager.equipOrUpgradeWeapon(baseId), isTrue);
          }
          expect(game.weaponManager.equipOrUpgradePassive(passiveId), isTrue);

          final choicesAtLvl4 = game.progressionManager.generateUpgradeChoices();
          expect(
            choicesAtLvl4.any((c) => c.itemId == evolvedId),
            isFalse,
            reason: '$evolvedId must NOT appear before $baseId reaches Level 5',
          );

          // Upgrade base weapon to Level 5 (slot index 1, after starter Revolver at index 0).
          expect(game.weaponManager.equipOrUpgradeWeapon(baseId), isTrue);
          // Also equip a 3rd weapon at slot index 2 so we verify exact in-place slot preservation!
          expect(
            game.weaponManager.equipOrUpgradeWeapon(
              WeaponDefinition.idLazoGiratorio,
            ),
            isTrue,
          );
          expect(game.sessionState.equippedWeapons.value[1].id, baseId);

          final choicesAtLvl5 = game.progressionManager.generateUpgradeChoices();
          final evoCard = choicesAtLvl5.firstWhere(
            (c) => c.itemId == evolvedId,
          );
          expect(evoCard.isEvolution, isTrue);
          expect(evoCard.replacesWeaponId, baseId);
          expect(evoCard.synergyHint, isNotNull);

          // Select the golden Evolution card -> replaces slot index 1 in-place!
          game.progressionManager.applySelectedChoice(evoCard);
          final slotsAfter = game.sessionState.equippedWeapons.value;
          expect(slotsAfter.length, 3);
          expect(slotsAfter[1].id, evolvedId);
          expect(slotsAfter[1].isEvolved, isTrue);

          // Ensure the base weapon is never re-offered after evolving!
          for (var k = 0; k < 10; k++) {
            final subsequent = game.progressionManager.generateUpgradeChoices();
            expect(subsequent.any((c) => c.itemId == baseId), isFalse);
          }
        }
      },
    );

    testWidgets(
      'Enforces 2 skill groups of 4 slots each, isolates active group passives, and offers stackable basic cards when maxed',
      (tester) async {
        final game = await _mountPhase4Game(tester);
        game.startNewRun(
          characterId: CharacterModel.idArturoMorgan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        // Grupo 1 already holds Revolver (1/4). Fill remaining 3 slots of Grupo 1.
        expect(
          game.weaponManager.equipOrUpgradeWeapon(
            WeaponDefinition.idDinamita,
            targetGroup: 0,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.equipOrUpgradePassive(
            PassiveDefinition.idRelojBolsillo,
            targetGroup: 0,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.equipOrUpgradeWeapon(
            WeaponDefinition.idBotellaTequila,
            targetGroup: 0,
          ),
          isTrue,
        );
        expect(game.weaponManager.groupSize(0), 4);
        // 5th item into Grupo 1 must be rejected!
        expect(
          game.weaponManager.equipOrUpgradePassive(
            PassiveDefinition.idCerillos,
            targetGroup: 0,
          ),
          isFalse,
        );

        // Fill all 4 slots of Grupo 2.
        expect(
          game.weaponManager.equipOrUpgradePassive(
            PassiveDefinition.idCerillos,
            targetGroup: 1,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.equipOrUpgradePassive(
            PassiveDefinition.idWhiskyAnejo,
            targetGroup: 1,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.equipOrUpgradePassive(
            PassiveDefinition.idBotasEspuelas,
            targetGroup: 1,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.equipOrUpgradePassive(
            PassiveDefinition.idPlacaHierro,
            targetGroup: 1,
          ),
          isTrue,
        );
        expect(game.weaponManager.groupSize(1), 4);
        expect(game.weaponManager.hasAnyFreeGroupSlot, isFalse);

        // Any 9th distinct ability must be rejected because both 4-slot groups are full!
        expect(
          game.weaponManager.equipOrUpgradeWeapon(
            WeaponDefinition.idCactusMaceta,
          ),
          isFalse,
        );

        // Active group isolation: Whisky Añejo is in Grupo 2, so while Grupo 1 is active its bonus is 0, and switching to Grupo 2 activates it!
        expect(game.weaponManager.activeGroupIndex, 0);
        expect(game.weaponManager.damageBonus, closeTo(0.0, 0.0001));
        game.switchSkillGroup(1);
        expect(game.weaponManager.activeGroupIndex, 1);
        expect(game.weaponManager.damageBonus, closeTo(0.10, 0.0001));
        game.switchSkillGroup(0);

        // Draft must NOT contain any unowned new weapon or passive when both 4-slot groups are full.
        final cappedDraft = game.progressionManager.generateUpgradeChoices();
        for (final card in cappedDraft) {
          expect(card.isNewAcquisition, isFalse);
        }

        // Max out all equipped items across both groups & complete evolutions.
        for (final wid in List<String>.from(game.weaponManager.weaponLevels.keys)) {
          for (var i = 0; i < 5; i++) {
            game.weaponManager.equipOrUpgradeWeapon(wid);
          }
        }
        for (final pid in List<String>.from(game.weaponManager.passiveLevels.keys)) {
          for (var i = 0; i < 5; i++) {
            game.weaponManager.equipOrUpgradePassive(pid);
          }
        }
        game.weaponManager.evolveWeapon(
          baseWeaponId: WeaponDefinition.idDinamita,
          evolvedWeaponId: WeaponDefinition.idC4SigloXix,
        );
        game.weaponManager.evolveWeapon(
          baseWeaponId: WeaponDefinition.idBotellaTequila,
          evolvedWeaponId: WeaponDefinition.idCoctelMolotov,
        );

        // Now every single slot in both groups is 100% maxed -> basic/stackable cards appear!
        final maxedDraft = game.progressionManager.generateUpgradeChoices();
        expect(maxedDraft, hasLength(3));
        expect(maxedDraft.every((c) => c.isFallbackReward), isTrue);

        // Verify stackable +1% Crit Damage and +1% Armor cards accumulate cleanly!
        final player = game.playerComponent!;
        const critDmgCard = UpgradeChoice(
          itemId: UpgradeChoice.idBasicCritDamage1Pct,
          title: '+1% Daño Crítico',
          subtitle: 'Pólvora Refinada',
          description: '+1% daño crítico.',
          iconAsset: 'weapons/icons/whisky_anejo.png',
          currentLevel: 0,
          nextLevel: 0,
          category: WeaponCategory.passive,
          isFallbackReward: true,
          bonusCritDamagePercent: 0.01,
        );
        const armorCard = UpgradeChoice(
          itemId: UpgradeChoice.idBasicArmor1Pct,
          title: '+1% Armadura',
          subtitle: 'Placa Templada',
          description: '+1% armadura.',
          iconAsset: 'weapons/icons/placa_hierro.png',
          currentLevel: 0,
          nextLevel: 0,
          category: WeaponCategory.passive,
          isFallbackReward: true,
          bonusArmorPercent: 0.01,
        );
        game.progressionManager.applySelectedChoice(critDmgCard);
        game.progressionManager.applySelectedChoice(critDmgCard);
        game.progressionManager.applySelectedChoice(armorCard);
        expect(player.effectiveCritDamageMultiplier, closeTo(1.77, 0.0001));
        expect(player.bonusArmorReductionFraction, closeTo(0.01, 0.0001));
      },
    );

    testWidgets(
      'Boss defeat drops Boss Chest (boss_chest.png) which auto-evolves ready weapon, heals, and grants gold',
      (tester) async {
        final game = await _mountPhase4Game(tester);
        game.startNewRun(
          characterId: CharacterModel.idArturoMorgan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        // Prepare Dinamita Nvl 5 + Reloj de Bolsillo Nvl 1 ready for C4 evolution!
        for (var i = 0; i < 5; i++) {
          game.weaponManager.equipOrUpgradeWeapon(WeaponDefinition.idDinamita);
        }
        game.weaponManager.equipOrUpgradePassive(
          PassiveDefinition.idRelojBolsillo,
        );

        final player = game.playerComponent!;
        player.takeDamage(40.0);
        final damagedHp = player.currentHp;
        final initialGold = game.sessionState.runGold.value;

        // Spawn & defeat Sheriff Calavera right next to the cowboy!
        final boss = game.enemyPool.acquire(mountTo: game.world)
          ..spawn(
            archetype: EnemyCatalog.bossSheriffSkull,
            spawnPosition: Vector2(20, 0),
            elapsedMinutes: 3.0,
          );
        await _pumpFrames(tester, frames: 2);
        boss.takeDamage(99999.0);

        // Verify boss dropped a Boss Chest in pickupPool!
        final hasChest = game.pickupPool.activeEntities.any(
          (p) => p.kind == PickupKind.bossChest,
        );
        expect(hasChest, isTrue);

        // Step frames so cowboy collects the Boss Chest at (20, -8)!
        await _pumpFrames(tester, frames: 5);

        expect(
          game.weaponManager.weaponLevels.containsKey(
            WeaponDefinition.idC4SigloXix,
          ),
          isTrue,
          reason: 'Boss Chest must automatically evolve ready Dinamita -> C4 del Siglo XIX',
        );
        expect(
          game.weaponManager.weaponLevels.containsKey(
            WeaponDefinition.idDinamita,
          ),
          isFalse,
        );
        expect(player.currentHp, greaterThan(damagedHp + 20.0));
        expect(game.sessionState.runGold.value, greaterThan(initialGold + 60));
        expect(
          game.sessionState.runTokens.value,
          5,
          reason: 'Boss Chest must award exact 5 Fichas instead of 1',
        );
      },
    );

    testWidgets(
      'Other cowboys signature starter weapons only appear in Poker cards when purchased in that hero Cantina',
      (tester) async {
        final game = await _mountPhase4Game(tester);
        game.startNewRun(
          characterId: CharacterModel.idArturoMorgan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        const foreignStarterIds = <String>{
          WeaponDefinition.idLazoGiratorio,
          WeaponDefinition.idRifleFrancotirador,
          WeaponDefinition.idDobleRevolver,
          WeaponDefinition.idLenguetazoRapido,
          WeaponDefinition.idEstucheLanzacohetes,
          WeaponDefinition.idCadenaDeFuego,
        };

        // 1. Without Cantina cross-weapon unlocks, Arturo NEVER draws another cowboy's signature weapon!
        for (var draw = 0; draw < 30; draw++) {
          final cards = game.progressionManager.generateUpgradeChoices();
          for (final card in cards) {
            expect(
              foreignStarterIds.contains(card.itemId),
              isFalse,
              reason:
                  'Unpurchased starter weapon ${card.itemId} must NOT appear in Arturo Poker cards',
            );
          }
        }

        // 2. Attempting to buy Lazo Giratorio BEFORE unlocking its owner (Woody / Comisario Leño) must be rejected!
        await game.metaProgression.resetProgress();
        await game.metaProgression.addGold(1000);
        expect(
          game.metaProgression.isCharacterUnlocked(
            CharacterModel.idComisarioLeno,
          ),
          isFalse,
        );
        expect(
          await game.metaProgression.unlockCrossWeapon(
            characterId: CharacterModel.idArturoMorgan,
            weaponId: WeaponDefinition.idLazoGiratorio,
            nativeStarterWeaponId: WeaponDefinition.idRevolverAccionSimple,
          ),
          isFalse,
        );

        // Unlocking Comisario Leño first allows Arturo to buy Lazo Giratorio in La Cantina!
        await game.metaProgression.unlockCharacterFromSlot(
          CharacterModel.idComisarioLeno,
        );
        await game.metaProgression.unlockCharacterFromSlot(
          CharacterModel.idTipoSinApodo,
        );
        expect(
          await game.metaProgression.unlockCrossWeapon(
            characterId: CharacterModel.idArturoMorgan,
            weaponId: WeaponDefinition.idLazoGiratorio,
            nativeStarterWeaponId: WeaponDefinition.idRevolverAccionSimple,
          ),
          isTrue,
        );

        var sawPurchasedLasso = false;
        for (var draw = 0; draw < 45; draw++) {
          final cards = game.progressionManager.generateUpgradeChoices();
          for (final card in cards) {
            if (card.itemId == WeaponDefinition.idLazoGiratorio) {
              sawPurchasedLasso = true;
            } else {
              expect(
                foreignStarterIds.contains(card.itemId),
                isFalse,
                reason:
                    'Other unpurchased starter weapon ${card.itemId} must still never appear',
              );
            }
          }
        }
        expect(
          sawPurchasedLasso,
          isTrue,
          reason:
              'Purchased Lazo Giratorio must become eligible in Arturo random Poker cards',
        );

        // 3. Switch to El Tipo Sin Apodo -> his Cantina is independent, so Lazo Giratorio is NOT in his deck!
        game.startNewRun(
          characterId: CharacterModel.idTipoSinApodo,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        for (var draw = 0; draw < 30; draw++) {
          final cards = game.progressionManager.generateUpgradeChoices();
          expect(
            cards.any((c) => c.itemId == WeaponDefinition.idLazoGiratorio),
            isFalse,
            reason:
                'Arturo cross-weapon unlock must NOT leak into El Tipo Sin Apodo Cantina deck',
          );
        }
      },
    );

    testWidgets(
      'Cantina extra skill groups (2000 gold each, max 4 total) unlock Grupo 3 and Grupo 4 in runs',
      (tester) async {
        final game = await _mountPhase4Game(tester);
        final meta = game.metaProgression;
        await meta.resetProgress();

        expect(meta.unlockedSkillGroupCount, 2);
        expect(meta.canAffordExtraSkillGroup, isFalse);
        expect(await meta.purchaseExtraSkillGroup(), isFalse);

        await meta.addGold(6500);
        expect(await meta.purchaseExtraSkillGroup(), isTrue);
        expect(meta.unlockedSkillGroupCount, 3);
        expect(meta.totalGold, 4500);

        expect(await meta.purchaseExtraSkillGroup(), isTrue);
        expect(meta.unlockedSkillGroupCount, 4);
        expect(meta.isSkillGroupsMaxed, isTrue);
        expect(meta.totalGold, 2500);

        // Cannot purchase beyond 4 total groups (2 purchased extra groups)
        expect(await meta.purchaseExtraSkillGroup(), isFalse);
        expect(meta.unlockedSkillGroupCount, 4);
        expect(meta.totalGold, 2500);

        game.startNewRun(
          characterId: CharacterModel.idArturoMorgan,
          spawnInitialWave: false,
        );
        game.waveDirector.removeFromParent();
        await _pumpFrames(tester, frames: 2);

        expect(game.sessionState.skillGroups.value, hasLength(4));
        expect(game.weaponManager.unlockedGroupCount, 4);

        // Assign items explicitly into Grupo 3 (index 2) and Grupo 4 (index 3)
        expect(
          game.weaponManager.equipOrUpgradeWeapon(
            WeaponDefinition.idDinamita,
            targetGroup: 2,
          ),
          isTrue,
        );
        expect(
          game.weaponManager.equipOrUpgradePassive(
            PassiveDefinition.idWhiskyAnejo,
            targetGroup: 3,
          ),
          isTrue,
        );
        expect(game.sessionState.skillGroups.value[2], hasLength(1));
        expect(game.sessionState.skillGroups.value[3], hasLength(1));

        // Cycling groups reaches Grupo 3 and Grupo 4
        game.switchSkillGroup();
        expect(game.weaponManager.activeGroupIndex, 1);
        game.switchSkillGroup();
        expect(game.weaponManager.activeGroupIndex, 2);
        game.switchSkillGroup();
        expect(game.weaponManager.activeGroupIndex, 3);
        game.switchSkillGroup();
        expect(game.weaponManager.activeGroupIndex, 0);
      },
    );
  });
}
