import 'dart:async' show unawaited;
import 'dart:math' show max;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../assets/asset_paths.dart';
import '../audio/western_audio_service.dart';
import 'character_model.dart';
import 'game_session_state.dart';
import 'meta_progression.dart';

enum AchievementCategory {
  combat('Combate'),
  survival('Supervivencia'),
  arsenal('Arsenal'),
  saloon('Saloon y Casino');

  const AchievementCategory(this.label);

  final String label;
}

/// Immutable definition of one unlockable Wild West achievement.
class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.iconAsset,
    required this.targetValue,
  });

  final String id;
  final String title;
  final String description;
  final AchievementCategory category;
  final String iconAsset;
  final int targetValue;
}

/// Persistent real-time Achievement tracker evaluating combat, survival,
/// weapon evolutions, Cantina upgrades, and Saloon Slot Machine milestones.
///
/// Whenever an achievement unlocks in real time (mid-duel or in menus), it
/// persists immediately to `SharedPreferences` and pushes a subtle toast banner
/// via [activeToast].
class AchievementService extends ChangeNotifier {
  AchievementService({
    required this.metaProgression,
    required this.sessionState,
    SharedPreferences? preferences,
  }) : _prefs = preferences {
    _attachListeners();
  }

  static const String _keyUnlockedIds = 'hnc_unlocked_achievements';
  static const String _keyBossesDefeated = 'hnc_total_bosses_defeated';
  static const String _keyWeaponsEvolved = 'hnc_total_weapons_evolved';

  static const List<AchievementDefinition> catalog = <AchievementDefinition>[
    AchievementDefinition(
      id: 'primera_baja',
      title: 'Primera Sangre',
      description: 'Derrota a tu primer forajido en el desierto.',
      category: AchievementCategory.combat,
      iconAsset: AssetPaths.iconSkullKill,
      targetValue: 1,
    ),
    AchievementDefinition(
      id: 'cazador_50',
      title: 'Cazarrecompensas',
      description: 'Derrota a 50 enemigos en un mismo duelo.',
      category: AchievementCategory.combat,
      iconAsset: AssetPaths.iconRevolverAccionSimple,
      targetValue: 50,
    ),
    AchievementDefinition(
      id: 'terror_canon_200',
      title: 'Terror del Cañón',
      description: 'Derrota a 200 enemigos en un mismo duelo.',
      category: AchievementCategory.combat,
      iconAsset: AssetPaths.iconDobleRevolver,
      targetValue: 200,
    ),
    AchievementDefinition(
      id: 'leyenda_gatillo_500',
      title: 'Leyenda del Gatillo',
      description: 'Acumula 500 enemigos derrotados en tu historial.',
      category: AchievementCategory.combat,
      iconAsset: AssetPaths.iconWinchesterGiratorio,
      targetValue: 500,
    ),
    AchievementDefinition(
      id: 'mata_jefe',
      title: 'Cae la Ley Corrupta',
      description: 'Derrota a un Jefe del desierto en pleno duelo.',
      category: AchievementCategory.combat,
      iconAsset: AssetPaths.bossChest,
      targetValue: 1,
    ),
    AchievementDefinition(
      id: 'sobrevive_90s',
      title: 'Bautismo de Arena',
      description: 'Sobrevive el primer minuto y medio (01:30) de duelo.',
      category: AchievementCategory.survival,
      iconAsset: AssetPaths.xpStarBronze,
      targetValue: 90,
    ),
    AchievementDefinition(
      id: 'sobrevive_3m',
      title: 'Sol del Mediodía',
      description: 'Sobrevive 3 minutos (03:00) en el desierto.',
      category: AchievementCategory.survival,
      iconAsset: AssetPaths.xpStarSilver,
      targetValue: 180,
    ),
    AchievementDefinition(
      id: 'sobrevive_5m',
      title: 'Cinco Minutos de Plomo',
      description: 'Sobrevive 5 minutos (05:00) contra la horda.',
      category: AchievementCategory.survival,
      iconAsset: AssetPaths.xpStarGold,
      targetValue: 300,
    ),
    AchievementDefinition(
      id: 'sobrevive_10m',
      title: 'Forajido Inmortal',
      description: 'Sobrevive 10 minutos (10:00) en un duelo épico.',
      category: AchievementCategory.survival,
      iconAsset: AssetPaths.iconPlacaHierro,
      targetValue: 600,
    ),
    AchievementDefinition(
      id: 'primera_evolucion',
      title: 'Alquimista de Pólvora',
      description: 'Evoluciona cualquier arma a su forma definitiva.',
      category: AchievementCategory.arsenal,
      iconAsset: AssetPaths.iconC4SigloXix,
      targetValue: 1,
    ),
    AchievementDefinition(
      id: 'arsenal_completo',
      title: 'Armado Hasta los Dientes',
      description: 'Completa un grupo entero de 4 habilidades en pleno duelo.',
      category: AchievementCategory.arsenal,
      iconAsset: AssetPaths.iconCactusGatling,
      targetValue: 4,
    ),
    AchievementDefinition(
      id: 'fiebre_oro_250',
      title: 'Fiebre del Oro',
      description: 'Reúne 250 monedas de oro en una sola partida.',
      category: AchievementCategory.saloon,
      iconAsset: AssetPaths.iconGoldCoin,
      targetValue: 250,
    ),
    AchievementDefinition(
      id: 'primer_giro',
      title: 'Suerte en el Saloon',
      description: 'Realiza tu primera tirada en la Tragaperras de la Cantina.',
      category: AchievementCategory.saloon,
      iconAsset: AssetPaths.iconCasinoToken,
      targetValue: 1,
    ),
    AchievementDefinition(
      id: 'apostador_25',
      title: 'Maestro de la Ruleta',
      description: 'Acumula 25 tiradas en la Tragaperras de la Cantina.',
      category: AchievementCategory.saloon,
      iconAsset: AssetPaths.iconHerraduraMagnetica,
      targetValue: 25,
    ),
    AchievementDefinition(
      id: 'banda_10_vaqueros',
      title: 'Banda de Forajidos',
      description: 'Desbloquea al menos 10 vaqueros jugables.',
      category: AchievementCategory.saloon,
      iconAsset: AssetPaths.iconBotasEspuelas,
      targetValue: 10,
    ),
    AchievementDefinition(
      id: 'coleccion_completa_29',
      title: 'Leyenda del Salvaje Oeste',
      description: 'Desbloquea todos los 29 personajes del juego.',
      category: AchievementCategory.saloon,
      iconAsset: AssetPaths.iconCasinoToken,
      targetValue: 29,
    ),
    AchievementDefinition(
      id: 'mito_legendario',
      title: 'Mito del Viejo Oeste',
      description: 'Recluta un vaquero de rareza Legendaria.',
      category: AchievementCategory.saloon,
      iconAsset: AssetPaths.iconRevolverColosal,
      targetValue: 1,
    ),
    AchievementDefinition(
      id: 'cantina_nivel_max',
      title: 'Cliente Distinguido',
      description: 'Sube cualquier mejora al Nivel 10 en La Cantina.',
      category: AchievementCategory.saloon,
      iconAsset: AssetPaths.iconWhiskyAnejo,
      targetValue: 10,
    ),
  ];

  static const Set<String> _legendaryIds = <String>{
    CharacterModel.idJineteCalavera,
    CharacterModel.idTifonRojo,
    CharacterModel.idBotasAcero,
    CharacterModel.idEspikeEspacial,
    CharacterModel.idDonCentauro,
  };

  final MetaProgression metaProgression;
  final GameSessionState sessionState;

  SharedPreferences? _prefs;
  int _suppressionDepth = 0;
  int _totalBossesDefeated = 0;
  int _totalWeaponsEvolved = 0;
  final Set<String> _unlockedIds = <String>{};
  final List<AchievementDefinition> _toastQueue = <AchievementDefinition>[];

  /// Optional hook invoked only when a genuinely new achievement unlocks live
  /// (never during initial boot load or cloud snapshot merges).
  VoidCallback? onLiveUnlock;

  final ValueNotifier<AchievementDefinition?> activeToast =
      ValueNotifier<AchievementDefinition?>(null);

  bool get _suppressToasts => _suppressionDepth > 0;
  Set<String> get unlockedIds => Set<String>.unmodifiable(_unlockedIds);
  int get unlockedCount => _unlockedIds.length;
  int get totalCount => catalog.length;
  int get totalBossesDefeated => _totalBossesDefeated;
  int get totalWeaponsEvolved => _totalWeaponsEvolved;

  bool isUnlocked(String achievementId) => _unlockedIds.contains(achievementId);

  /// Executes [action] while suppressing achievement unlock toasts and sounds.
  Future<T> runWithToastsSuppressed<T>(Future<T> Function() action) async {
    _suppressionDepth += 1;
    try {
      return await action();
    } finally {
      _suppressionDepth = max(0, _suppressionDepth - 1);
    }
  }

  /// Clears any queued or currently displayed toast banner without firing audio.
  void clearPendingToasts() {
    _toastQueue.clear();
    if (activeToast.value != null) {
      activeToast.value = null;
    }
  }

  void _attachListeners() {
    metaProgression.addListener(evaluateAll);
    sessionState.runKills.addListener(evaluateAll);
    sessionState.elapsedWholeSeconds.addListener(evaluateAll);
    sessionState.runGold.addListener(evaluateAll);
    sessionState.equippedWeapons.addListener(evaluateAll);
    sessionState.equippedPassives.addListener(evaluateAll);
  }

  /// Loads persisted achievement unlocks without triggering pop-up toasts for
  /// already-earned achievements.
  Future<void> load() async {
    await runWithToastsSuppressed(() async {
      clearPendingToasts();
      _prefs ??= await SharedPreferences.getInstance();
      final prefs = _prefs!;
      final saved = prefs.getStringList(_keyUnlockedIds) ?? const <String>[];
      _unlockedIds.addAll(saved.where((id) => id.isNotEmpty));
      _totalBossesDefeated = max(
        _totalBossesDefeated,
        prefs.getInt(_keyBossesDefeated) ?? 0,
      );
      _totalWeaponsEvolved = max(
        _totalWeaponsEvolved,
        prefs.getInt(_keyWeaponsEvolved) ?? 0,
      );
      evaluateAll();
      await _persistNow();
    });
    notifyListeners();
  }

  /// Evaluates current progress value (`0 .. targetValue`) for [def].
  int currentProgressFor(AchievementDefinition def) {
    if (_unlockedIds.contains(def.id)) {
      return def.targetValue;
    }
    switch (def.id) {
      case 'primera_baja':
      case 'leyenda_gatillo_500':
        final liveKills =
            metaProgression.totalKills + sessionState.runKills.value;
        return liveKills.clamp(0, def.targetValue);
      case 'cazador_50':
      case 'terror_canon_200':
        return sessionState.runKills.value.clamp(0, def.targetValue);
      case 'mata_jefe':
        return _totalBossesDefeated.clamp(0, def.targetValue);
      case 'sobrevive_90s':
      case 'sobrevive_3m':
      case 'sobrevive_5m':
      case 'sobrevive_10m':
        final best = metaProgression.bestSurvivalSeconds.floor();
        final live = sessionState.elapsedWholeSeconds.value;
        return (live > best ? live : best).clamp(0, def.targetValue);
      case 'primera_evolucion':
        final hasLiveEvo = sessionState.equippedWeapons.value.any(
          (s) => s.isEvolved,
        );
        final count = _totalWeaponsEvolved + (hasLiveEvo ? 1 : 0);
        return count.clamp(0, def.targetValue);
      case 'arsenal_completo':
        final activeGroupFill =
            sessionState.equippedWeapons.value.length +
            sessionState.equippedPassives.value.length;
        return activeGroupFill.clamp(0, def.targetValue);
      case 'fiebre_oro_250':
        return sessionState.runGold.value.clamp(0, def.targetValue);
      case 'primer_giro':
      case 'apostador_25':
        return metaProgression.totalSlotSpins.clamp(0, def.targetValue);
      case 'banda_10_vaqueros':
      case 'coleccion_completa_29':
        return metaProgression.unlockedCharacterIds.length.clamp(
          0,
          def.targetValue,
        );
      case 'mito_legendario':
        final hasLeg = metaProgression.unlockedCharacterIds.any(
          _legendaryIds.contains,
        );
        return hasLeg ? 1 : 0;
      case 'cantina_nivel_max':
        var maxLvl = 0;
        for (final charId in metaProgression.unlockedCharacterIds) {
          for (final u in CantinaUpgradeType.values) {
            final lvl = metaProgression.cantinaLevel(u, characterId: charId);
            if (lvl > maxLvl) {
              maxLvl = lvl;
            }
          }
        }
        return maxLvl.clamp(0, def.targetValue);
      default:
        return 0;
    }
  }

  /// Checks all achievements in real time and unlocks any newly completed ones.
  void evaluateAll() {
    var changed = false;
    var unlockedLive = false;
    for (final def in catalog) {
      if (_unlockedIds.contains(def.id)) {
        continue;
      }
      if (currentProgressFor(def) >= def.targetValue) {
        _unlockedIds.add(def.id);
        changed = true;
        if (!_suppressToasts) {
          unlockedLive = true;
          _enqueueToast(def);
        }
      }
    }
    if (changed) {
      _persistAsync();
      notifyListeners();
      if (unlockedLive) {
        onLiveUnlock?.call();
      }
    }
  }

  void recordBossDefeated() {
    _totalBossesDefeated += 1;
    unawaited(_persistCounter(_keyBossesDefeated, _totalBossesDefeated));
    evaluateAll();
  }

  void recordWeaponEvolved() {
    _totalWeaponsEvolved += 1;
    unawaited(_persistCounter(_keyWeaponsEvolved, _totalWeaponsEvolved));
    evaluateAll();
  }

  void _enqueueToast(AchievementDefinition def) {
    if (activeToast.value == null) {
      activeToast.value = def;
      WesternAudioService.instance.playAchievementUnlocked();
    } else if (!_toastQueue.any((d) => d.id == def.id) &&
        activeToast.value?.id != def.id) {
      _toastQueue.add(def);
    }
  }

  /// Called when the subtle real-time toast finishes its animation cycle.
  void dismissCurrentToast() {
    if (_toastQueue.isNotEmpty) {
      final next = _toastQueue.removeAt(0);
      activeToast.value = next;
      WesternAudioService.instance.playAchievementUnlocked();
    } else {
      activeToast.value = null;
    }
  }

  Future<void> resetAchievements() async {
    _unlockedIds.clear();
    _toastQueue.clear();
    _totalBossesDefeated = 0;
    _totalWeaponsEvolved = 0;
    activeToast.value = null;
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;
    await prefs.remove(_keyUnlockedIds);
    await prefs.remove(_keyBossesDefeated);
    await prefs.remove(_keyWeaponsEvolved);
    notifyListeners();
  }

  Future<void> _persistNow() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setStringList(
      _keyUnlockedIds,
      _unlockedIds.toList(growable: false),
    );
  }

  Future<void> _persistCounter(String key, int value) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setInt(key, value);
  }

  void _persistAsync() {
    unawaited(_persistNow());
  }

  @override
  void dispose() {
    metaProgression.removeListener(evaluateAll);
    sessionState.runKills.removeListener(evaluateAll);
    sessionState.elapsedWholeSeconds.removeListener(evaluateAll);
    sessionState.runGold.removeListener(evaluateAll);
    sessionState.equippedWeapons.removeListener(evaluateAll);
    sessionState.equippedPassives.removeListener(evaluateAll);
    activeToast.dispose();
    super.dispose();
  }

  /// Merges unlocked achievements and boss/evolution counters from a cloud save
  /// without firing pop-up toasts for previously earned achievements.
  Future<void> mergeCloudSnapshot(Map<String, dynamic> cloud) async {
    if (cloud.isEmpty) return;
    await runWithToastsSuppressed(() async {
      clearPendingToasts();
      _prefs ??= await SharedPreferences.getInstance();
      final prefs = _prefs!;
      final list = cloud['unlockedAchievements'];
      if (list is List) {
        for (final id in list) {
          final clean = id.toString();
          if (clean.isNotEmpty) {
            _unlockedIds.add(clean);
          }
        }
      }
      final bosses = cloud['totalBossesDefeated'];
      final bossesInt = bosses is num
          ? bosses.toInt()
          : int.tryParse('${bosses ?? ''}');
      if (bossesInt != null && bossesInt > _totalBossesDefeated) {
        _totalBossesDefeated = bossesInt;
        await prefs.setInt(_keyBossesDefeated, _totalBossesDefeated);
      }
      final evolved = cloud['totalWeaponsEvolved'];
      final evolvedInt = evolved is num
          ? evolved.toInt()
          : int.tryParse('${evolved ?? ''}');
      if (evolvedInt != null && evolvedInt > _totalWeaponsEvolved) {
        _totalWeaponsEvolved = evolvedInt;
        await prefs.setInt(_keyWeaponsEvolved, _totalWeaponsEvolved);
      }
      evaluateAll();
      await _persistNow();
    });
    notifyListeners();
  }
}
