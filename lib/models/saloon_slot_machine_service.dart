import 'dart:math';

import 'package:flutter/foundation.dart';

import '../audio/western_audio_service.dart';
import 'character_model.dart';
import 'meta_progression.dart';

/// Explicit state machine of the Vintage Saloon Slot Machine.
enum SlotSpinState {
  idle,
  pullingLever,
  spinning,
  stoppingReels,
  revealingCard,
}

/// Canonical 5 Western reel symbols matching `assets/images/ui/slot_reels_sheet.png`
/// (`320x64` = 5 cells of `64x64`).
enum SlotReelSymbol {
  sheriffStar(0, 'Estrella de Sheriff'),
  horseshoe(1, 'Herradura de la Suerte'),
  cowboyHat(2, 'Sombrero Vaquero'),
  skull(3, 'Calavera Forajida'),
  diamond(4, 'Diamante del Saloon');

  const SlotReelSymbol(this.cellIndex, this.label);

  final int cellIndex;
  final String label;
}

/// Aggregated summary of a multi-spin batch (`x1`, `x5`, `x10`, `x100`).
class SlotBatchSpinSummary {
  const SlotBatchSpinSummary({
    required this.spinCount,
    required this.newlyUnlockedCharacters,
    required this.duplicateCount,
    required this.totalDuplicateGold,
  });

  final int spinCount;
  final List<CharacterModel> newlyUnlockedCharacters;
  final int duplicateCount;
  final int totalDuplicateGold;

  bool get isMultiSpin => spinCount > 1;
}

/// Complete resolved outcome of a Saloon Slot Machine pull (single or multi-spin).
class SlotSpinOutcome {
  const SlotSpinOutcome({
    required this.character,
    required this.rarity,
    required this.reelSymbols,
    required this.isNewUnlock,
    required this.hasDramaticAnticipation,
    this.duplicateReward,
    this.batchSummary,
  });

  final CharacterModel character;
  final CharacterRarity rarity;
  final List<SlotReelSymbol> reelSymbols;
  final bool isNewUnlock;
  final bool hasDramaticAnticipation;
  final DuplicateSlotReward? duplicateReward;
  final SlotBatchSpinSummary? batchSummary;

  bool get isDuplicate => !isNewUnlock;
  bool get isMultiSpin => batchSummary != null && batchSummary!.isMultiSpin;
}

/// Service managing weighted rarity rolls, locked-cowboy prioritization,
/// duplicate conversion, `SharedPreferences` persistence, and spin states
/// (`idle` -> `pullingLever` -> `spinning` -> `stoppingReels` -> `revealingCard`).
class SaloonSlotMachineService extends ChangeNotifier {
  SaloonSlotMachineService({
    required this.metaProgression,
    Random? rng,
  }) : _rng = rng ?? Random();

  /// Exact weighted drop probabilities required by design:
  /// Común 50%, Raro 30%, Épico 15%, Legendario 5%.
  static const Map<CharacterRarity, double> rarityProbabilities =
      <CharacterRarity, double>{
        CharacterRarity.common: 0.50,
        CharacterRarity.rare: 0.30,
        CharacterRarity.epic: 0.15,
        CharacterRarity.legendary: 0.05,
      };

  final MetaProgression metaProgression;
  final Random _rng;

  SlotSpinState _state = SlotSpinState.idle;
  SlotSpinOutcome? _lastOutcome;
  int _stoppedReelCount = 0;

  SlotSpinState get state => _state;
  SlotSpinOutcome? get lastOutcome => _lastOutcome;
  int get stoppedReelCount => _stoppedReelCount;
  bool get isBusy => _state != SlotSpinState.idle;

  /// Rolls a [CharacterRarity] using the exact 50% / 30% / 15% / 5% distribution.
  CharacterRarity rollWeightedRarity([double? overrideUnitRoll]) {
    final u = (overrideUnitRoll ?? _rng.nextDouble()).clamp(0.0, 0.999999);
    if (u < 0.50) {
      return CharacterRarity.common;
    }
    if (u < 0.80) {
      return CharacterRarity.rare;
    }
    if (u < 0.95) {
      return CharacterRarity.epic;
    }
    return CharacterRarity.legendary;
  }

  /// Resolves the 3 reel symbols displayed when the 3 reels lock in for [rarity].
  List<SlotReelSymbol> symbolsForRarity(CharacterRarity rarity) {
    switch (rarity) {
      case CharacterRarity.common:
        return const <SlotReelSymbol>[
          SlotReelSymbol.cowboyHat,
          SlotReelSymbol.cowboyHat,
          SlotReelSymbol.cowboyHat,
        ];
      case CharacterRarity.rare:
        return const <SlotReelSymbol>[
          SlotReelSymbol.horseshoe,
          SlotReelSymbol.horseshoe,
          SlotReelSymbol.horseshoe,
        ];
      case CharacterRarity.epic:
        return const <SlotReelSymbol>[
          SlotReelSymbol.skull,
          SlotReelSymbol.skull,
          SlotReelSymbol.sheriffStar,
        ];
      case CharacterRarity.legendary:
        return const <SlotReelSymbol>[
          SlotReelSymbol.diamond,
          SlotReelSymbol.diamond,
          SlotReelSymbol.diamond,
        ];
    }
  }

  /// Supported batch pull counts (`1`, `5`, `10`, `100` Fichas).
  static const List<int> supportedBatchCounts = <int>[1, 5, 10, 100];

  /// Transitions into `SlotSpinState.pullingLever` if idle and affordable.
  bool beginLeverPull({int spinCount = 1}) {
    if (_state != SlotSpinState.idle ||
        !metaProgression.canAffordSlotSpins(spinCount)) {
      return false;
    }
    _stoppedReelCount = 0;
    _setState(SlotSpinState.pullingLever);
    return true;
  }

  /// Cancels an unconfirmed lever pull back to `idle` without charging tokens.
  void cancelLeverPull() {
    if (_state == SlotSpinState.pullingLever) {
      _setState(SlotSpinState.idle);
    }
  }

  /// Single-spin convenience wrapper around [startMultiSpin].
  Future<SlotSpinOutcome?> startSpin(CharacterCatalog catalog) =>
      startMultiSpin(catalog, spinCount: 1);

  /// Charges `spinCount` Fichas (`1`, `5`, `10`, or `100`), executes all
  /// weighted rolls, unlocks new characters, awards gold-only compensation for
  /// repeated pulls, persists atomically in `SharedPreferences`, and enters
  /// `SlotSpinState.spinning` showcasing the best pull of the batch.
  Future<SlotSpinOutcome?> startMultiSpin(
    CharacterCatalog catalog, {
    int spinCount = 1,
  }) async {
    if (spinCount < 1) {
      return null;
    }
    if (_state != SlotSpinState.idle && _state != SlotSpinState.pullingLever) {
      return null;
    }
    final paid = await metaProgression.payForSlotSpin(spinCount: spinCount);
    if (!paid) {
      _setState(SlotSpinState.idle);
      return null;
    }

    WesternAudioService.instance.playSlotLeverPull();

    final workingUnlocked = <String>{...metaProgression.unlockedCharacterIds};
    final newlyUnlockedChars = <CharacterModel>[];
    final newlyUnlockedIds = <String>[];
    var duplicateCount = 0;
    var totalDuplicateGold = 0;

    CharacterModel? bestHero;
    var bestIsNewUnlock = false;
    DuplicateSlotReward? bestDupReward;

    for (var i = 0; i < spinCount; i++) {
      final rolledRarity = rollWeightedRarity();
      final tierCandidates = catalog
          .byRarity(rolledRarity)
          .where((c) => !c.isUnlockedByDefault)
          .toList(growable: false);
      final effectivePool = tierCandidates.isNotEmpty
          ? tierCandidates
          : catalog.slotMachinePool;

      final chosen = effectivePool[_rng.nextInt(effectivePool.length)];
      final bool isNew = !workingUnlocked.contains(chosen.id);
      DuplicateSlotReward? dupReward;

      if (isNew) {
        workingUnlocked.add(chosen.id);
        newlyUnlockedIds.add(chosen.id);
        newlyUnlockedChars.add(chosen);
      } else {
        duplicateCount += 1;
        final gold = chosen.rarity.duplicateGoldReward;
        totalDuplicateGold += gold;
        dupReward = DuplicateSlotReward(goldAwarded: gold);
      }

      if (bestHero == null) {
        bestHero = chosen;
        bestIsNewUnlock = isNew;
        bestDupReward = dupReward;
      } else {
        // Prefer newly unlocked characters first, then higher rarity!
        final betterNew = isNew && !bestIsNewUnlock;
        final sameNewHigherRarity =
            (isNew == bestIsNewUnlock) &&
            (chosen.rarity.index > bestHero.rarity.index);
        if (betterNew || sameNewHigherRarity) {
          bestHero = chosen;
          bestIsNewUnlock = isNew;
          bestDupReward = dupReward;
        }
      }
    }

    await metaProgression.commitSlotBatchRewards(
      newlyUnlockedIds: newlyUnlockedIds,
      totalDuplicateGold: totalDuplicateGold,
    );

    final showcaseHero = bestHero!;
    final summary = SlotBatchSpinSummary(
      spinCount: spinCount,
      newlyUnlockedCharacters: List<CharacterModel>.unmodifiable(
        newlyUnlockedChars,
      ),
      duplicateCount: duplicateCount,
      totalDuplicateGold: totalDuplicateGold,
    );

    final outcome = SlotSpinOutcome(
      character: showcaseHero,
      rarity: showcaseHero.rarity,
      reelSymbols: symbolsForRarity(showcaseHero.rarity),
      isNewUnlock: bestIsNewUnlock,
      hasDramaticAnticipation:
          showcaseHero.rarity == CharacterRarity.epic ||
          showcaseHero.rarity == CharacterRarity.legendary,
      duplicateReward: spinCount == 1
          ? bestDupReward
          : (totalDuplicateGold > 0
                ? DuplicateSlotReward(goldAwarded: totalDuplicateGold)
                : null),
      batchSummary: summary,
    );

    _lastOutcome = outcome;
    _stoppedReelCount = 0;
    _setState(SlotSpinState.spinning);
    return outcome;
  }

  /// Advances from `spinning` into sequential reel braking (`stoppingReels`).
  void beginStoppingReels() {
    if (_state == SlotSpinState.spinning) {
      _stoppedReelCount = 0;
      _setState(SlotSpinState.stoppingReels);
    }
  }

  /// Marks reel [reelIndex] (`0`, `1`, `2`) as locked in during `stoppingReels`.
  void markReelStopped(int reelIndex) {
    if (_state != SlotSpinState.stoppingReels) {
      return;
    }
    final nextCount = max(_stoppedReelCount, reelIndex + 1).clamp(0, 3);
    if (nextCount != _stoppedReelCount) {
      _stoppedReelCount = nextCount;
      WesternAudioService.instance.playSlotReelLocked();
      notifyListeners();
    }
  }

  /// Enters `SlotSpinState.revealingCard` once all 3 reels have stopped.
  void revealOutcomeCard() {
    if (_state == SlotSpinState.stoppingReels ||
        _state == SlotSpinState.spinning) {
      _stoppedReelCount = 3;
      final out = _lastOutcome;
      if (out != null) {
        WesternAudioService.instance.playSlotRevealByRarity(out.rarity);
      }
      _setState(SlotSpinState.revealingCard);
    }
  }

  /// Dismisses the revealed character card and returns to `SlotSpinState.idle`.
  void dismissRevealAndReset() {
    _stoppedReelCount = 0;
    _setState(SlotSpinState.idle);
  }

  void _setState(SlotSpinState next) {
    if (_state != next) {
      _state = next;
      notifyListeners();
    }
  }
}
