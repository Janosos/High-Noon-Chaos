import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../game/high_noon_game.dart';
import '../../models/game_session_state.dart';
import '../../models/weapon_model.dart';
import '../theme/western_cartoon_theme.dart';

/// Pause menu overlay showing live run stats, detailed equipped skill groups
/// (`Grupo 1` .. `Grupo 4`), a visual guide of all 4 Weapon Evolution recipes,
/// and a clear confirmation warning before voluntary 50% retreat.
class PauseOverlay extends StatefulWidget {
  const PauseOverlay({required this.game, super.key});

  final HighNoonGame game;

  @override
  State<PauseOverlay> createState() => _PauseOverlayState();
}

class _PauseOverlayState extends State<PauseOverlay> {
  bool _confirmingRetreat = false;

  static const List<_EvolutionGuideItem> _canonicalRecipes =
      <_EvolutionGuideItem>[
        _EvolutionGuideItem(
          baseId: WeaponDefinition.idDinamita,
          baseName: 'Dinamita',
          baseIcon: AssetPaths.iconDinamita,
          passiveId: PassiveDefinition.idRelojBolsillo,
          passiveName: 'Reloj de Bolsillo',
          passiveIcon: AssetPaths.iconRelojBolsillo,
          evolvedId: WeaponDefinition.idC4SigloXix,
          evolvedName: 'C4 del Siglo XIX',
          evolvedIcon: AssetPaths.iconC4SigloXix,
        ),
        _EvolutionGuideItem(
          baseId: WeaponDefinition.idBotellaTequila,
          baseName: 'Botella de Tequila',
          baseIcon: AssetPaths.iconBotellaTequila,
          passiveId: PassiveDefinition.idCerillos,
          passiveName: 'Cerillos',
          passiveIcon: AssetPaths.iconCerillos,
          evolvedId: WeaponDefinition.idCoctelMolotov,
          evolvedName: 'Cóctel Molotov',
          evolvedIcon: AssetPaths.iconCoctelMolotov,
        ),
        _EvolutionGuideItem(
          baseId: WeaponDefinition.idHerraduraSuerte,
          baseName: 'Herradura Suerte',
          baseIcon: AssetPaths.iconHerraduraSuerte,
          passiveId: PassiveDefinition.idIman,
          passiveName: 'Imán',
          passiveIcon: AssetPaths.iconIman,
          evolvedId: WeaponDefinition.idHerraduraMagnetica,
          evolvedName: 'Herradura Magnética',
          evolvedIcon: AssetPaths.iconHerraduraMagnetica,
        ),
        _EvolutionGuideItem(
          baseId: WeaponDefinition.idCactusMaceta,
          baseName: 'Cactus en Maceta',
          baseIcon: AssetPaths.iconCactusMaceta,
          passiveId: PassiveDefinition.idFertilizante,
          passiveName: 'Fertilizante',
          passiveIcon: AssetPaths.iconFertilizante,
          evolvedId: WeaponDefinition.idCactusGatling,
          evolvedName: 'Cactus Gatling',
          evolvedIcon: AssetPaths.iconCactusGatling,
        ),
      ];

  int _estimatedHalfTokens(GameSessionState state) {
    final looted = state.runTokens.value;
    final killMilestone = state.runKills.value ~/ 350;
    final timeMilestone = (state.exactElapsedSeconds / 180.0).floor();
    return (looted + killMilestone + timeMilestone) ~/ 2;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.game.sessionState;

    return ColoredBox(
      color: WesternCartoonTheme.inkBlack.withValues(alpha: 0.84),
      child: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            state.currentHp,
            state.maxHp,
            state.playerLevel,
            state.elapsedWholeSeconds,
            state.runKills,
            state.runGold,
            state.runTokens,
            state.equippedWeapons,
            state.equippedPassives,
            state.skillGroups,
            state.activeSkillGroup,
          ]),
          builder: (context, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final isLandscape =
                    constraints.maxWidth > constraints.maxHeight;
                final isWide =
                    constraints.maxWidth >= 740 ||
                    (isLandscape && constraints.maxWidth >= 620);
                final isShort = constraints.maxHeight < 500;
                final compact = isShort || constraints.maxWidth < 450;

                if (_confirmingRetreat) {
                  return _buildRetreatConfirmationModal(
                    state: state,
                    compact: compact,
                  );
                }

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(compact ? 10 : 20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Container(
                        padding: EdgeInsets.all(compact ? 12 : 20),
                        decoration: WesternCartoonTheme.wantedPosterDecoration(
                          borderRadius: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _buildPauseHeader(state: state, compact: compact),
                            SizedBox(height: compact ? 8 : 14),
                            if (isWide)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    flex: 6,
                                    child: _buildEquippedSection(
                                      state: state,
                                      compact: compact,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    flex: 5,
                                    child: _buildEvolutionGuideSection(
                                      state: state,
                                      compact: compact,
                                    ),
                                  ),
                                ],
                              )
                            else ...<Widget>[
                              _buildEquippedSection(
                                state: state,
                                compact: compact,
                              ),
                              const SizedBox(height: 10),
                              _buildEvolutionGuideSection(
                                state: state,
                                compact: compact,
                              ),
                            ],
                            SizedBox(height: compact ? 10 : 16),
                            _buildActionButtons(
                              isWide: isWide,
                              compact: compact,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildRetreatConfirmationModal({
    required GameSessionState state,
    required bool compact,
  }) {
    final halfGold = state.runGold.value ~/ 2;
    final halfTokens = _estimatedHalfTokens(state);

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 12 : 22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Container(
            key: const Key('pause_retreat_confirm_modal'),
            padding: EdgeInsets.all(compact ? 14 : 22),
            decoration: WesternCartoonTheme.wantedPosterDecoration(
              borderRadius: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: compact ? 8 : 10,
                  ),
                  decoration: WesternCartoonTheme.saloonPanelDecoration(
                    borderRadius: 14,
                    borderColor: WesternCartoonTheme.banditCrimson,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.warning_amber_rounded,
                        color: WesternCartoonTheme.sheriffGold,
                        size: compact ? 22 : 26,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '¿RETIRARSE DEL DUELO?',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WesternCartoonTheme.outlinedDisplayStyle(
                            fontSize: compact ? 17 : 22,
                            color: WesternCartoonTheme.sheriffGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 10 : 14),
                Text(
                  'Si te retiras ahora, solo obtendrás el 50% de lo obtenido en esta partida.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: WesternCartoonTheme.inkBlack,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 13.5 : 15.5,
                    height: 1.28,
                  ),
                ),
                SizedBox(height: compact ? 10 : 14),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: compact ? 8 : 10,
                  ),
                  decoration: BoxDecoration(
                    color: WesternCartoonTheme.saloonWoodDark.withValues(
                      alpha: 0.92,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: WesternCartoonTheme.inkBlack,
                      width: 2.0,
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 6,
                    children: <Widget>[
                      WesternGoldBadge(
                        gold: halfGold,
                        prefix: '+',
                        compact: true,
                      ),
                      WesternStatPill(
                        assetIcon: AssetPaths.iconCasinoToken,
                        label: 'Fichas (50%):',
                        value: '+$halfTokens',
                        accentColor: WesternCartoonTheme.sheriffGold,
                        compact: true,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 12 : 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: WesternPlankButton(
                        label: 'CANCELAR',
                        icon: Icons.close_rounded,
                        fillColor: WesternCartoonTheme.saloonWoodMid,
                        compact: true,
                        onPressed: () {
                          setState(() => _confirmingRetreat = false);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: WesternPlankButton(
                        label: 'CONFIRMAR RETIRADA',
                        icon: Icons.exit_to_app_rounded,
                        fillColor: WesternCartoonTheme.banditCrimson,
                        compact: true,
                        onPressed: () {
                          setState(() => _confirmingRetreat = false);
                          widget.game.retreatFromRun();
                        },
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
  }

  Widget _buildPauseHeader({
    required GameSessionState state,
    required bool compact,
  }) {
    final portraitPath = AssetPaths.portraitForCharacter(
      state.activeCharacterId,
    );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 8 : 10,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 16),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: compact ? 38 : 48,
                height: compact ? 38 : 48,
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.desertSandLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: WesternCartoonTheme.sheriffGold,
                    width: 2.2,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: WesternAssetImage(
                    assetPath: portraitPath,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'PARTIDA EN PAUSA',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: compact ? 18 : 26,
                      ),
                    ),
                    Text(
                      '${state.activeCharacterName} • NVL ${state.playerLevel.value} • HP ${state.currentHp.value.ceil()}/${state.maxHp.value.ceil()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WesternCartoonTheme.parchmentAged,
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 11.5 : 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              WesternStatPill(
                icon: Icons.timer_rounded,
                value: state.formattedClock,
                compact: true,
              ),
              WesternStatPill(
                assetIcon: AssetPaths.iconSkullKill,
                value: '${state.runKills.value}',
                compact: true,
              ),
              WesternGoldBadge(gold: state.runGold.value, compact: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEquippedSection({
    required GameSessionState state,
    required bool compact,
  }) {
    final groups = state.skillGroups.value;
    final activeIdx = state.activeSkillGroup.value;
    final groupCount = groups.isEmpty ? 2 : groups.length;

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.parchmentCream.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (var gIdx = 0; gIdx < groupCount; gIdx++) ...<Widget>[
            if (gIdx > 0) const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final slots = gIdx < groups.length
                    ? groups[gIdx]
                    : const <EquippedSlotInfo>[];
                final groupNum = gIdx + 1;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            'GRUPO $groupNum (${slots.length}/${WeaponCatalog.slotsPerSkillGroup}) ${activeIdx == gIdx ? "• ACTIVO" : ""}',
                            style: const TextStyle(
                              color: WesternCartoonTheme.inkBlack,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (activeIdx != gIdx)
                          GestureDetector(
                            onTap: () => widget.game.switchSkillGroup(gIdx),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: WesternCartoonTheme.cactusGreen,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'ACTIVAR G$groupNum',
                                style: const TextStyle(
                                  color: WesternCartoonTheme.parchmentCream,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _buildDetailedSlotWrap(
                      slots: slots,
                      maxSlots: WeaponCatalog.slotsPerSkillGroup,
                      emptyLabel: 'Slot libre',
                      compact: compact,
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailedSlotWrap({
    required List<EquippedSlotInfo> slots,
    required int maxSlots,
    required String emptyLabel,
    required bool compact,
  }) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (var i = 0; i < maxSlots; i++)
          _PauseLoadoutBadge(
            slot: i < slots.length ? slots[i] : null,
            emptyLabel: emptyLabel,
            compact: compact,
          ),
      ],
    );
  }

  Widget _buildEvolutionGuideSection({
    required GameSessionState state,
    required bool compact,
  }) {
    final allSlots = state.skillGroups.value.expand((g) => g);
    final weaponIds = <String, int>{
      for (final w in allSlots)
        if (!w.isPassive) w.id: w.level,
    };
    final passiveIds = <String>{
      for (final p in allSlots)
        if (p.isPassive) p.id,
    };

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: WesternCartoonTheme.saloonWoodDark.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WesternCartoonTheme.inkBlack, width: 2.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: WesternCartoonTheme.sheriffGold,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'RECETAS DE EVOLUCIÓN (ARMA NVL 5 + PASIVA)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WesternCartoonTheme.sheriffGold,
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final recipe in _canonicalRecipes)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _buildRecipeRow(
                recipe: recipe,
                hasEvolved: weaponIds.containsKey(recipe.evolvedId),
                baseLevel: weaponIds[recipe.baseId] ?? 0,
                hasPassive: passiveIds.contains(recipe.passiveId),
                compact: compact,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecipeRow({
    required _EvolutionGuideItem recipe,
    required bool hasEvolved,
    required int baseLevel,
    required bool hasPassive,
    required bool compact,
  }) {
    final iconDim = compact ? 24.0 : 28.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: hasEvolved
            ? WesternCartoonTheme.evolvedViolet.withValues(alpha: 0.35)
            : WesternCartoonTheme.saloonWoodMid.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasEvolved
              ? WesternCartoonTheme.sheriffGold
              : WesternCartoonTheme.inkBlack,
          width: 1.6,
        ),
      ),
      child: Row(
        children: <Widget>[
          _RecipeMiniIcon(
            assetPath: recipe.baseIcon,
            size: iconDim,
            highlighted: baseLevel >= 5 || hasEvolved,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 3),
            child: Text(
              '+',
              style: TextStyle(
                color: WesternCartoonTheme.parchmentCream,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
          _RecipeMiniIcon(
            assetPath: recipe.passiveIcon,
            size: iconDim,
            highlighted: hasPassive || hasEvolved,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 3),
            child: Text(
              '=',
              style: TextStyle(
                color: WesternCartoonTheme.sheriffGold,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
          _RecipeMiniIcon(
            assetPath: recipe.evolvedIcon,
            size: iconDim,
            highlighted: hasEvolved,
            isEvolved: true,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  recipe.evolvedName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: hasEvolved
                        ? WesternCartoonTheme.sheriffGold
                        : WesternCartoonTheme.parchmentCream,
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                  ),
                ),
                Text(
                  '${recipe.baseName} N5 + ${recipe.passiveName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WesternCartoonTheme.parchmentAged,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _promptRetreatConfirmation() {
    WesternAudioService.instance.playButtonTap();
    setState(() => _confirmingRetreat = true);
  }

  Widget _buildActionButtons({required bool isWide, required bool compact}) {
    if (isWide) {
      return Row(
        children: <Widget>[
          Expanded(
            child: WesternPlankButton(
              label: 'REANUDAR',
              icon: Icons.play_arrow_rounded,
              fillColor: WesternCartoonTheme.cactusGreen,
              compact: compact,
              onPressed: widget.game.resumeRun,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: WesternPlankButton(
              label: 'AJUSTES',
              icon: Icons.tune_rounded,
              compact: compact,
              onPressed: () => widget.game.openSettings(fromPause: true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: WesternPlankButton(
              label: 'REINICIAR DUELO',
              icon: Icons.refresh_rounded,
              fillColor: WesternCartoonTheme.sunsetOrange,
              compact: compact,
              onPressed: widget.game.restartRun,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: WesternPlankButton(
              label: 'RETIRARSE',
              icon: Icons.exit_to_app_rounded,
              fillColor: WesternCartoonTheme.banditCrimson,
              compact: compact,
              onPressed: _promptRetreatConfirmation,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        WesternPlankButton(
          label: 'REANUDAR',
          icon: Icons.play_arrow_rounded,
          fillColor: WesternCartoonTheme.cactusGreen,
          width: double.infinity,
          compact: compact,
          onPressed: widget.game.resumeRun,
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: WesternPlankButton(
                label: 'AJUSTES',
                icon: Icons.tune_rounded,
                compact: true,
                onPressed: () => widget.game.openSettings(fromPause: true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: WesternPlankButton(
                label: 'REINICIAR DUELO',
                icon: Icons.refresh_rounded,
                fillColor: WesternCartoonTheme.sunsetOrange,
                compact: true,
                onPressed: widget.game.restartRun,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        WesternPlankButton(
          label: 'RETIRARSE',
          icon: Icons.exit_to_app_rounded,
          fillColor: WesternCartoonTheme.banditCrimson,
          width: double.infinity,
          compact: compact,
          onPressed: _promptRetreatConfirmation,
        ),
      ],
    );
  }
}

class _PauseLoadoutBadge extends StatelessWidget {
  const _PauseLoadoutBadge({
    required this.slot,
    required this.emptyLabel,
    required this.compact,
  });

  final EquippedSlotInfo? slot;
  final String emptyLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = slot;
    if (s == null) {
      return Container(
        width: compact ? 38 : 44,
        height: compact ? 38 : 44,
        decoration: WesternCartoonTheme.slotBoxDecoration(isEmpty: true),
        child: const Center(
          child: Icon(
            Icons.horizontal_rule_rounded,
            size: 16,
            color: WesternCartoonTheme.parchmentAged,
          ),
        ),
      );
    }

    return Tooltip(
      message: '${s.name} (Nvl ${s.level}/${s.maxLevel})',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: WesternCartoonTheme.slotBoxDecoration(
          isEvolved: s.isEvolved,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: compact ? 24 : 28,
              height: compact ? 24 : 28,
              child: Image.asset(s.iconFlutterPath, fit: BoxFit.contain),
            ),
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: WesternCartoonTheme.parchmentCream,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                    ),
                  ),
                  Text(
                    s.isEvolved ? '★ EVOLUCIÓN' : 'Nvl ${s.level}/${s.maxLevel}',
                    style: TextStyle(
                      color: s.isEvolved
                          ? WesternCartoonTheme.sheriffGold
                          : WesternCartoonTheme.parchmentAged,
                      fontWeight: FontWeight.w900,
                      fontSize: 9.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeMiniIcon extends StatelessWidget {
  const _RecipeMiniIcon({
    required this.assetPath,
    required this.size,
    required this.highlighted,
    this.isEvolved = false,
  });

  final String assetPath;
  final double size;
  final bool highlighted;
  final bool isEvolved;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: isEvolved
            ? WesternCartoonTheme.evolvedViolet.withValues(alpha: 0.7)
            : WesternCartoonTheme.inkBlack.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: highlighted
              ? WesternCartoonTheme.sheriffGold
              : WesternCartoonTheme.parchmentAged.withValues(alpha: 0.45),
          width: highlighted ? 1.8 : 1.2,
        ),
      ),
      child: WesternAssetImage(assetPath: assetPath),
    );
  }
}

class _EvolutionGuideItem {
  const _EvolutionGuideItem({
    required this.baseId,
    required this.baseName,
    required this.baseIcon,
    required this.passiveId,
    required this.passiveName,
    required this.passiveIcon,
    required this.evolvedId,
    required this.evolvedName,
    required this.evolvedIcon,
  });

  final String baseId;
  final String baseName;
  final String baseIcon;
  final String passiveId;
  final String passiveName;
  final String passiveIcon;
  final String evolvedId;
  final String evolvedName;
  final String evolvedIcon;
}
