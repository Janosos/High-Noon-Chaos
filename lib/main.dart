import 'dart:ui' show PointerDeviceKind;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'game/high_noon_game.dart';
import 'models/game_session_state.dart';
import 'models/meta_progression.dart';
import 'services/web_visibility_stub.dart'
    if (dart.library.js_interop) 'services/web_visibility_web.dart';
import 'ui/overlays/achievements_overlay.dart';
import 'ui/overlays/auth_overlay.dart';
import 'ui/overlays/cantina_overlay.dart';
import 'ui/overlays/character_select_overlay.dart';
import 'ui/overlays/game_over_overlay.dart';
import 'ui/overlays/hud_overlay.dart';
import 'ui/overlays/intro_splash_overlay.dart';
import 'ui/overlays/leaderboard_overlay.dart';
import 'ui/overlays/level_up_overlay.dart';
import 'ui/overlays/main_menu_overlay.dart';
import 'ui/overlays/pause_overlay.dart';
import 'ui/overlays/settings_overlay.dart';
import 'ui/overlays/slot_machine_overlay.dart';
import 'ui/theme/western_cartoon_theme.dart';
import 'ui/widgets/achievement_toast_banner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final metaProgression = MetaProgression();
  final sessionState = GameSessionState();
  final game = HighNoonGame(
    metaProgression: metaProgression,
    sessionState: sessionState,
  );

  runApp(
    HighNoonChaosApp(
      game: game,
      metaProgression: metaProgression,
      sessionState: sessionState,
    ),
  );
}

/// Root Flutter application hosting [GameWidget] and reactive Western Cartoon
/// overlays (`IntroSplash`, `MainMenu`, `CharacterSelect`, `Cantina`,
/// `Settings`, `Hud`, `LevelUp`, `Pause`, `GameOver`).
///
/// Renders [IntroSplashOverlay] in a top-level [Stack] above [GameWidget] from
/// Frame #1 so Web & Desktop startup never flashes a cream scaffold background
/// or mounts a second loading screen when `GameWidget`'s async `onLoad` finishes.
class HighNoonChaosApp extends StatefulWidget {
  const HighNoonChaosApp({
    required this.game,
    required this.metaProgression,
    required this.sessionState,
    this.showIntroOnBoot = true,
    super.key,
  });

  final HighNoonGame game;
  final MetaProgression metaProgression;
  final GameSessionState sessionState;
  final bool showIntroOnBoot;

  @override
  State<HighNoonChaosApp> createState() => _HighNoonChaosAppState();
}

class _HighNoonChaosAppState extends State<HighNoonChaosApp>
    with WidgetsBindingObserver {
  static const Color _bootDarkColor = Color(0xFF140B06);
  PlatformFocusWatcher? _focusWatcher;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focusWatcher = registerPlatformFocusWatcher(
      () => widget.game.autoPauseOnFocusLost(),
    );
    widget.game.introSplashVisible.value = widget.showIntroOnBoot;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      widget.game.autoPauseOnFocusLost();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusWatcher?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant HighNoonChaosApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.game != widget.game) {
      widget.game.introSplashVisible.value = widget.showIntroOnBoot;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hostGame = widget.game;

    return MaterialApp(
      title: 'High Noon Chaos',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const WesternScrollBehavior(),
      theme: WesternCartoonTheme.themeData,
      home: Scaffold(
        backgroundColor: _bootDarkColor,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GameWidget<HighNoonGame>(
              game: hostGame,
              backgroundBuilder: (_) =>
                  const ColoredBox(color: _bootDarkColor),
              loadingBuilder: (_) => const ColoredBox(color: _bootDarkColor),
              initialActiveOverlays: widget.showIntroOnBoot
                  ? const <String>[HighNoonOverlays.introSplash]
                  : const <String>[HighNoonOverlays.mainMenu],
              overlayBuilderMap: <String, OverlayWidgetBuilder<HighNoonGame>>{
                HighNoonOverlays.introSplash: (_, _) =>
                    const SizedBox.shrink(),
                HighNoonOverlays.mainMenu: (context, game) =>
                    MainMenuOverlay(game: game),
                HighNoonOverlays.characterSelect: (context, game) =>
                    CharacterSelectOverlay(game: game),
                HighNoonOverlays.cantina: (context, game) =>
                    CantinaOverlay(game: game),
                HighNoonOverlays.slotMachine: (context, game) =>
                    SlotMachineOverlay(game: game),
                HighNoonOverlays.achievements: (context, game) =>
                    AchievementsOverlay(game: game),
                HighNoonOverlays.leaderboard: (context, game) =>
                    LeaderboardOverlay(game: game),
                HighNoonOverlays.auth: (context, game) =>
                    AuthOverlay(game: game),
                HighNoonOverlays.settings: (context, game) =>
                    SettingsOverlay(game: game),
                HighNoonOverlays.hud: (context, game) => HudOverlay(game: game),
                HighNoonOverlays.levelUp: (context, game) =>
                    LevelUpOverlay(game: game),
                HighNoonOverlays.pause: (context, game) =>
                    PauseOverlay(game: game),
                HighNoonOverlays.gameOver: (context, game) =>
                    GameOverOverlay(game: game),
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: hostGame.introSplashVisible,
              builder: (context, visible, _) {
                if (!visible) {
                  return const SizedBox.shrink();
                }
                return Positioned.fill(
                  child: IntroSplashOverlay(game: hostGame),
                );
              },
            ),
            Positioned.fill(
              child: AchievementToastBanner(
                service: hostGame.achievementService,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Enables smooth drag scrolling across touch, mouse, trackpad, and stylus on
/// Mobile, Tablet, Web, and Desktop PC.
class WesternScrollBehavior extends MaterialScrollBehavior {
  const WesternScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };
}
