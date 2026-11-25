import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'game/high_noon_game.dart';
import 'models/character_model.dart';
import 'models/game_session_state.dart';
import 'models/meta_progression.dart';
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
/// overlays (`MainMenu`, `CharacterSelect`, `Cantina`, `Settings`, `Hud`,
/// `LevelUp`, `Pause`, `GameOver`).
class HighNoonChaosApp extends StatelessWidget {
  const HighNoonChaosApp({
    required this.game,
    required this.metaProgression,
    required this.sessionState,
    super.key,
  });

  final HighNoonGame game;
  final MetaProgression metaProgression;
  final GameSessionState sessionState;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'High Noon Chaos',
      debugShowCheckedModeBanner: false,
      theme: WesternCartoonTheme.themeData,
      home: Scaffold(
        body: GameWidget<HighNoonGame>(
          game: game,
          initialActiveOverlays: const <String>[HighNoonOverlays.mainMenu],
          overlayBuilderMap: <String, OverlayWidgetBuilder<HighNoonGame>>{
            HighNoonOverlays.mainMenu: (context, game) =>
                _BootstrapMainMenuOverlay(game: game),
            HighNoonOverlays.characterSelect: (context, game) =>
                _BootstrapCharacterSelectOverlay(game: game),
            HighNoonOverlays.cantina: (context, game) =>
                _BootstrapCantinaOverlay(game: game),
            HighNoonOverlays.settings: (context, game) =>
                _BootstrapSettingsOverlay(game: game),
            HighNoonOverlays.hud: (context, game) =>
                _BootstrapHudOverlay(game: game),
            HighNoonOverlays.levelUp: (context, game) =>
                _BootstrapLevelUpOverlay(game: game),
            HighNoonOverlays.pause: (context, game) =>
                _BootstrapPauseOverlay(game: game),
            HighNoonOverlays.gameOver: (context, game) =>
                _BootstrapGameOverOverlay(game: game),
          },
        ),
      ),
    );
  }
}

class _BootstrapMainMenuOverlay extends StatelessWidget {
  const _BootstrapMainMenuOverlay({required this.game});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: game.metaProgression,
      builder: (context, _) {
        final hero = game.selectedCharacter;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                WesternCartoonTheme.sunsetOrange,
                WesternCartoonTheme.desertSandMid,
                WesternCartoonTheme.saloonWoodDark,
              ],
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: WesternCartoonTheme.wantedPosterDecoration(),
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'HIGH NOON CHAOS',
                      textAlign: TextAlign.center,
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: 34,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Vaquero: ${hero.name} • Oro: ${game.metaProgression.totalGold}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: WesternCartoonTheme.inkBlack,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 22),
                    WesternPlankButton(
                      label: 'JUGAR DUELO',
                      icon: Icons.play_arrow_rounded,
                      fillColor: WesternCartoonTheme.cactusGreen,
                      width: double.infinity,
                      onPressed: game.startRun,
                    ),
                    const SizedBox(height: 12),
                    WesternPlankButton(
                      label: 'SE BUSCA (VAQUEROS)',
                      icon: Icons.person_search_rounded,
                      width: double.infinity,
                      onPressed: game.openCharacterSelect,
                    ),
                    const SizedBox(height: 12),
                    WesternPlankButton(
                      label: 'LA CANTINA (MEJORAS)',
                      icon: Icons.local_bar_rounded,
                      width: double.infinity,
                      onPressed: game.openCantina,
                    ),
                    const SizedBox(height: 12),
                    WesternPlankButton(
                      label: 'AJUSTES',
                      icon: Icons.tune_rounded,
                      width: double.infinity,
                      onPressed: game.openSettings,
                    ),
                  ],
                ),
              ),
            ),
          ),
          ),
        );
      },
    );
  }
}

class _BootstrapCharacterSelectOverlay extends StatelessWidget {
  const _BootstrapCharacterSelectOverlay({required this.game});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: game.metaProgression,
      builder: (context, _) {
        final heroes = game.characterCatalog.playableMvp;
        return ColoredBox(
          color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.85),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(24),
                decoration: WesternCartoonTheme.wantedPosterDecoration(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'CARTELES SE BUSCA',
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final CharacterModel hero in heroes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: WesternPlankButton(
                          width: double.infinity,
                          fillColor:
                              game.metaProgression.selectedCharacterId ==
                                  hero.id
                              ? WesternCartoonTheme.cactusGreen
                              : WesternCartoonTheme.saloonWoodMid,
                          label: game.metaProgression.isCharacterUnlocked(
                            hero.id,
                          )
                              ? '${hero.name} (${hero.passive.name})'
                              : '${hero.name} — Desbloquear (${hero.unlockCost} Oro)',
                          onPressed: () async {
                            if (game.metaProgression.isCharacterUnlocked(
                              hero.id,
                            )) {
                              await game.metaProgression.selectCharacter(
                                hero.id,
                              );
                            } else {
                              await game.metaProgression.unlockCharacter(hero);
                            }
                          },
                        ),
                      ),
                    const SizedBox(height: 8),
                    WesternPlankButton(
                      label: 'VOLVER AL SALOON',
                      onPressed: game.showMainMenu,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BootstrapCantinaOverlay extends StatelessWidget {
  const _BootstrapCantinaOverlay({required this.game});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: game.metaProgression,
      builder: (context, _) {
        return ColoredBox(
          color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.88),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(24),
                decoration: WesternCartoonTheme.wantedPosterDecoration(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'LA CANTINA • ORO: ${game.metaProgression.totalGold}',
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: 26,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final upgrade in CantinaUpgradeType.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: WesternPlankButton(
                          width: double.infinity,
                          label:
                              '${upgrade.statLabel} (Nvl ${game.metaProgression.cantinaLevel(upgrade)}/${upgrade.maxLevel}) '
                              '— ${game.metaProgression.isCantinaMaxed(upgrade) ? "MÁX" : "${game.metaProgression.nextCantinaUpgradeCost(upgrade)} Oro"}',
                          onPressed:
                              game.metaProgression.canAffordCantinaUpgrade(
                                upgrade,
                              )
                              ? () => game.metaProgression.upgradeCantinaStat(
                                  upgrade,
                                )
                              : null,
                        ),
                      ),
                    const SizedBox(height: 10),
                    WesternPlankButton(
                      label: 'VOLVER',
                      onPressed: game.showMainMenu,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BootstrapSettingsOverlay extends StatelessWidget {
  const _BootstrapSettingsOverlay({required this.game});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: game.metaProgression,
      builder: (context, _) {
        final settings = game.metaProgression.settings;
        return ColoredBox(
          color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.85),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              decoration: WesternCartoonTheme.wantedPosterDecoration(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'AJUSTES',
                    style: WesternCartoonTheme.outlinedDisplayStyle(
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 14),
                  WesternPlankButton(
                    width: double.infinity,
                    label:
                        'Screen Shake: ${settings.screenShakeEnabled ? "SÍ" : "NO"}',
                    onPressed: () => game.metaProgression.updateSettings(
                      settings.copyWith(
                        screenShakeEnabled: !settings.screenShakeEnabled,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  WesternPlankButton(
                    width: double.infinity,
                    label:
                        'Números de Daño: ${settings.showDamageNumbers ? "SÍ" : "NO"}',
                    onPressed: () => game.metaProgression.updateSettings(
                      settings.copyWith(
                        showDamageNumbers: !settings.showDamageNumbers,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  WesternPlankButton(
                    label: 'CERRAR',
                    onPressed: game.closeSubMenuOverlay,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BootstrapHudOverlay extends StatelessWidget {
  const _BootstrapHudOverlay({required this.game});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    final state = game.sessionState;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ValueListenableBuilder<double>(
              valueListenable: state.currentHp,
              builder: (context, hp, _) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: WesternCartoonTheme.woodPlankDecoration(),
                  child: Text(
                    'HP ${hp.ceil()}/${state.maxHp.value.ceil()} • NVL ${state.playerLevel.value}',
                    style: WesternCartoonTheme.outlinedDisplayStyle(
                      fontSize: 16,
                      color: WesternCartoonTheme.parchmentCream,
                    ),
                  ),
                );
              },
            ),
            ValueListenableBuilder<int>(
              valueListenable: state.elapsedWholeSeconds,
              builder: (context, _, _) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: WesternCartoonTheme.woodPlankDecoration(),
                  child: Text(
                    state.formattedClock,
                    style: WesternCartoonTheme.outlinedDisplayStyle(
                      fontSize: 20,
                    ),
                  ),
                );
              },
            ),
            WesternPlankButton(
              label: 'PAUSA',
              icon: Icons.pause_rounded,
              onPressed: game.pauseRun,
            ),
          ],
        ),
      ),
    );
  }
}

class _BootstrapLevelUpOverlay extends StatelessWidget {
  const _BootstrapLevelUpOverlay({required this.game});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: game.sessionState.pendingUpgradeChoices,
      builder: (context, choices, _) {
        return ColoredBox(
          color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.80),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '¡SUBIDA DE NIVEL! ELIGE TU CARTA',
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      alignment: WrapAlignment.center,
                      children: <Widget>[
                        for (final choice in choices)
                          GestureDetector(
                            onTap: () => game.selectUpgradeChoice(choice),
                            child: Container(
                              width: 220,
                              padding: const EdgeInsets.all(16),
                              decoration:
                                  WesternCartoonTheme.pokerCardDecoration(
                                    isEvolved: choice.isEvolution,
                                  ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    choice.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: WesternCartoonTheme.inkBlack,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    choice.description,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: WesternCartoonTheme.saloonWoodDark,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BootstrapPauseOverlay extends StatelessWidget {
  const _BootstrapPauseOverlay({required this.game});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.78),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          decoration: WesternCartoonTheme.wantedPosterDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'PARTIDA EN PAUSA',
                style: WesternCartoonTheme.outlinedDisplayStyle(fontSize: 28),
              ),
              const SizedBox(height: 18),
              WesternPlankButton(
                label: 'REANUDAR',
                width: double.infinity,
                fillColor: WesternCartoonTheme.cactusGreen,
                onPressed: game.resumeRun,
              ),
              const SizedBox(height: 10),
              WesternPlankButton(
                label: 'AJUSTES',
                width: double.infinity,
                onPressed: () => game.openSettings(fromPause: true),
              ),
              const SizedBox(height: 10),
              WesternPlankButton(
                label: 'RETIRARSE AL SALOON',
                width: double.infinity,
                fillColor: WesternCartoonTheme.banditCrimson,
                onPressed: game.showMainMenu,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BootstrapGameOverOverlay extends StatelessWidget {
  const _BootstrapGameOverOverlay({required this.game});

  final HighNoonGame game;

  @override
  Widget build(BuildContext context) {
    final state = game.sessionState;
    final victory = state.phase.value == GameRunPhase.victory;
    return ColoredBox(
      color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.85),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(26),
          decoration: WesternCartoonTheme.wantedPosterDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                victory ? '¡LEYENDA DEL OESTE!' : 'CAÍSTE AL MEDIODÍA',
                textAlign: TextAlign.center,
                style: WesternCartoonTheme.outlinedDisplayStyle(
                  fontSize: 28,
                  color: victory
                      ? WesternCartoonTheme.sheriffGold
                      : WesternCartoonTheme.banditCrimson,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Tiempo: ${state.formattedClock} • Bajas: ${state.runKills.value} • Oro: +${state.runGold.value}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: WesternCartoonTheme.inkBlack,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 20),
              WesternPlankButton(
                label: 'REINTENTAR DUELO',
                width: double.infinity,
                fillColor: WesternCartoonTheme.cactusGreen,
                onPressed: game.startRun,
              ),
              const SizedBox(height: 10),
              WesternPlankButton(
                label: 'VOLVER AL SALOON',
                width: double.infinity,
                onPressed: game.showMainMenu,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
