import 'package:material_ui/material_ui.dart';

import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/game_session_state.dart';
import '../theme/western_cartoon_theme.dart';

/// Saloon Settings overlay supporting Screen Shake, Damage Numbers, Virtual
/// Joystick, SFX/Music volume controls, a visual controls guide, and progress
/// reset confirmation. Works from both Main Menu and Pause (`closeSubMenuOverlay`).
class SettingsOverlay extends StatefulWidget {
  const SettingsOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<SettingsOverlay> createState() => _SettingsOverlayState();
}

class _SettingsOverlayState extends State<SettingsOverlay> {
  bool _confirmingReset = false;

  @override
  Widget build(BuildContext context) {
    final meta = widget.game.metaProgression;

    return AnimatedBuilder(
      animation: meta,
      builder: (context, _) {
        final settings = meta.settings;
        final fromPause =
            widget.game.sessionState.phase.value == GameRunPhase.paused;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isShort = constraints.maxHeight < 500;
            final compact = isShort || constraints.maxWidth < 460;

            return ColoredBox(
              color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.84),
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(compact ? 10 : 20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 660),
                      child: Container(
                        padding: EdgeInsets.all(compact ? 14 : 22),
                        decoration: WesternCartoonTheme.wantedPosterDecoration(
                          borderRadius: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            // Header
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Flexible(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Icon(
                                        Icons.tune_rounded,
                                        color: WesternCartoonTheme.inkBlack,
                                        size: compact ? 22 : 28,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          'AJUSTES DEL DUELO',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: WesternCartoonTheme
                                              .outlinedDisplayStyle(
                                                fontSize: compact ? 20 : 28,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: WesternCartoonTheme.saloonWoodDark,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    fromPause ? 'EN PAUSA' : 'SALOON',
                                    style: const TextStyle(
                                      color: WesternCartoonTheme.sheriffGold,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: compact ? 10 : 14),

                            // Cartoon Toggle Switches
                            _WesternToggleRow(
                              icon: Icons.vibration_rounded,
                              title: 'Screen Shake (Temblor)',
                              subtitle: 'Sacudida de cámara en explosiones.',
                              value: settings.screenShakeEnabled,
                              compact: compact,
                              onChanged: (next) => meta.updateSettings(
                                settings.copyWith(screenShakeEnabled: next),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _WesternToggleRow(
                              icon: Icons.pin_rounded,
                              title: 'Números de Daño',
                              subtitle: 'Muestra impactos y críticos flotantes.',
                              value: settings.showDamageNumbers,
                              compact: compact,
                              onChanged: (next) => meta.updateSettings(
                                settings.copyWith(showDamageNumbers: next),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _WesternToggleRow(
                              icon: Icons.gamepad_rounded,
                              title: 'Joystick Virtual en Pantalla',
                              subtitle: 'Control táctil en la esquina inferior.',
                              value: settings.virtualJoystickEnabled,
                              compact: compact,
                              onChanged: (next) => meta.updateSettings(
                                settings.copyWith(virtualJoystickEnabled: next),
                              ),
                            ),
                            SizedBox(height: compact ? 10 : 14),

                            // Audio Sliders
                            _WesternVolumeRow(
                              icon: Icons.volume_up_rounded,
                              label: 'Volumen Efectos (SFX)',
                              value: settings.sfxVolume,
                              compact: compact,
                              onChanged: (next) => meta.updateSettings(
                                settings.copyWith(sfxVolume: next),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _WesternVolumeRow(
                              icon: Icons.music_note_rounded,
                              label: 'Volumen Música',
                              value: settings.musicVolume,
                              compact: compact,
                              onChanged: (next) => meta.updateSettings(
                                settings.copyWith(musicVolume: next),
                              ),
                            ),
                            SizedBox(height: compact ? 10 : 14),

                            // Visual Controls Guide
                            Container(
                              padding: EdgeInsets.all(compact ? 8 : 12),
                              decoration: BoxDecoration(
                                color: WesternCartoonTheme.saloonWoodDark
                                    .withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: WesternCartoonTheme.inkBlack,
                                  width: 2.4,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'GUÍA RÁPIDA DE CONTROLES',
                                    style: TextStyle(
                                      color: WesternCartoonTheme.sheriffGold,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: const <Widget>[
                                      _ControlKeyBadge(
                                        keys: 'WASD / Flechas',
                                        action: 'Moverse',
                                      ),
                                      _ControlKeyBadge(
                                        keys: 'Joystick',
                                        action: 'Táctil',
                                      ),
                                      _ControlKeyBadge(
                                        keys: '1 • 2 • 3',
                                        action: 'Elegir Carta',
                                      ),
                                      _ControlKeyBadge(
                                        keys: 'ESC',
                                        action: 'Pausa',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: compact ? 10 : 14),

                            // Reset Progress Section (only when not confirming vs confirming)
                            if (!_confirmingReset)
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: WesternPlankButton(
                                      label: 'REINICIAR PROGRESO',
                                      icon: Icons.delete_forever_rounded,
                                      fillColor:
                                          WesternCartoonTheme.banditCrimson,
                                      compact: true,
                                      onPressed: () => setState(
                                        () => _confirmingReset = true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: WesternPlankButton(
                                      label: fromPause
                                          ? 'VOLVER A PAUSA'
                                          : 'CERRAR',
                                      icon: Icons.check_circle_rounded,
                                      fillColor:
                                          WesternCartoonTheme.cactusGreen,
                                      compact: true,
                                      onPressed:
                                          widget.game.closeSubMenuOverlay,
                                    ),
                                  ),
                                ],
                              )
                            else
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: WesternCartoonTheme.banditCrimson
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: WesternCartoonTheme.banditCrimson,
                                    width: 2.4,
                                  ),
                                ),
                                child: Column(
                                  children: <Widget>[
                                    const Text(
                                      '¿Borrar todo el oro, vaqueros desbloqueados y mejoras de La Cantina?',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: WesternCartoonTheme.inkBlack,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: WesternPlankButton(
                                            label: 'CANCELAR',
                                            fillColor: WesternCartoonTheme
                                                .saloonWoodMid,
                                            compact: true,
                                            onPressed: () => setState(
                                              () => _confirmingReset = false,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: WesternPlankButton(
                                            label: 'SÍ, BORRAR',
                                            fillColor: WesternCartoonTheme
                                                .banditCrimson,
                                            compact: true,
                                            onPressed: () async {
                                              await meta.resetProgress();
                                              await widget
                                                  .game
                                                  .achievementService
                                                  .resetAchievements();
                                              if (mounted) {
                                                setState(
                                                  () =>
                                                      _confirmingReset = false,
                                                );
                                              }
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _WesternToggleRow extends StatelessWidget {
  const _WesternToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.compact,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool compact;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        WesternAudioService.instance.playButtonTap();
        onChanged(!value);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: compact ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: WesternCartoonTheme.parchmentCream.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.2),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: WesternCartoonTheme.saloonWoodDark, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: WesternCartoonTheme.inkBlack,
                      fontWeight: FontWeight.w900,
                      fontSize: compact ? 13 : 14.5,
                    ),
                  ),
                  if (!compact)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: WesternCartoonTheme.saloonWoodMid,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: value
                    ? WesternCartoonTheme.cactusGreen
                    : WesternCartoonTheme.saloonWoodDark,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: WesternCartoonTheme.inkBlack,
                  width: 2.0,
                ),
              ),
              child: Text(
                value ? 'SÍ' : 'NO',
                style: WesternCartoonTheme.outlinedLabelStyle(
                  fontSize: 12,
                  color: value
                      ? WesternCartoonTheme.parchmentCream
                      : WesternCartoonTheme.parchmentAged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WesternVolumeRow extends StatelessWidget {
  const _WesternVolumeRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.compact,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final double value;
  final bool compact;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final pct = (value * 100).round();
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.parchmentCream.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.2),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 20, color: WesternCartoonTheme.saloonWoodDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WesternCartoonTheme.inkBlack,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 12.5 : 14,
                  ),
                ),
              ),
              Text(
                '$pct%',
                style: const TextStyle(
                  color: WesternCartoonTheme.saloonWoodDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: WesternCartoonTheme.sunsetOrange,
              inactiveTrackColor: WesternCartoonTheme.saloonWoodDark.withValues(
                alpha: 0.25,
              ),
              thumbColor: WesternCartoonTheme.sheriffGold,
              overlayShape: SliderComponentShape.noOverlay,
              trackHeight: 6,
            ),
            child: Slider(value: value, min: 0.0, max: 1.0, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}

class _ControlKeyBadge extends StatelessWidget {
  const _ControlKeyBadge({required this.keys, required this.action});

  final String keys;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodMid,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WesternCartoonTheme.sheriffGold, width: 1.4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            keys,
            style: const TextStyle(
              color: WesternCartoonTheme.sheriffGold,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            action,
            style: const TextStyle(
              color: WesternCartoonTheme.parchmentCream,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
