import 'dart:convert';
import 'dart:io';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:high_noon_chaos/audio/western_audio_service.dart';
import 'package:high_noon_chaos/game/high_noon_game.dart';
import 'package:high_noon_chaos/main.dart';
import 'package:high_noon_chaos/models/character_model.dart';
import 'package:high_noon_chaos/models/game_session_state.dart';
import 'package:high_noon_chaos/models/meta_progression.dart';
import 'package:high_noon_chaos/models/weapon_model.dart';
import 'package:high_noon_chaos/services/supabase_http_stub.dart';
import 'package:high_noon_chaos/services/supabase_ranking_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockServerTransport implements SupabaseHttpTransport {
  final List<Map<String, dynamic>> submittedRuns = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> savedProgressPayloads =
      <Map<String, dynamic>>[];
  final Map<String, Map<String, dynamic>> profilesByUsername =
      <String, Map<String, dynamic>>{};

  @override
  String? get sameOriginApiBase => 'https://high-noon-chaos.vercel.app';

  @override
  Map<String, String> readLocalPublicEnv() => const <String, String>{};

  @override
  Future<SupabaseHttpResponse> send({
    required String method,
    required String url,
    Map<String, String> headers = const <String, String>{},
    String? body,
  }) async {
    final uri = Uri.parse(url);

    if (uri.path == '/api/public-config') {
      return SupabaseHttpResponse(
        statusCode: 200,
        body: jsonEncode(<String, Object>{
          'configured': true,
          'supabaseUrl': 'https://example-project.internal',
          'supabaseAnonKey': 'public-anon-test-key',
        }),
      );
    }

    if (uri.path == '/api/auth/register' && method == 'POST') {
      final req = jsonDecode(body ?? '{}') as Map<String, dynamic>;
      final username = req['username']?.toString() ?? '';
      final email = req['email']?.toString() ?? '';
      final key = username.toLowerCase();

      if (profilesByUsername.containsKey(key)) {
        return const SupabaseHttpResponse(
          statusCode: 409,
          body: '{"code":"HNC-AUTH-004","error":"HNC-AUTH-004"}',
        );
      }

      final uid = 'uid_${profilesByUsername.length + 1}';
      final profile = <String, dynamic>{
        'id': uid,
        'username': username,
        'favorite_character_id': 'arturo_morgan',
        'favorite_character_name': 'Arthur Morgan',
        'survival_character_id': 'arturo_morgan',
        'survival_character_name': 'Arthur Morgan',
        'survival_run_max_level': 1,
        'best_survival_seconds': 0,
        'best_run_kills': 0,
        'best_player_level': 1,
        'total_kills': 0,
        'total_coins': 0,
        'total_runs': 0,
        'total_victories': 0,
        'unlocked_characters_count': 1,
        'achievements_unlocked_count': 0,
        'cloud_save_data': <String, Object>{},
      };
      profilesByUsername[key] = profile;

      return SupabaseHttpResponse(
        statusCode: 200,
        body: jsonEncode(<String, Object>{
          'accessToken': 'jwt_for_$uid',
          'refreshToken': 'refresh_$uid',
          'expiresAt':
              (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 3600,
          'user': <String, String>{
            'id': uid,
            'email': email,
            'username': username,
          },
          'profile': profile,
        }),
      );
    }

    if (uri.path == '/api/auth/login' && method == 'POST') {
      final req = jsonDecode(body ?? '{}') as Map<String, dynamic>;
      final identifier = (req['identifier'] ?? req['email'] ?? '')
          .toString()
          .toLowerCase();
      final prof = profilesByUsername[identifier];
      if (prof == null) {
        return const SupabaseHttpResponse(
          statusCode: 401,
          body: '{"code":"HNC-AUTH-006","error":"HNC-AUTH-006"}',
        );
      }
      final uid = prof['id'].toString();
      return SupabaseHttpResponse(
        statusCode: 200,
        body: jsonEncode(<String, Object>{
          'accessToken': 'jwt_for_$uid',
          'refreshToken': 'refresh_$uid',
          'expiresAt':
              (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 3600,
          'user': <String, String>{
            'id': uid,
            'email': '$identifier@saloon.test',
            'username': prof['username'].toString(),
          },
          'profile': prof,
        }),
      );
    }

    if (uri.path == '/api/auth/logout' && method == 'POST') {
      return const SupabaseHttpResponse(statusCode: 200, body: '{"ok":true}');
    }

    if (uri.path == '/api/progress/sync' && method == 'POST') {
      final req = jsonDecode(body ?? '{}') as Map<String, dynamic>;
      final cloud =
          req['cloudSaveData'] as Map<String, dynamic>? ?? <String, dynamic>{};
      savedProgressPayloads.add(cloud);
      final auth = headers['Authorization'] ?? '';
      final uid = auth.startsWith('Bearer jwt_for_')
          ? auth.substring('Bearer jwt_for_'.length)
          : '';
      final targetProfile = profilesByUsername.values.firstWhere(
        (p) => p['id'] == uid,
        orElse: () => profilesByUsername.values.first,
      );
      targetProfile['cloud_save_data'] = Map<String, dynamic>.from(cloud);
      targetProfile['total_coins'] = cloud['totalGold'] ?? 0;
      return SupabaseHttpResponse(
        statusCode: 200,
        body: jsonEncode(<String, Object>{
          'ok': true,
          'profile': targetProfile,
        }),
      );
    }

    if (uri.path == '/api/runs/submit' && method == 'POST') {
      final auth = headers['Authorization'] ?? '';
      if (!auth.startsWith('Bearer jwt_for_')) {
        return const SupabaseHttpResponse(
          statusCode: 401,
          body: '{"code":"HNC-RUN-001","error":"HNC-RUN-001"}',
        );
      }
      final uid = auth.substring('Bearer jwt_for_'.length);
      final payload = jsonDecode(body ?? '{}') as Map<String, dynamic>;
      submittedRuns.add(payload);

      final kills = (payload['kills'] as num?)?.toInt() ?? 0;
      final survival = (payload['survivalSeconds'] as num?)?.toDouble() ?? 0.0;
      final lvl = (payload['playerLevel'] as num?)?.toInt() ?? 1;
      final gold = (payload['goldEarned'] as num?)?.toInt() ?? 0;
      final targetProfile = profilesByUsername.values.firstWhere(
        (p) => p['id'] == uid,
        orElse: () => profilesByUsername.values.first,
      );
      targetProfile['best_survival_seconds'] = survival;
      targetProfile['survival_character_id'] = payload['characterId'];
      targetProfile['survival_character_name'] = payload['characterName'];
      targetProfile['survival_run_max_level'] = lvl;
      targetProfile['total_kills'] = kills;
      targetProfile['total_coins'] = gold;
      targetProfile['total_runs'] = 1;

      return SupabaseHttpResponse(
        statusCode: 200,
        body: jsonEncode(<String, Object>{
          'ok': true,
          'runId': 'run_001',
          'globalRank': 1,
          'profile': targetProfile,
        }),
      );
    }

    if (uri.path == '/api/leaderboard' && method == 'GET') {
      final entries = List<Map<String, Object>>.generate(50, (i) {
        final rank = i + 1;
        return <String, Object>{
          'rank': rank,
          'userId': i == 0 ? 'uid_1' : 'uid_${rank + 10}',
          'username': i == 0 ? 'janosos_west' : 'outlaw_$rank',
          'favoriteCharacterId': 'arturo_morgan',
          'favoriteCharacterName': 'Arthur Morgan',
          'survivalCharacterId': 'polt_galan',
          'survivalCharacterName': 'Colt',
          'survivalRunMaxLevel': i == 0 ? 27 : (80 - i),
          'bestSurvivalSeconds': 600.0 - (i * 5),
          'bestRunKills': 420 - (i * 4),
          'bestPlayerLevel': 27,
          'totalKills': 1800 - (i * 20),
          'totalCoins': 9500 - (i * 100),
          'totalRuns': 12,
          'totalVictories': 2,
          'unlockedCharactersCount': 15,
          'achievementsUnlockedCount': 9,
        };
      });
      return SupabaseHttpResponse(
        statusCode: 200,
        body: jsonEncode(<String, Object>{
          'sort': uri.queryParameters['sort'] ?? 'survival',
          'entries': entries,
        }),
      );
    }

    return const SupabaseHttpResponse(statusCode: 404, body: '{}');
  }
}

class _Phase7HarnessGame extends HighNoonGame {
  _Phase7HarnessGame({
    required super.metaProgression,
    required super.sessionState,
    required super.rankingService,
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
    await rankingService.initialize();
  }
}

void main() {
  group('Phase 7 Auth, Error Codes, Cloud Save, Auto-Pause & 3 Rankings', () {
    test(
      'Enforces non-duplicate username with HNC error codes (zero Supabase mentions), saves cloud progress, and loads Top 50',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final transport = _MockServerTransport();
        final service = SupabaseRankingService(transport: transport);
        await service.initialize();

        expect(service.isAuthenticated, isFalse);

        // Register with unique username
        final registered = await service.register(
          username: 'janosos_west',
          email: 'janosos@saloon.test',
          password: 'secretPassword123',
        );
        expect(registered, isTrue);
        expect(service.isAuthenticated, isTrue);
        expect(service.currentUser?.username, 'janosos_west');

        // Duplicate username rejected with HNC-AUTH-004 and ZERO mention of Supabase!
        final dupService = SupabaseRankingService(transport: transport);
        await dupService.initialize();
        final dupResult = await dupService.register(
          username: 'JANOSOS_WEST',
          email: 'other@saloon.test',
          password: 'secretPassword123',
        );
        expect(dupResult, isFalse);
        expect(dupService.authError, 'Código de error: HNC-AUTH-004');
        expect(
          dupService.authError!.toLowerCase().contains('supabase'),
          isFalse,
        );

        // Logout & Login by username
        await service.logout();
        expect(service.isAuthenticated, isFalse);

        final badLogin = await service.login(
          identifier: 'nobody_here',
          password: 'wrong',
        );
        expect(badLogin, isFalse);
        expect(service.authError, 'Código de error: HNC-AUTH-006');

        final loggedIn = await service.login(
          identifier: 'janosos_west',
          password: 'secretPassword123',
        );
        expect(loggedIn, isTrue);
        expect(service.currentUser?.username, 'janosos_west');

        // Save cross-platform progress
        final cloudSaved = await service.saveCloudProgress(<String, dynamic>{
          'totalGold': 1450,
          'unlockedCharacters': <String>['arturo_morgan', 'polt_galan'],
        });
        expect(cloudSaved, isTrue);
        expect(transport.savedProgressPayloads, hasLength(1));

        // Fetch Top 50 across Supervivencia, Bajas, and Monedas
        await service.fetchTop50(sortBy: LeaderboardSortBy.survival);
        expect(service.top50, hasLength(50));
        expect(service.top50.first.survivalCharacterName, 'Colt');
        expect(service.top50.first.survivalRunMaxLevel, 27);

        await service.fetchTop50(sortBy: LeaderboardSortBy.coins);
        expect(service.top50.first.totalCoins, 9500);
      },
    );

    testWidgets(
      'AuthOverlay, GUARDAR PROGRESO, Supervivencia/Bajas/Monedas tabs, and Auto-Pause work cleanly with ZERO overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final meta = MetaProgression();
        await meta.load();
        await meta.addGold(777);

        final charCatalog = CharacterCatalog.fromJsonString(
          File('assets/data/characters.json').readAsStringSync(),
        );
        final weaponCatalog = WeaponCatalog.fromJsonString(
          File('assets/data/weapons_evolutions.json').readAsStringSync(),
        );

        final transport = _MockServerTransport();
        final rankingService = SupabaseRankingService(transport: transport);
        await rankingService.initialize();

        final session = GameSessionState();
        final game = _Phase7HarnessGame(
          metaProgression: meta,
          sessionState: session,
          rankingService: rankingService,
          preloadedCharacters: charCatalog,
          preloadedWeapons: weaponCatalog,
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
        await tester.pump(const Duration(milliseconds: 50));

        // Verify guest AuthOverlay copy ("inicia sesión para guardar tu progreso automáticamente" & "USERNAME" without "(ÚNICO)")
        game.openAuth();
        await tester.pump();
        expect(
          find.text('inicia sesión para guardar tu progreso automáticamente'),
          findsOneWidget,
        );
        await tester.tap(find.text('REGISTRARSE'));
        await tester.pump();
        expect(find.text('USERNAME'), findsOneWidget);
        expect(find.text('USERNAME (ÚNICO)'), findsNothing);

        // Register & verify signed-in view has "GUARDAR PROGRESO" button
        await rankingService.register(
          username: 'janosos_west',
          email: 'janosos@saloon.test',
          password: 'secretPassword123',
        );
        await tester.pump();
        expect(find.text('GUARDAR PROGRESO'), findsOneWidget);
        await tester.tap(find.text('GUARDAR PROGRESO'));
        await tester.pump();
        expect(transport.savedProgressPayloads, isNotEmpty);
        expect(tester.takeException(), isNull);

        // Open LeaderboardOverlay: verify deleted subtitle is gone & 3 tabs (SUPERVIVENCIA, BAJAS, MONEDAS) render exact fields
        game.openLeaderboard();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.text('Los 50 forajidos más letales registrados en el Saloon'),
          findsNothing,
        );
        expect(find.text('SUPERVIVENCIA'), findsOneWidget);
        expect(find.text('BAJAS'), findsOneWidget);
        expect(find.text('MONEDAS'), findsOneWidget);
        expect(find.text('PUNTOS'), findsNothing);
        // Survival shows character name + max level
        expect(find.textContaining('Colt • Nivel máx. 27'), findsOneWidget);

        // Switch to BAJAS -> character name & max level hidden, only username + photo + kills
        await tester.tap(find.text('BAJAS'));
        await tester.pump();
        expect(find.textContaining('Colt • Nivel máx.'), findsNothing);
        expect(find.text('janosos_west'), findsWidgets);

        // Switch to MONEDAS -> only username + photo + coins
        await tester.tap(find.text('MONEDAS'));
        await tester.pump();
        expect(find.text('9500'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Start a run and verify Auto-Pause when app switches screen/tab (AppLifecycleState.paused)
        game.startRun(spawnInitialWave: false);
        await tester.pump();
        expect(session.phase.value, GameRunPhase.playing);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(session.phase.value, GameRunPhase.paused);
        expect(game.overlays.isActive(HighNoonOverlays.pause), isTrue);

        // Return app to foreground and resume, then trigger GameOver -> verifies run stats + cloudSaveData submitted
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        game.resumeRun();
        session.advanceClock(125.0);
        session.recordKill(count: 64);
        session.addRunGold(180);
        await game.triggerGameOver(victory: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(transport.submittedRuns, hasLength(1));
        expect(transport.submittedRuns.first['kills'], 64);
        expect(
          find.textContaining('Partida guardada en el Ranking'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'Boot reload and new-device cloud login restore achievements persistently without firing duplicate unlock sounds or toasts',
      () async {
        // 1. Simulate reopening app (Windows / PWA) with saved career stats
        SharedPreferences.setMockInitialValues(<String, Object>{
          'hnc_total_kills': 620,
          'hnc_best_survival_seconds': 310.0,
          'hnc_total_slot_spins': 30,
          'hnc_unlocked_achievements': <String>[
            'primera_baja',
            'leyenda_gatillo_500',
            'sobrevive_90s',
            'sobrevive_3m',
            'sobrevive_5m',
            'primer_giro',
            'apostador_25',
          ],
        });
        WesternAudioService.instance.resetDebugCounters();

        final bootMeta = MetaProgression();
        final bootSession = GameSessionState();
        final bootGame = HighNoonGame(
          metaProgression: bootMeta,
          sessionState: bootSession,
          rankingService: SupabaseRankingService(
            transport: _MockServerTransport(),
          ),
        );
        // Touch achievementService before load (mirrors AchievementToastBanner on Frame #1)
        expect(bootGame.achievementService.activeToast.value, isNull);

        await bootGame.achievementService.runWithToastsSuppressed(() async {
          await bootGame.achievementService.load();
          await bootMeta.load();
          bootGame.achievementService.evaluateAll();
          bootGame.achievementService.clearPendingToasts();
        });

        expect(bootGame.achievementService.isUnlocked('primera_baja'), isTrue);
        expect(
          bootGame.achievementService.isUnlocked('leyenda_gatillo_500'),
          isTrue,
        );
        expect(bootGame.achievementService.isUnlocked('sobrevive_5m'), isTrue);
        expect(bootGame.achievementService.isUnlocked('apostador_25'), isTrue);
        expect(bootGame.achievementService.activeToast.value, isNull);
        expect(
          WesternAudioService.instance
              .debugPlayedCounts[WesternSfxCue.achievementUnlock],
          isNull,
        );

        // 2. Simulate logging into existing account on a brand-new device (empty SharedPreferences)
        SharedPreferences.setMockInitialValues(<String, Object>{});
        WesternAudioService.instance.resetDebugCounters();

        final transport = _MockServerTransport();
        transport.profilesByUsername['veteran_cowboy'] = <String, dynamic>{
          'id': 'uid_vet',
          'username': 'veteran_cowboy',
          'favorite_character_id': 'jinete_calavera',
          'best_survival_seconds': 615.0,
          'total_kills': 900,
          'total_coins': 4200,
          'total_runs': 18,
          'total_bosses_defeated': 3,
          'total_weapons_evolved': 2,
          'cloud_save_data': <String, dynamic>{
            'totalGold': 1800,
            'totalSlotSpins': 28,
            'bestSurvivalSeconds': 615.0,
            'totalKills': 900,
            'unlockedCharacters': <String>[
              'arturo_morgan',
              'jinete_calavera',
            ],
            'unlockedAchievements': <String>[
              'primera_baja',
              'leyenda_gatillo_500',
              'mata_jefe',
              'sobrevive_10m',
              'primera_evolucion',
              'primer_giro',
              'apostador_25',
              'mito_legendario',
            ],
            'totalBossesDefeated': 3,
            'totalWeaponsEvolved': 2,
          },
        };

        final newDeviceMeta = MetaProgression();
        await newDeviceMeta.load();
        final newDeviceSession = GameSessionState();
        final newDeviceRanking = SupabaseRankingService(transport: transport);
        final newDeviceGame = HighNoonGame(
          metaProgression: newDeviceMeta,
          sessionState: newDeviceSession,
          rankingService: newDeviceRanking,
        );
        await newDeviceGame.achievementService.load();
        await newDeviceRanking.initialize();

        final loggedIn = await newDeviceRanking.login(
          identifier: 'veteran_cowboy',
          password: 'secretPassword123',
        );
        expect(loggedIn, isTrue);

        // Verify all cloud & derived achievements unlocked with ZERO toast/audio spam
        expect(
          newDeviceGame.achievementService.isUnlocked('sobrevive_10m'),
          isTrue,
        );
        expect(
          newDeviceGame.achievementService.isUnlocked('mata_jefe'),
          isTrue,
        );
        expect(
          newDeviceGame.achievementService.isUnlocked('mito_legendario'),
          isTrue,
        );
        expect(newDeviceGame.achievementService.activeToast.value, isNull);
        expect(
          WesternAudioService.instance
              .debugPlayedCounts[WesternSfxCue.achievementUnlock],
          isNull,
        );

        // Verify achievements were persisted to SharedPreferences on the new device
        final prefs = await SharedPreferences.getInstance();
        final persistedIds =
            prefs.getStringList('hnc_unlocked_achievements') ?? const <String>[];
        expect(persistedIds, contains('sobrevive_10m'));
        expect(persistedIds, contains('mata_jefe'));
        expect(persistedIds, contains('mito_legendario'));
      },
    );

    test(
      'Account switching isolates progress so logging out and entering a new account never leaks previous account progress, while LevelUp ducks music and SFX burst limiter throttles horde spam',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        WesternAudioService.instance.resetDebugCounters();

        final charCatalog = CharacterCatalog.fromJsonString(
          File('assets/data/characters.json').readAsStringSync(),
        );
        final weaponCatalog = WeaponCatalog.fromJsonString(
          File('assets/data/weapons_evolutions.json').readAsStringSync(),
        );

        final meta = MetaProgression();
        await meta.load();
        final session = GameSessionState();
        final transport = _MockServerTransport();
        final ranking = SupabaseRankingService(transport: transport);
        final game = HighNoonGame(
          metaProgression: meta,
          sessionState: session,
          rankingService: ranking,
        )
          ..characterCatalog = charCatalog
          ..weaponCatalog = weaponCatalog;
        await game.achievementService.load();
        await ranking.initialize();

        // 1. Guest earns local progress (2500 gold, unlocks Woody, buys Grupo 3 for 2000g)
        await meta.addGold(2500);
        await meta.unlockCharacterFromSlot(CharacterModel.idComisarioLeno);
        expect(await meta.purchaseExtraSkillGroup(), isTrue);
        expect(meta.totalGold, 500);
        expect(meta.unlockedSkillGroupCount, 3);
        expect(
          meta.isCharacterUnlocked(CharacterModel.idComisarioLeno),
          isTrue,
        );

        // 2. Register Account A ("vaquero_uno") and save progress -> claims guest progress
        expect(
          await ranking.register(
            username: 'vaquero_uno',
            email: 'uno@saloon.test',
            password: 'secretPassword123',
          ),
          isTrue,
        );
        expect(await game.saveCloudProgress(), isTrue);
        expect(meta.boundAccountUserId, ranking.currentUser!.id);

        // 3. Logout from Account A -> local progress is wiped cleanly
        await ranking.logout();
        expect(ranking.isAuthenticated, isFalse);
        expect(meta.totalGold, 0);
        expect(meta.unlockedSkillGroupCount, 2);
        expect(
          meta.isCharacterUnlocked(CharacterModel.idComisarioLeno),
          isFalse,
        );
        expect(meta.boundAccountUserId, isNull);

        // 4. Register Account B ("vaquero_dos") and save progress -> Account A's progress does NOT leak!
        expect(
          await ranking.register(
            username: 'vaquero_dos',
            email: 'dos@saloon.test',
            password: 'secretPassword123',
          ),
          isTrue,
        );
        expect(await game.saveCloudProgress(), isTrue);
        expect(meta.totalGold, 0);
        expect(meta.unlockedSkillGroupCount, 2);
        expect(
          meta.isCharacterUnlocked(CharacterModel.idComisarioLeno),
          isFalse,
        );
        final accountBCloud =
            transport.profilesByUsername['vaquero_dos']!['cloud_save_data']
                as Map<String, dynamic>;
        expect(accountBCloud['totalGold'], 0);
        expect(accountBCloud['extraSkillGroups'], 0);
        expect(
          accountBCloud['unlockedCharacters'],
          isNot(contains(CharacterModel.idComisarioLeno)),
        );

        // 5. Logout of Account B and login back to Account A -> Account A's progress restores!
        await ranking.logout();
        expect(
          await ranking.login(
            identifier: 'vaquero_uno',
            password: 'secretPassword123',
          ),
          isTrue,
        );
        expect(meta.totalGold, 500);
        expect(meta.unlockedSkillGroupCount, 3);
        expect(
          meta.isCharacterUnlocked(CharacterModel.idComisarioLeno),
          isTrue,
        );

        // 6. Verify non-run menu music, duel music, LevelUp concentration ducking, and SFX burst limiter
        game.showMainMenu();
        expect(
          WesternAudioService.instance.activeMusicTrack,
          WesternMusicTrack.saloonMenu,
        );
        expect(WesternAudioService.instance.isConcentrationDucked, isFalse);

        game.startRun(spawnInitialWave: false);
        expect(
          WesternAudioService.instance.activeMusicTrack,
          WesternMusicTrack.desertDuel,
        );
        final normalMusicVol =
            WesternAudioService.instance.effectiveMusicVolume;
        expect(normalMusicVol, greaterThan(0.5));

        final choices = game.progressionManager.generateUpgradeChoices();
        game.presentLevelUp(choices);
        expect(WesternAudioService.instance.isConcentrationDucked, isTrue);
        expect(
          WesternAudioService.instance.effectiveMusicVolume,
          lessThan(normalMusicVol * 0.4),
        );

        game.selectUpgradeChoice(choices.first, targetGroup: 0);
        expect(WesternAudioService.instance.isConcentrationDucked, isFalse);
        expect(
          WesternAudioService.instance.effectiveMusicVolume,
          closeTo(normalMusicVol, 0.001),
        );

        // 7. Heavy horde SFX burst: 40 simultaneous enemy-hit/defeat/pickup triggers are capped cleanly
        WesternAudioService.instance.resetDebugCounters();
        for (var i = 0; i < 20; i++) {
          WesternAudioService.instance.playEnemyDefeated(isBoss: false);
          WesternAudioService.instance.playXpCollected();
        }
        final totalBurstPlayed = WesternAudioService.instance.debugPlayedCounts
            .values
            .fold<int>(0, (sum, v) => sum + v);
        expect(totalBurstPlayed, lessThanOrEqualTo(5));
      },
    );
  });
}
