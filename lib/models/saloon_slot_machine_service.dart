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
    this.totalBonusTokensWon = 0,
    this.guaranteedLegendariesCount = 0,
  });

  final int spinCount;
  final List<CharacterModel> newlyUnlockedCharacters;
  final int duplicateCount;
  final int totalDuplicateGold;
  final int totalBonusTokensWon;
  final int guaranteedLegendariesCount;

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
    this.tokenPrizeAwarded = 0,
    this.wasGuaranteedLegendaryPity = false,
    this.duplicateReward,
    this.batchSummary,
  });

  final CharacterModel character;
  final CharacterRarity rarity;
  final List<SlotReelSymbol> reelSymbols;
  final bool isNewUnlock;
  final bool hasDramaticAnticipation;
  final int tokenPrizeAwarded;
  final bool wasGuaranteedLegendaryPity;
  final DuplicateSlotReward? duplicateReward;
  final SlotBatchSpinSummary? batchSummary;

  bool get isTokenPrize => tokenPrizeAwarded > 0 && !isMultiSpin;
  bool get isDuplicate => !isNewUnlock && !isTokenPrize;
  bool get isMultiSpin => batchSummary != null && batchSummary!.isMultiSpin;
}

/// Service managing weighted rarity rolls, Ficha jackpot prizes (`1`, `5`, `10`,
/// `100`), 100-spin guaranteed random Legendary pity, duplicate gold conversion,
/// `SharedPreferences` persistence, and spin states.
class SaloonSlotMachineService extends ChangeNotifier {
  SaloonSlotMachineService({
    required this.metaProgression,
    Random? rng,
  }) : _rng = rng ?? Random();

  static const int legendaryPityThreshold =
      MetaProgression.legendaryPityGuaranteeSpins; // 100 spins

  /// Exact token prize probabilities (`1.85%` combined):
  /// - 100 Fichas: 0.10% (`0.0010`)
  /// - 10 Fichas:  0.25% (`0.0025`)
  /// - 5 Fichas:   0.50% (`0.0050`)
  /// - 1 Ficha:    1.00% (`0.0100`)
  static const Map<int, double> tokenPrizeProbabilities = <int, double>{
    100: 0.0010,
    10: 0.0025,
    5: 0.0050,
    1: 0.0100,
  };

  /// Reduced Epic & Legendary character probabilities (`98.15%` combined + `1.85%` Fichas = `100%`):
  /// - Común:      73.00%
  /// - Raro:       21.50%
  /// - Épico:       3.25%
  /// - Legendario:  0.40% (+ guaranteed random Legendary every 100 spins)
  static const Map<CharacterRarity, double> rarityProbabilities =
      <CharacterRarity, double>{
        CharacterRarity.common: 0.7300,
        CharacterRarity.rare: 0.2150,
        CharacterRarity.epic: 0.0325,
        CharacterRarity.legendary: 0.0040,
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

  /// Evaluates whether a `[0, 1)` roll awards a Ficha prize (`100`, `10`, `5`, `1`, or `0`).
  int rollTokenPrizeAmount([double? overrideUnitRoll]) {
    final u = (overrideUnitRoll ?? _rng.nextDouble()).clamp(0.0, 0.999999);
    if (u < 0.0010) {
      return 100;
    }
    if (u < 0.0035) {
      return 10;
    }
    if (u < 0.0085) {
      return 5;
    }
    if (u < 0.0185) {
      return 1;
    }
    return 0;
  }

  /// Rolls a [CharacterRarity] across the character segment (`[0.0185, 1.0)` or
  /// normalized `[0, 1)` when called directly with an override roll).
  CharacterRarity rollWeightedRarity([double? overrideUnitRoll]) {
    final u = (overrideUnitRoll ?? _rng.nextDouble()).clamp(0.0, 0.999999);
    if (u < 0.7485) {
      return CharacterRarity.common;
    }
    if (u < 0.9635) {
      return CharacterRarity.rare;
    }
    if (u < 0.9960) {
      return CharacterRarity.epic;
    }
    return CharacterRarity.legendary;
  }

  /// Resolves the 3 reel symbols displayed when the 3 reels lock in.
  List<SlotReelSymbol> symbolsForRarity(
    CharacterRarity rarity, {
    int tokenPrize = 0,
  }) {
    if (tokenPrize >= 100) {
      return const <SlotReelSymbol>[
        SlotReelSymbol.diamond,
        SlotReelSymbol.sheriffStar,
        SlotReelSymbol.diamond,
      ];
    }
    if (tokenPrize > 0) {
      return const <SlotReelSymbol>[
        SlotReelSymbol.sheriffStar,
        SlotReelSymbol.sheriffStar,
        SlotReelSymbol.sheriffStar,
      ];
    }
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

  bool beginLeverPull({int spinCount = 1}) {
    if (_state != SlotSpinState.idle ||
        !metaProgression.canAffordSlotSpins(spinCount)) {
      return false;
    }
    _stoppedReelCount = 0;
    _setState(SlotSpinState.pullingLever);
    return true;
  }

  void cancelLeverPull() {
    if (_state == SlotSpinState.pullingLever) {
      _setState(SlotSpinState.idle);
    }
  }

  Future<SlotSpinOutcome?> startSpin(CharacterCatalog catalog) =>
      startMultiSpin(catalog, spinCount: 1);

  /// Charges `spinCount` Fichas (`1`, `5`, `10`, or `100`), executes all rolls
  /// (including `1`/`5`/`10`/`100` Ficha prizes and the 100-spin guaranteed
  /// random Legendary pity), unlocks new characters, converts duplicates to
  /// Gold, and enters `SlotSpinState.spinning`.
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

    final startingPity = metaProgression.spinsTowardLegendaryPity;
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
    var totalBonusTokensWon = 0;
    var guaranteedLegendariesCount = 0;
    var workingPity = startingPity;

    CharacterModel? bestHero;
    var bestIsNewUnlock = false;
    var bestWasGuaranteedPity = false;
    DuplicateSlotReward? bestDupReward;
    var singleSpinTokenPrize = 0;

    for (var i = 0; i < spinCount; i++) {
      workingPity += 1;
      final bool isGuaranteedPitySpin = workingPity >= legendaryPityThreshold;

      if (isGuaranteedPitySpin) {
        workingPity = 0;
        guaranteedLegendariesCount += 1;
      } else {
        final unitRoll = _rng.nextDouble();
        final wonTokens = rollTokenPrizeAmount(unitRoll);
        if (wonTokens > 0) {
          totalBonusTokensWon += wonTokens;
          if (spinCount == 1) {
            singleSpinTokenPrize = wonTokens;
          }
          continue;
        }
        // Map remaining roll onto character rarity distribution
        final charRarity = rollWeightedRarity(unitRoll);
        final tierCandidates = catalog
            .byRarity(charRarity)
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
          final betterNew = isNew && !bestIsNewUnlock;
          final sameNewHigherRarity =
              (isNew == bestIsNewUnlock) &&
              (chosen.rarity.index > bestHero.rarity.index);
          if (betterNew || sameNewHigherRarity) {
            bestHero = chosen;
            bestIsNewUnlock = isNew;
            bestDupReward = dupReward;
            bestWasGuaranteedPity = false;
          }
        }
        continue;
      }

      // Guaranteed 100-spin random Legendary character!
      final legendaryPool = catalog
          .byRarity(CharacterRarity.legendary)
          .where((c) => !c.isUnlockedByDefault)
          .toList(growable: false);
      final effectiveLegendaries = legendaryPool.isNotEmpty
          ? legendaryPool
          : catalog.slotMachinePool;
      final guaranteedHero =
          effectiveLegendaries[_rng.nextInt(effectiveLegendaries.length)];
      final bool isNewLeg = !workingUnlocked.contains(guaranteedHero.id);
      DuplicateSlotReward? legDupReward;

      if (isNewLeg) {
        workingUnlocked.add(guaranteedHero.id);
        newlyUnlockedIds.add(guaranteedHero.id);
        newlyUnlockedChars.add(guaranteedHero);
      } else {
        duplicateCount += 1;
        final gold = guaranteedHero.rarity.duplicateGoldReward;
        totalDuplicateGold += gold;
        legDupReward = DuplicateSlotReward(goldAwarded: gold);
      }

      if (bestHero == null ||
          isNewLeg ||
          guaranteedHero.rarity.index >= bestHero.rarity.index) {
        bestHero = guaranteedHero;
        bestIsNewUnlock = isNewLeg;
        bestDupReward = legDupReward;
        bestWasGuaranteedPity = true;
      }
    }

    await metaProgression.commitSlotBatchRewards(
      newlyUnlockedIds: newlyUnlockedIds,
      totalDuplicateGold: totalDuplicateGold,
      bonusTokensAwarded: totalBonusTokensWon,
      nextLegendaryPityCounter: workingPity,
    );

    final showcaseHero = bestHero ?? catalog.byId(metaProgression.selectedCharacterId);
    final showcaseRarity = singleSpinTokenPrize >= 100
        ? CharacterRarity.legendary
        : (singleSpinTokenPrize >= 10
              ? CharacterRarity.epic
              : (singleSpinTokenPrize > 0
                    ? CharacterRarity.rare
                    : showcaseHero.rarity));

    final summary = SlotBatchSpinSummary(
      spinCount: spinCount,
      newlyUnlockedCharacters: List<CharacterModel>.unmodifiable(
        newlyUnlockedChars,
      ),
      duplicateCount: duplicateCount,
      totalDuplicateGold: totalDuplicateGold,
      totalBonusTokensWon: totalBonusTokensWon,
      guaranteedLegendariesCount: guaranteedLegendariesCount,
    );

    final outcome = SlotSpinOutcome(
      character: showcaseHero,
      rarity: showcaseRarity,
      reelSymbols: symbolsForRarity(
        showcaseRarity,
        tokenPrize: singleSpinTokenPrize,
      ),
      isNewUnlock: singleSpinTokenPrize > 0 ? false : bestIsNewUnlock,
      hasDramaticAnticipation:
          showcaseRarity == CharacterRarity.epic ||
          showcaseRarity == CharacterRarity.legendary ||
          singleSpinTokenPrize >= 10,
      tokenPrizeAwarded: singleSpinTokenPrize,
      wasGuaranteedLegendaryPity: bestWasGuaranteedPity,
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

  void beginStoppingReels() {
    if (_state == SlotSpinState.spinning) {
      _stoppedReelCount = 0;
      _setState(SlotSpinState.stoppingReels);
    }
  }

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
