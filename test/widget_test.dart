import 'dart:io';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/assets/asset_paths.dart';
import 'package:high_noon_chaos/game/high_noon_game.dart';
import 'package:high_noon_chaos/game/pools/object_pool.dart';
import 'package:high_noon_chaos/main.dart';
import 'package:high_noon_chaos/models/character_model.dart';
import 'package:high_noon_chaos/models/enemy_model.dart';
import 'package:high_noon_chaos/models/game_session_state.dart';
import 'package:high_noon_chaos/models/meta_progression.dart';
import 'package:high_noon_chaos/models/weapon_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DummyPooledEntity extends PositionComponent with Poolable {
  int acquireCalls = 0;
  int releaseCalls = 0;

  @override
  void onAcquire() {
    acquireCalls += 1;
  }

  @override
  void onRelease() {
    releaseCalls += 1;
  }
}

void main() {
  test('AssetPaths normalizes Flame and Flutter paths consistently', () {
    expect(
      AssetPaths.flamePath('assets/images/ui/logo_high_noon_chaos.png'),
      'ui/logo_high_noon_chaos.png',
    );
    expect(
      AssetPaths.flamePath(AssetPaths.bullet),
      'weapons/projectiles/bullet.png',
    );
    expect(
      AssetPaths.flutterPath(AssetPaths.logoHighNoonChaos),
      'assets/images/ui/logo_high_noon_chaos.png',
    );
    expect(
      AssetPaths.flutterPath(AssetPaths.creatorAvatar),
      'assets/images/ui/creator_janosos.png',
    );
    expect(AssetPaths.allImages.length, 79);
  });

  test('CharacterCatalog (all 7 playable) and WeaponCatalog parse JSON contracts cleanly', () {
    final charactersRaw = File('assets/data/characters.json').readAsStringSync();
    final charCatalog = CharacterCatalog.fromJsonString(charactersRaw);
    expect(charCatalog.all.length, 7);
    expect(charCatalog.playableMvp.length, 7);
    expect(charCatalog.expansionRoster, isEmpty);
    expect(
      charCatalog.byId(CharacterModel.idArturoMorgan).unlockCost,
      0,
    );
    expect(
      charCatalog.byId(CharacterModel.idComisarioLeno).unlockCost,
      250,
    );
    expect(
      charCatalog.byId(CharacterModel.idTipoSinApodo).unlockCost,
      500,
    );
    expect(
      charCatalog.byId(CharacterModel.idYangoDesencadenado).unlockCost,
      750,
    );
    expect(
      charCatalog.byId(CharacterModel.idGringoCamaleon).unlockCost,
      900,
    );
    expect(
      charCatalog.byId(CharacterModel.idMariachiSolitario).unlockCost,
      1100,
    );
    expect(
      charCatalog.byId(CharacterModel.idJineteCalavera).unlockCost,
      1500,
    );

    final weaponsRaw =
        File('assets/data/weapons_evolutions.json').readAsStringSync();
    final weaponCatalog = WeaponCatalog.fromJsonString(weaponsRaw);
    expect(weaponCatalog.starterWeapons.length, 7);
    expect(weaponCatalog.combinableBaseWeapons.length, 4);
    expect(weaponCatalog.evolvedWeapons.length, 4);
    expect(weaponCatalog.passives.length, 8);
    expect(weaponCatalog.evolutions.length, 4);

    final ready = weaponCatalog.findReadyEvolutions(
      weaponLevels: <String, int>{WeaponDefinition.idDinamita: 5},
      passiveLevels: <String, int>{PassiveDefinition.idRelojBolsillo: 1},
    );
    expect(ready.single.evolvedWeaponId, WeaponDefinition.idC4SigloXix);
    expect(EnemyCatalog.all.length, 7);
  });

  test('EntityPool recycles Poolable components in O(1) without reallocating', () {
    final pool = EntityPool<_DummyPooledEntity>(
      name: 'dummy_pool',
      factory: _DummyPooledEntity.new,
      initialCapacity: 4,
    );
    expect(pool.totalCreated, 4);
    expect(pool.availableCount, 4);

    final entity = pool.acquire();
    expect(entity.isPooledActive, isTrue);
    expect(entity.acquireCalls, 1);
    expect(pool.activeCount, 1);
    expect(pool.availableCount, 3);

    expect(pool.release(entity), isTrue);
    expect(entity.isPooledActive, isFalse);
    expect(entity.releaseCalls, 1);
    expect(pool.metrics.reuseRatio, 1.0);
    expect(pool.totalCreated, 4);
  });

  testWidgets('HighNoonChaosApp shows Creator Intro (JANOSOS) first, then transitions to MainMenu', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final meta = MetaProgression();
    await meta.load();
    final session = GameSessionState();
    final game = HighNoonGame(metaProgression: meta, sessionState: session);

    await tester.runAsync(() async {
      game.images.prefix = AssetPaths.flameImagesPrefix;
      final loaded = await AssetPaths.preloadAvailableFlameImages(game.images);
      expect(loaded, AssetPaths.gameplayFlameImages.length);
    });

    await tester.pumpWidget(
      HighNoonChaosApp(
        game: game,
        metaProgression: meta,
        sessionState: session,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // IntroSplashOverlay active as loading screen with subtle Creator badge
    expect(game.overlays.isActive(HighNoonOverlays.introSplash), isTrue);
    expect(find.text('CREADOR Y DESARROLLADOR'), findsOneWidget);
    expect(find.text('Janosos'), findsOneWidget);

    // Tap anywhere on IntroSplashOverlay -> transitions cleanly to MainMenuOverlay!
    await tester.tap(find.text('Janosos'));
    await tester.pump();

    expect(game.overlays.isActive(HighNoonOverlays.introSplash), isFalse);
    expect(game.overlays.isActive(HighNoonOverlays.mainMenu), isTrue);
    expect(find.text('HIGH NOON CHAOS'), findsOneWidget);
    expect(find.text('JUGAR DUELO'), findsOneWidget);
  });
}
