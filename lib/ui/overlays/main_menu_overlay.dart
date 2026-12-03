import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/character_model.dart';
import '../../models/meta_progression.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';

/// Main Saloon Menu overlay featuring an animated sunset desert backdrop
/// (`menu_desert_bg.png`), swaying `logo_high_noon_chaos.png`, career stats,
/// quick selected cowboy card, and weathered wood plank navigation buttons.
class MainMenuOverlay extends StatefulWidget {
  const MainMenuOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<MainMenuOverlay> createState() => _MainMenuOverlayState();
}

class _MainMenuOverlayState extends State<MainMenuOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final List<_DesertDustMote> _dustMotes;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    final rng = Random(1889);
    _dustMotes = List<_DesertDustMote>.generate(26, (_) {
      return _DesertDustMote(
        baseX: rng.nextDouble(),
        baseY: 0.14 + rng.nextDouble() * 0.78,
        speedX: 0.04 + rng.nextDouble() * 0.09,
        waveAmp: 0.012 + rng.nextDouble() * 0.025,
        phase: rng.nextDouble() * pi * 2,
        radius: 1.6 + rng.nextDouble() * 2.8,
      );
    });
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  (String name, String iconAsset) _resolveStarterWeapon(CharacterModel hero) {
    final WeaponDefinition? weapon = widget.game.weaponCatalog.weaponById(
      hero.startingWeaponId,
    );
    if (weapon != null) {
      return (weapon.name, weapon.iconAsset);
    }
    final offer = CantinaCrossWeaponOffer.byWeaponId(hero.startingWeaponId);
    if (offer != null) {
      return (offer.weaponName, offer.iconAsset);
    }
    return (
      hero.startingWeaponId.replaceAll('_', ' '),
      AssetPaths.weaponOrPassiveIcon(hero.startingWeaponId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.game.metaProgression;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        meta,
        widget.game.achievementService,
        widget.game.rankingService,
      ]),
      builder: (context, _) {
        final hero = widget.game.selectedCharacter;
        final (weaponName, weaponIcon) = _resolveStarterWeapon(hero);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape = constraints.maxWidth > constraints.maxHeight;
            final isTablet = constraints.biggest.shortestSide >= 600;
            final isWide =
                constraints.maxWidth >= 860 ||
                (isLandscape && constraints.maxWidth >= 580);
            final isShort = constraints.maxHeight < 500;
            final compact = isShort || constraints.maxWidth < 430;

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // 1. Full-bleed Cartoon Desert Sunset Artwork
                const Positioned.fill(
                  child: WesternAssetImage(
                    assetPath: AssetPaths.menuDesertBg,
                    fit: BoxFit.cover,
                  ),
                ),

                // 2. Warm dark vignette for crisp UI legibility
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          WesternCartoonTheme.inkBlack.withValues(alpha: 0.38),
                          Colors.transparent,
                          WesternCartoonTheme.inkBlack.withValues(alpha: 0.56),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. Live Animated Desert Atmosphere (Sun Glow + Dust + Tumbleweed + Breeze)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _ambientController,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _DesertAtmospherePainter(
                            progress: _ambientController.value,
                            motes: _dustMotes,
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // 4. Foreground Responsive Saloon Menu Layout
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : (isTablet ? 28 : 20),
                      vertical: compact ? 6 : (isTablet ? 18 : 14),
                    ),
                    child: Column(
                      children: <Widget>[
                        _buildTopCareerBar(compact: compact),
                        SizedBox(height: compact ? 6 : 12),
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: isTablet ? 1120 : 1040,
                                ),
                                child: isWide
                                    ? _buildLandscapeBody(
                                        hero: hero,
                                        weaponName: weaponName,
                                        weaponIcon: weaponIcon,
                                        isShort: isShort,
                                        isTablet: isTablet,
                                      )
                                    : _buildPortraitBody(
                                        hero: hero,
                                        weaponName: weaponName,
                                        weaponIcon: weaponIcon,
                                        compact: compact,
                                        isTablet: isTablet,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTopCareerBar({required bool compact}) {
    final meta = widget.game.metaProgression;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 6 : 8,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(
        fillColor: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.92),
        borderRadius: 16,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.wb_sunny_rounded,
                color: WesternCartoonTheme.sheriffGold,
                size: compact ? 18 : 22,
              ),
              const SizedBox(width: 6),
              Text(
                'HIGH NOON CHAOS',
                style: WesternCartoonTheme.outlinedDisplayStyle(
                  fontSize: compact ? 14 : 17,
                  color: WesternCartoonTheme.sheriffGold,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              WesternGoldBadge(gold: meta.totalGold, compact: compact),
              WesternStatPill(
                assetIcon: AssetPaths.iconCasinoToken,
                label: 'Fichas:',
                value: '${meta.casinoTokens}',
                accentColor: WesternCartoonTheme.sheriffGold,
                compact: compact,
              ),
              WesternStatPill(
                icon: Icons.timer_rounded,
                label: 'Mejor:',
                value: meta.formattedBestTime,
                accentColor: WesternCartoonTheme.parchmentCream,
                compact: compact,
              ),
              WesternStatPill(
                assetIcon: AssetPaths.iconSkullKill,
                label: 'Bajas:',
                value: '${meta.totalKills}',
                accentColor: WesternCartoonTheme.desertSandLight,
                compact: compact,
              ),
              GestureDetector(
                onTap: () {
                  WesternAudioService.instance.playButtonTap();
                  widget.game.openAchievements();
                },
                child: WesternStatPill(
                  icon: Icons.emoji_events_rounded,
                  label: compact ? null : 'Logros:',
                  value:
                      '${widget.game.achievementService.unlockedCount}/${widget.game.achievementService.totalCount}',
                  accentColor: WesternCartoonTheme.sheriffGold,
                  compact: compact,
                ),
              ),
              GestureDetector(
                onTap: () {
                  WesternAudioService.instance.playButtonTap();
                  widget.game.openAuth();
                },
                child: WesternStatPill(
                  icon: widget.game.rankingService.isAuthenticated
                      ? Icons.verified_user_rounded
                      : Icons.person_outline_rounded,
                  value: widget.game.rankingService.isAuthenticated
                      ? '@${widget.game.rankingService.currentUser!.username}'
                      : 'Cuenta',
                  accentColor: widget.game.rankingService.isAuthenticated
                      ? WesternCartoonTheme.cactusGreen
                      : WesternCartoonTheme.parchmentCream,
                  compact: compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSwayingLogo({required double maxLogoHeight}) {
    return AnimatedBuilder(
      animation: _ambientController,
      builder: (context, child) {
        final angle = sin(_ambientController.value * pi * 2) * 0.024;
        return Transform.rotate(
          angle: angle,
          alignment: Alignment.topCenter,
          child: child,
        );
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxLogoHeight, maxWidth: 500),
        child: const WesternAssetImage(
          assetPath: AssetPaths.logoHighNoonChaos,
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget _buildQuickCowboyCard({
    required CharacterModel hero,
    required String weaponName,
    required String weaponIcon,
    required bool compact,
    bool isTablet = false,
  }) {
    final portraitSize = compact ? 64.0 : (isTablet ? 94.0 : 84.0);

    return Container(
      padding: EdgeInsets.all(compact ? 10 : (isTablet ? 16 : 14)),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              GestureDetector(
                onTap: widget.game.openCharacterSelect,
                child: Container(
                  width: portraitSize,
                  height: portraitSize,
                  decoration: BoxDecoration(
                    color: WesternCartoonTheme.desertSandLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: WesternCartoonTheme.inkBlack,
                      width: 2.8,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: WesternAssetImage(
                      assetPath: hero.portraitAsset,
                      fit: BoxFit.cover,
                      fallbackIcon: Icons.person_rounded,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      hero.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.inkBlack,
                        fontWeight: FontWeight.w900,
                        fontSize: compact ? 16 : (isTablet ? 21 : 19),
                      ),
                    ),
                    Text(
                      hero.passive.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.saloonWoodMid,
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 11.5 : 13,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: <Widget>[
                        Container(
                          width: 26,
                          height: 26,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: WesternCartoonTheme.saloonWoodDark,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: WesternCartoonTheme.inkBlack,
                              width: 1.8,
                            ),
                          ),
                          child: WesternAssetImage(assetPath: weaponIcon),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            weaponName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: WesternCartoonTheme.inkBlack,
                              fontWeight: FontWeight.w800,
                              fontSize: compact ? 11.5 : 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: GestureDetector(
                  onTap: () {
                    WesternAudioService.instance.playButtonTap(
                      heavyHaptic: true,
                    );
                    widget.game.startRun();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: WesternCartoonTheme.cactusGreen,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: WesternCartoonTheme.inkBlack,
                        width: 2.0,
                      ),
                    ),
                    child: Text(
                      'JUGAR DUELO',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WesternCartoonTheme.outlinedLabelStyle(
                        fontSize: compact ? 11 : 12.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  WesternAudioService.instance.playButtonTap();
                  widget.game.openCharacterSelect();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: WesternCartoonTheme.saloonWoodMid,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: WesternCartoonTheme.inkBlack,
                      width: 2.0,
                    ),
                  ),
                  child: Text(
                    'CAMBIAR',
                    style: WesternCartoonTheme.outlinedLabelStyle(
                      fontSize: compact ? 11 : 12.5,
                      color: WesternCartoonTheme.sheriffGold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButtonsColumn({required bool compact}) {
    final gap = compact ? 6.0 : 10.0;
    final btnPadding = compact
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
        : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        WesternPlankButton(
          label: 'JUGAR',
          icon: Icons.play_arrow_rounded,
          fillColor: WesternCartoonTheme.cactusGreen,
          width: double.infinity,
          compact: compact,
          padding: btnPadding,
          fontSize: compact ? 15.5 : 21,
          onPressed: widget.game.startRun,
        ),
        SizedBox(height: gap),
        WesternPlankButton(
          label: 'VAQUEROS',
          icon: Icons.person_search_rounded,
          fillColor: WesternCartoonTheme.saloonWoodMid,
          width: double.infinity,
          compact: compact,
          padding: btnPadding,
          onPressed: widget.game.openCharacterSelect,
        ),
        SizedBox(height: gap),
        WesternPlankButton(
          label: 'TRAGAPERRAS',
          icon: Icons.casino_rounded,
          fillColor: WesternCartoonTheme.evolvedViolet,
          width: double.infinity,
          compact: compact,
          padding: btnPadding,
          onPressed: widget.game.openSlotMachine,
        ),
        SizedBox(height: gap),
        WesternPlankButton(
          label: 'CANTINA',
          icon: Icons.local_bar_rounded,
          fillColor: WesternCartoonTheme.saloonWoodLight,
          width: double.infinity,
          compact: compact,
          padding: btnPadding,
          onPressed: widget.game.openCantina,
        ),
        SizedBox(height: gap),
        Row(
          children: <Widget>[
            Expanded(
              child: WesternPlankButton(
                label: 'RANKING',
                icon: Icons.leaderboard_rounded,
                fillColor: WesternCartoonTheme.saloonWoodMid,
                width: double.infinity,
                compact: true,
                padding: btnPadding,
                onPressed: widget.game.openLeaderboard,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: WesternPlankButton(
                label: 'LOGROS',
                icon: Icons.emoji_events_rounded,
                fillColor: WesternCartoonTheme.sunsetOrange,
                width: double.infinity,
                compact: true,
                padding: btnPadding,
                onPressed: widget.game.openAchievements,
              ),
            ),
          ],
        ),
        SizedBox(height: gap),
        Row(
          children: <Widget>[
            Expanded(
              child: WesternPlankButton(
                label: widget.game.rankingService.isAuthenticated
                    ? 'PERFIL'
                    : 'CUENTA',
                icon: widget.game.rankingService.isAuthenticated
                    ? Icons.verified_user_rounded
                    : Icons.login_rounded,
                fillColor: WesternCartoonTheme.saloonWoodMid,
                width: double.infinity,
                compact: true,
                padding: btnPadding,
                onPressed: widget.game.openAuth,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: WesternPlankButton(
                label: 'AJUSTES',
                icon: Icons.tune_rounded,
                fillColor: WesternCartoonTheme.saloonWoodDark,
                width: double.infinity,
                compact: true,
                padding: btnPadding,
                onPressed: widget.game.openSettings,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLandscapeBody({
    required CharacterModel hero,
    required String weaponName,
    required String weaponIcon,
    required bool isShort,
    required bool isTablet,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          flex: 6,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _buildSwayingLogo(
                maxLogoHeight: isShort ? 88 : (isTablet ? 210 : 190),
              ),
              SizedBox(height: isShort ? 6 : 14),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isTablet ? 510 : 460),
                child: _buildQuickCowboyCard(
                  hero: hero,
                  weaponName: weaponName,
                  weaponIcon: weaponIcon,
                  compact: isShort,
                  isTablet: isTablet && !isShort,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: isShort ? 14 : 24),
        Expanded(
          flex: 5,
          child: Container(
            padding: EdgeInsets.all(isShort ? 10 : (isTablet ? 22 : 18)),
            decoration: WesternCartoonTheme.saloonPanelDecoration(
              fillColor: WesternCartoonTheme.saloonWoodDark.withValues(
                alpha: 0.88,
              ),
              borderRadius: 20,
            ),
            child: _buildMenuButtonsColumn(compact: isShort),
          ),
        ),
      ],
    );
  }

  Widget _buildPortraitBody({
    required CharacterModel hero,
    required String weaponName,
    required String weaponIcon,
    required bool compact,
    required bool isTablet,
  }) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isTablet ? 560 : 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildSwayingLogo(
            maxLogoHeight: compact ? 115 : (isTablet ? 205 : 165),
          ),
          SizedBox(height: isTablet ? 16 : 10),
          _buildQuickCowboyCard(
            hero: hero,
            weaponName: weaponName,
            weaponIcon: weaponIcon,
            compact: compact,
            isTablet: isTablet,
          ),
          SizedBox(height: isTablet ? 16 : 12),
          Container(
            padding: EdgeInsets.all(compact ? 12 : (isTablet ? 20 : 16)),
            decoration: WesternCartoonTheme.saloonPanelDecoration(
              fillColor: WesternCartoonTheme.saloonWoodDark.withValues(
                alpha: 0.90,
              ),
              borderRadius: 18,
            ),
            child: _buildMenuButtonsColumn(compact: compact),
          ),
        ],
      ),
    );
  }
}

class _DesertDustMote {
  const _DesertDustMote({
    required this.baseX,
    required this.baseY,
    required this.speedX,
    required this.waveAmp,
    required this.phase,
    required this.radius,
  });

  final double baseX;
  final double baseY;
  final double speedX;
  final double waveAmp;
  final double phase;
  final double radius;
}

class _DesertAtmospherePainter extends CustomPainter {
  const _DesertAtmospherePainter({
    required this.progress,
    required this.motes,
  });

  final double progress;
  final List<_DesertDustMote> motes;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    // 1. Pulsing High-Noon Sunset Aura over the horizon sun
    final sunPulse = 0.5 + 0.5 * sin(progress * pi * 2);
    final sunCenter = Offset(size.width * 0.48, size.height * 0.46);
    final sunRadius = size.shortestSide * (0.28 + sunPulse * 0.06);
    final sunPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          WesternCartoonTheme.sheriffGold.withValues(
            alpha: 0.22 + sunPulse * 0.10,
          ),
          WesternCartoonTheme.sunsetOrange.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius));
    canvas.drawCircle(sunCenter, sunRadius, sunPaint);

    // 2. Soft desert breeze streaks
    final breezePaint = Paint()
      ..color = WesternCartoonTheme.parchmentCream.withValues(alpha: 0.16)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final t = (progress * 1.5 + i * 0.33) % 1.0;
      final bx = -80.0 + (size.width + 160.0) * t;
      final by = size.height * (0.58 + i * 0.12) + sin(t * pi * 4) * 8.0;
      final path = Path()
        ..moveTo(bx, by)
        ..quadraticBezierTo(bx + 36, by - 7, bx + 72, by + 2);
      canvas.drawPath(path, breezePaint);
    }

    // 3. Floating golden dust motes
    final motePaint = Paint()..style = PaintingStyle.fill;
    for (final mote in motes) {
      final xFrac = (mote.baseX + progress * (mote.speedX * 10.0)) % 1.0;
      final yFrac =
          mote.baseY +
          sin((progress * pi * 2) + mote.phase) * mote.waveAmp;
      final twinkle =
          0.35 + 0.45 * (0.5 + 0.5 * cos((progress * pi * 4) + mote.phase));
      motePaint.color = WesternCartoonTheme.sheriffGold.withValues(
        alpha: twinkle,
      );
      canvas.drawCircle(
        Offset(xFrac * size.width, yFrac * size.height),
        mote.radius,
        motePaint,
      );
    }

    // 4. Rolling cartoon tumbleweed drifting across the dusty trail
    final weedT = (progress * 1.25) % 1.0;
    final weedX = -40.0 + (size.width + 80.0) * weedT;
    final bounce = sin(weedT * pi * 14).abs() * 14.0;
    final weedY = size.height * 0.86 - bounce;
    final weedR = 14.0;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(weedX, size.height * 0.875),
        width: 24 - bounce * 0.4,
        height: 6,
      ),
      Paint()..color = WesternCartoonTheme.inkBlack.withValues(alpha: 0.28),
    );

    canvas.save();
    canvas.translate(weedX, weedY);
    canvas.rotate(weedT * pi * 12);
    final twigOutline = Paint()
      ..color = WesternCartoonTheme.inkBlack.withValues(alpha: 0.80)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    final twigFill = Paint()
      ..color = WesternCartoonTheme.saloonWoodLight.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(Offset.zero, weedR, twigOutline);
    canvas.drawCircle(Offset.zero, weedR, twigFill);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: weedR * 1.9, height: weedR),
      twigFill,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: weedR, height: weedR * 1.9),
      twigFill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DesertAtmospherePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
