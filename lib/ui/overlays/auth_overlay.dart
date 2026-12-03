import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../services/supabase_ranking_service.dart';
import '../theme/western_cartoon_theme.dart';

enum _AuthTab { login, register }

/// Saloon Outlaw Account overlay (`HighNoonOverlays.auth`) providing Registration
/// (`username`, `email`, `password`), Login, Multiplatform Cloud Save
/// (`GUARDAR PROGRESO`), and Logout.
class AuthOverlay extends StatefulWidget {
  const AuthOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<AuthOverlay> createState() => _AuthOverlayState();
}

class _AuthOverlayState extends State<AuthOverlay> {
  _AuthTab _tab = _AuthTab.login;
  final TextEditingController _usernameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    widget.game.rankingService.initialize();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitForm(SupabaseRankingService service) async {
    WesternAudioService.instance.playButtonTap(heavyHaptic: true);
    FocusScope.of(context).unfocus();

    if (_tab == _AuthTab.register) {
      final ok = await service.register(
        username: _usernameCtrl.text,
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (ok && mounted && !service.isAuthenticated) {
        setState(() => _tab = _AuthTab.login);
      }
      if (ok && service.isAuthenticated) {
        await widget.game.saveCloudProgress();
      }
    } else {
      await service.login(
        identifier: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.game.rankingService;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        service,
        widget.game.metaProgression,
      ]),
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.biggest.shortestSide >= 600;
            final isShort = constraints.maxHeight < 480;
            final compact = isShort || constraints.maxWidth < 450;

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                const Positioned.fill(
                  child: WesternAssetImage(
                    assetPath: AssetPaths.menuDesertBg,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(
                  child: ColoredBox(
                    color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.86),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : (isTablet ? 24 : 18),
                      vertical: compact ? 6 : 12,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 580),
                        child: Column(
                          children: <Widget>[
                            _buildHeader(compact: compact),
                            SizedBox(height: compact ? 8 : 12),
                            Expanded(
                              child: Center(
                                child: SingleChildScrollView(
                                  child: Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.all(compact ? 14 : 20),
                                    decoration: WesternCartoonTheme
                                        .wantedPosterDecoration(
                                          borderRadius: 18,
                                        ),
                                    child: service.isAuthenticated
                                        ? _buildSignedInCard(
                                            service: service,
                                            compact: compact,
                                          )
                                        : _buildAuthForm(
                                            service: service,
                                            compact: compact,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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

  Widget _buildHeader({required bool compact}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 7 : 10,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 16),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.badge_rounded,
            color: WesternCartoonTheme.sheriffGold,
            size: compact ? 20 : 26,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'CREDENCIAL DE FORAJIDO',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WesternCartoonTheme.outlinedDisplayStyle(
                fontSize: compact ? 16 : 22,
                color: WesternCartoonTheme.sheriffGold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          WesternPlankButton(
            label: 'VOLVER',
            icon: Icons.arrow_back_rounded,
            fillColor: WesternCartoonTheme.saloonWoodMid,
            compact: true,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            onPressed: widget.game.closeAuthOverlay,
          ),
        ],
      ),
    );
  }

  Widget _buildSignedInCard({
    required SupabaseRankingService service,
    required bool compact,
  }) {
    final user = service.currentUser!;
    final meta = widget.game.metaProgression;
    final portraitPath = AssetPaths.portraitForCharacter(
      meta.selectedCharacterId,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: EdgeInsets.all(compact ? 10 : 14),
          decoration: WesternCartoonTheme.saloonPanelDecoration(
            borderRadius: 14,
            borderColor: WesternCartoonTheme.sheriffGold,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: compact ? 52 : 64,
                height: compact ? 52 : 64,
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.desertSandLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: WesternCartoonTheme.sheriffGold,
                    width: 2.2,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: WesternAssetImage(
                    assetPath: portraitPath,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '@${user.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: compact ? 18 : 22,
                        color: WesternCartoonTheme.sheriffGold,
                      ),
                    ),
                    if (user.email.isNotEmpty)
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: WesternCartoonTheme.parchmentAged,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 10 : 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: <Widget>[
            _AccountMiniStat(
              label: 'SUPERVIVENCIA',
              value: meta.formattedBestTime,
              compact: compact,
            ),
            _AccountMiniStat(
              label: 'BAJAS',
              value: '${meta.totalKills}',
              compact: compact,
            ),
            _AccountMiniStat(
              label: 'MONEDAS',
              value: '${meta.totalGold}',
              compact: compact,
            ),
            _AccountMiniStat(
              label: 'VAQUEROS',
              value: '${meta.unlockedCharacterIds.length}/29',
              compact: compact,
            ),
          ],
        ),
        if (service.authError != null) ...<Widget>[
          const SizedBox(height: 10),
          _FeedbackBox(text: service.authError!, isError: true),
        ],
        if (service.authNotice != null) ...<Widget>[
          const SizedBox(height: 10),
          _FeedbackBox(text: service.authNotice!, isError: false),
        ],
        SizedBox(height: compact ? 12 : 16),
        WesternPlankButton(
          label: service.isCloudSaving
              ? 'GUARDANDO PROGRESO...'
              : 'GUARDAR PROGRESO',
          icon: Icons.cloud_upload_rounded,
          fillColor: WesternCartoonTheme.cactusGreen,
          width: double.infinity,
          compact: compact,
          onPressed: (service.isCloudSaving || service.isAuthBusy)
              ? null
              : widget.game.saveCloudProgress,
        ),
        const SizedBox(height: 8),
        WesternPlankButton(
          label: 'RANKING TOP 50',
          icon: Icons.leaderboard_rounded,
          fillColor: WesternCartoonTheme.saloonWoodMid,
          width: double.infinity,
          compact: compact,
          onPressed: widget.game.openLeaderboard,
        ),
        const SizedBox(height: 8),
        WesternPlankButton(
          label: service.isAuthBusy ? 'CERRANDO SESIÓN...' : 'CERRAR SESIÓN',
          icon: Icons.logout_rounded,
          fillColor: WesternCartoonTheme.banditCrimson,
          width: double.infinity,
          compact: compact,
          onPressed: service.isAuthBusy ? null : service.logout,
        ),
      ],
    );
  }

  Widget _buildAuthForm({
    required SupabaseRankingService service,
    required bool compact,
  }) {
    final isRegister = _tab == _AuthTab.register;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: WesternCartoonTheme.saloonWoodDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.2),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: _ModeTabButton(
                  label: 'INICIAR SESIÓN',
                  selected: !isRegister,
                  compact: compact,
                  onTap: () {
                    WesternAudioService.instance.playButtonTap();
                    service.clearAuthFeedback();
                    setState(() => _tab = _AuthTab.login);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _ModeTabButton(
                  label: 'REGISTRARSE',
                  selected: isRegister,
                  compact: compact,
                  onTap: () {
                    WesternAudioService.instance.playButtonTap();
                    service.clearAuthFeedback();
                    setState(() => _tab = _AuthTab.register);
                  },
                ),
              ),
            ],
          ),
        ),
        if (!isRegister) ...<Widget>[
          SizedBox(height: compact ? 10 : 12),
          Text(
            'inicia sesión para guardar tu progreso automáticamente',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: WesternCartoonTheme.saloonWoodDark,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 11.5 : 13,
            ),
          ),
        ],
        SizedBox(height: compact ? 10 : 14),

        if (isRegister) ...<Widget>[
          _WesternTextField(
            controller: _usernameCtrl,
            label: 'USERNAME',
            hint: 'ej. arthur_outlaw',
            icon: Icons.person_pin_rounded,
            compact: compact,
          ),
          SizedBox(height: compact ? 8 : 10),
        ],

        _WesternTextField(
          controller: _emailCtrl,
          label: isRegister ? 'CORREO ELECTRÓNICO' : 'CORREO O USERNAME',
          hint: isRegister
              ? 'vaquero@saloon.com'
              : 'correo@saloon.com o username',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          compact: compact,
        ),
        SizedBox(height: compact ? 8 : 10),

        _WesternTextField(
          controller: _passwordCtrl,
          label: 'CONTRASEÑA',
          hint: 'Mínimo 6 caracteres',
          icon: Icons.lock_outline_rounded,
          obscureText: _obscurePassword,
          compact: compact,
          suffix: IconButton(
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              size: 18,
              color: WesternCartoonTheme.saloonWoodMid,
            ),
          ),
        ),

        if (service.authError != null) ...<Widget>[
          const SizedBox(height: 10),
          _FeedbackBox(text: service.authError!, isError: true),
        ],

        if (service.authNotice != null) ...<Widget>[
          const SizedBox(height: 10),
          _FeedbackBox(text: service.authNotice!, isError: false),
        ],

        SizedBox(height: compact ? 12 : 16),
        WesternPlankButton(
          label: service.isAuthBusy
              ? 'PROCESANDO...'
              : (isRegister ? 'CREAR CUENTA' : 'ENTRAR AL SALOON'),
          icon: isRegister
              ? Icons.person_add_alt_1_rounded
              : Icons.login_rounded,
          fillColor: WesternCartoonTheme.cactusGreen,
          width: double.infinity,
          compact: compact,
          onPressed: service.isAuthBusy ? null : () => _submitForm(service),
        ),
      ],
    );
  }
}

class _FeedbackBox extends StatelessWidget {
  const _FeedbackBox({required this.text, required this.isError});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final borderColor = isError
        ? WesternCartoonTheme.banditCrimson
        : WesternCartoonTheme.cactusGreen;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: borderColor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 2.0),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isError
              ? WesternCartoonTheme.banditCrimson
              : WesternCartoonTheme.saloonWoodDark,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: EdgeInsets.symmetric(vertical: compact ? 7 : 9),
        decoration: BoxDecoration(
          color: selected
              ? WesternCartoonTheme.sheriffGold
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected
                ? WesternCartoonTheme.inkBlack
                : WesternCartoonTheme.parchmentCream,
            fontWeight: FontWeight.w900,
            fontSize: compact ? 11.5 : 13,
          ),
        ),
      ),
    );
  }
}

class _WesternTextField extends StatelessWidget {
  const _WesternTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.compact,
    this.obscureText = false,
    this.keyboardType,
    this.suffix,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool compact;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            color: WesternCartoonTheme.saloonWoodDark,
            fontWeight: FontWeight.w900,
            fontSize: 11,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
          ),
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            style: TextStyle(
              color: WesternCartoonTheme.inkBlack,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 13 : 14,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: TextStyle(
                color: WesternCartoonTheme.saloonWoodMid.withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
                fontSize: compact ? 12 : 13,
              ),
              prefixIcon: Icon(
                icon,
                size: 19,
                color: WesternCartoonTheme.saloonWoodMid,
              ),
              suffixIcon: suffix,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: compact ? 10 : 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountMiniStat extends StatelessWidget {
  const _AccountMiniStat({
    required this.label,
    required this.value,
    required this.compact,
  });

  final String label;
  final String value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 124 : 132,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.parchmentCream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: WesternCartoonTheme.saloonWoodMid,
              fontWeight: FontWeight.w900,
              fontSize: 9.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WesternCartoonTheme.inkBlack,
              fontWeight: FontWeight.w900,
              fontSize: compact ? 14 : 16,
            ),
          ),
        ],
      ),
    );
  }
}
