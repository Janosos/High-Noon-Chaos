import 'package:material_ui/material_ui.dart';

import '../../assets/asset_paths.dart';
import '../../game/high_noon_game.dart';
import '../../models/meta_progression.dart';
import '../theme/western_cartoon_theme.dart';

/// Saloon bar storefront overlay connected to [MetaProgression] (`SharedPreferences`)
/// for purchasing the 5 permanent Cantina stat upgrades (`0..5` levels each).
class CantinaOverlay extends StatelessWidget {
  const CantinaOverlay({required this.game, super.key});

  final HighNoonGame game;

  String _iconForUpgrade(CantinaUpgradeType type) {
    switch (type) {
      case CantinaUpgradeType.damage:
        return AssetPaths.iconWhiskyAnejo;
      case CantinaUpgradeType.maxHp:
        return AssetPaths.iconPlacaHierro;
      case CantinaUpgradeType.moveSpeed:
        return AssetPaths.iconBotasEspuelas;
      case CantinaUpgradeType.magnet:
        return AssetPaths.iconIman;
      case CantinaUpgradeType.greed:
        return AssetPaths.iconBolsaPepitas;
    }
  }

  String _formattedBonus(CantinaUpgradeType type, int level) {
    final total = level * type.bonusPerLevel;
    switch (type) {
      case CantinaUpgradeType.damage:
        return '+${(total * 100).round()}% Daño';
      case CantinaUpgradeType.maxHp:
        return '+${total.round()} Vida Máx';
      case CantinaUpgradeType.moveSpeed:
        return '+${(total * 100).round()}% Velocidad';
      case CantinaUpgradeType.magnet:
        return '+${(total * 100).round()}% Imán';
      case CantinaUpgradeType.greed:
        return '+${(total * 100).round()}% Oro';
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = game.metaProgression;

    return AnimatedBuilder(
      animation: meta,
      builder: (context, _) {
        final bonuses = meta.statBonuses;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            final isShort = constraints.maxHeight < 500;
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
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          WesternCartoonTheme.inkBlack.withValues(alpha: 0.84),
                          WesternCartoonTheme.saloonWoodDark.withValues(
                            alpha: 0.90,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : 22,
                      vertical: compact ? 6 : 14,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 980),
                        child: Column(
                          children: <Widget>[
                            _buildSaloonHeader(compact: compact),
                            SizedBox(height: compact ? 6 : 10),
                            _buildBonusesSummaryStrip(
                              bonuses: bonuses,
                              compact: compact,
                            ),
                            SizedBox(height: compact ? 6 : 12),
                            Expanded(
                              child: SingleChildScrollView(
                                child: isWide
                                    ? _buildTwoColumnShelf(compact: compact)
                                    : _buildSingleColumnShelf(compact: compact),
                              ),
                            ),
                            SizedBox(height: compact ? 6 : 12),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: <Widget>[
                                WesternPlankButton(
                                  label: 'VOLVER AL SALOON',
                                  icon: Icons.arrow_back_rounded,
                                  fillColor: WesternCartoonTheme.saloonWoodDark,
                                  compact: compact,
                                  onPressed: game.showMainMenu,
                                ),
                                WesternPlankButton(
                                  label: 'SALIR AL DUELO',
                                  icon: Icons.play_arrow_rounded,
                                  fillColor: WesternCartoonTheme.cactusGreen,
                                  compact: compact,
                                  onPressed: game.startRun,
                                ),
                              ],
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

  Widget _buildSaloonHeader({required bool compact}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 18,
        vertical: compact ? 8 : 12,
      ),
      decoration: WesternCartoonTheme.saloonPanelDecoration(borderRadius: 18),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.local_bar_rounded,
                color: WesternCartoonTheme.sheriffGold,
                size: compact ? 22 : 28,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'LA CANTINA DEL SALOON',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WesternCartoonTheme.outlinedDisplayStyle(
                        fontSize: compact ? 18 : 26,
                      ),
                    ),
                    if (!compact)
                      const Text(
                        'Mejoras permanentes servidas bien frías para todos tus duelos.',
                        style: TextStyle(
                          color: WesternCartoonTheme.parchmentAged,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          WesternGoldBadge(
            gold: game.metaProgression.totalGold,
            compact: compact,
          ),
        ],
      ),
    );
  }

  Widget _buildBonusesSummaryStrip({
    required CantinaStatBonuses bonuses,
    required bool compact,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 14,
        vertical: compact ? 5 : 8,
      ),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 12),
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        spacing: 8,
        runSpacing: 4,
        children: <Widget>[
          _BonusPillText(
            label: 'Daño',
            value: '+${(bonuses.damageMultiplierBonus * 100).round()}%',
          ),
          _BonusPillText(
            label: 'Vida Máx',
            value: '+${bonuses.flatMaxHpBonus.round()}',
          ),
          _BonusPillText(
            label: 'Velocidad',
            value: '+${(bonuses.moveSpeedMultiplierBonus * 100).round()}%',
          ),
          _BonusPillText(
            label: 'Imán',
            value: '+${(bonuses.magnetMultiplierBonus * 100).round()}%',
          ),
          _BonusPillText(
            label: 'Oro',
            value: '+${(bonuses.goldMultiplierBonus * 100).round()}%',
          ),
        ],
      ),
    );
  }

  Widget _buildTwoColumnShelf({required bool compact}) {
    const upgrades = CantinaUpgradeType.values;
    return LayoutBuilder(
      builder: (context, inner) {
        final cardW = ((inner.maxWidth - 14) / 2).clamp(240.0, 520.0);
        return Wrap(
          spacing: 14,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: <Widget>[
            for (final upgrade in upgrades)
              SizedBox(
                width: cardW,
                child: _buildUpgradeCard(upgrade, compact: compact),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSingleColumnShelf({required bool compact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final upgrade in CantinaUpgradeType.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildUpgradeCard(upgrade, compact: compact),
          ),
      ],
    );
  }

  Widget _buildUpgradeCard(
    CantinaUpgradeType upgrade, {
    required bool compact,
  }) {
    final meta = game.metaProgression;
    final level = meta.cantinaLevel(upgrade);
    final maxed = meta.isCantinaMaxed(upgrade);
    final cost = meta.nextCantinaUpgradeCost(upgrade);
    final canAfford = meta.canAffordCantinaUpgrade(upgrade);

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: WesternCartoonTheme.wantedPosterDecoration(borderRadius: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: compact ? 46 : 56,
                height: compact ? 46 : 56,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: WesternCartoonTheme.saloonWoodDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: WesternCartoonTheme.inkBlack,
                    width: 2.6,
                  ),
                ),
                child: WesternAssetImage(assetPath: _iconForUpgrade(upgrade)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            upgrade.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: WesternCartoonTheme.inkBlack,
                              fontWeight: FontWeight.w900,
                              fontSize: compact ? 15 : 17,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: maxed
                                ? WesternCartoonTheme.sheriffGold
                                : WesternCartoonTheme.saloonWoodDark,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: WesternCartoonTheme.inkBlack,
                              width: 1.6,
                            ),
                          ),
                          child: Text(
                            'Nvl $level/${upgrade.maxLevel}',
                            style: TextStyle(
                              color: maxed
                                  ? WesternCartoonTheme.inkBlack
                                  : WesternCartoonTheme.sheriffGold,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      upgrade.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: WesternCartoonTheme.saloonWoodDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 10),

          // Level Pips (0..5) + Accumulated Bonus Badge
          Row(
            children: <Widget>[
              for (var i = 0; i < upgrade.maxLevel; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: Container(
                    width: compact ? 18 : 22,
                    height: compact ? 10 : 12,
                    decoration: BoxDecoration(
                      color: i < level
                          ? WesternCartoonTheme.sheriffGold
                          : WesternCartoonTheme.saloonWoodDark.withValues(
                              alpha: 0.25,
                            ),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: WesternCartoonTheme.inkBlack,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _formattedBonus(upgrade, level),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WesternCartoonTheme.cactusGreen,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 10),

          // Purchase Button
          if (maxed)
            const WesternPlankButton(
              label: 'NIVEL MÁXIMO',
              icon: Icons.verified_rounded,
              fillColor: WesternCartoonTheme.sheriffGold,
              textColor: WesternCartoonTheme.inkBlack,
              width: double.infinity,
              compact: true,
              onPressed: null,
            )
          else
            WesternPlankButton(
              label: 'MEJORAR (${upgrade.statLabel})',
              goldCost: cost,
              fillColor: canAfford
                  ? WesternCartoonTheme.cactusGreen
                  : WesternCartoonTheme.saloonWoodDark,
              width: double.infinity,
              compact: true,
              onPressed: canAfford
                  ? () => meta.upgradeCantinaStat(upgrade)
                  : null,
            ),
        ],
      ),
    );
  }
}

class _BonusPillText extends StatelessWidget {
  const _BonusPillText({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          '$label: ',
          style: const TextStyle(
            color: WesternCartoonTheme.saloonWoodDark,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: WesternCartoonTheme.inkBlack,
            fontWeight: FontWeight.w900,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}
