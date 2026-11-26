import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'game/high_noon_game.dart';
import 'models/game_session_state.dart';
import 'models/meta_progression.dart';
import 'ui/overlays/cantina_overlay.dart';
import 'ui/overlays/character_select_overlay.dart';
import 'ui/overlays/game_over_overlay.dart';
import 'ui/overlays/hud_overlay.dart';
import 'ui/overlays/intro_splash_overlay.dart';
import 'ui/overlays/level_up_overlay.dart';
import 'ui/overlays/main_menu_overlay.dart';
import 'ui/overlays/pause_overlay.dart';
import 'ui/overlays/settings_overlay.dart';
import 'ui/theme/western_cartoon_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final metaProgression = MetaProgression();
  await metaProgression.load();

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
class HighNoonChaosApp extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'High Noon Chaos',
      debugShowCheckedModeBanner: false,
      theme: WesternCartoonTheme.themeData,
      home: Scaffold(
        body: GameWidget<HighNoonGame>(
          game: game,
          initialActiveOverlays: showIntroOnBoot
              ? const <String>[HighNoonOverlays.introSplash]
              : const <String>[HighNoonOverlays.mainMenu],
          overlayBuilderMap: <String, OverlayWidgetBuilder<HighNoonGame>>{
            HighNoonOverlays.introSplash: (context, game) =>
                IntroSplashOverlay(game: game),
            HighNoonOverlays.mainMenu: (context, game) =>
                MainMenuOverlay(game: game),
            HighNoonOverlays.characterSelect: (context, game) =>
                CharacterSelectOverlay(game: game),
            HighNoonOverlays.cantina: (context, game) =>
                CantinaOverlay(game: game),
            HighNoonOverlays.settings: (context, game) =>
                SettingsOverlay(game: game),
            HighNoonOverlays.hud: (context, game) => HudOverlay(game: game),
            HighNoonOverlays.levelUp: (context, game) =>
                LevelUpOverlay(game: game),
            HighNoonOverlays.pause: (context, game) => PauseOverlay(game: game),
            HighNoonOverlays.gameOver: (context, game) =>
                GameOverOverlay(game: game),
          },
        ),
      ),
    );
  }
}
