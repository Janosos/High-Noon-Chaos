import 'dart:math';

import 'package:flutter/foundation.dart';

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

/// Complete resolved outcome of a Saloon Slot Machine pull.
class SlotSpinOutcome {
  const SlotSpinOutcome({
    required this.character,
    required this.rarity,
    required this.reelSymbols,
    required this.isNewUnlock,
    required this.hasDramaticAnticipation,
    this.duplicateReward,
  });

  final CharacterModel character;
  final CharacterRarity rarity;
  final List<SlotReelSymbol> reelSymbols;
  final bool isNewUnlock;
  final bool hasDramaticAnticipation;
  final DuplicateSlotReward? duplicateReward;

  bool get isDuplicate => !isNewUnlock;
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

  /// Transitions into `SlotSpinState.pullingLever` if idle and affordable.
  bool beginLeverPull() {
    if (_state != SlotSpinState.idle || !metaProgression.canAffordSlotSpin) {
      return false;
    }
    _stoppedReelCount = 0;
    _setState(SlotSpinState.pullingLever);
    return true;
  }

  /// Cancels an unconfirmed lever pull back to `idle` without charging gold/tokens.
  void cancelLeverPull() {
    if (_state == SlotSpinState.pullingLever) {
      _setState(SlotSpinState.idle);
    }
  }

  /// Charges the spin cost (`3 Fichas` or `150 Oro`), computes the weighted
  /// outcome (prioritizing locked characters in the rolled rarity, or converting
  /// duplicates into Casino Tokens + Cantina stat bonus), persists immediately
  /// in `SharedPreferences`, and enters `SlotSpinState.spinning`.
  Future<SlotSpinOutcome?> startSpin(CharacterCatalog catalog) async {
    if (_state != SlotSpinState.idle && _state != SlotSpinState.pullingLever) {
      return null;
    }
    final paid = await metaProgression.payForSlotSpin();
    if (!paid) {
      _setState(SlotSpinState.idle);
      return null;
    }

    final rolledRarity = rollWeightedRarity();
    final tierCandidates = catalog
        .byRarity(rolledRarity)
        .where((c) => !c.isUnlockedByDefault)
        .toList(growable: false);

    final effectivePool = tierCandidates.isNotEmpty
        ? tierCandidates
        : catalog.slotMachinePool;

    // Prioritize locked characters within the rolled rarity tier!
    final lockedInTier = effectivePool
        .where((c) => !metaProgression.isCharacterUnlocked(c.id))
        .toList(growable: false);

    final CharacterModel chosen;
    final bool isNewUnlock;
    DuplicateSlotReward? duplicateReward;

    if (lockedInTier.isNotEmpty) {
      chosen = lockedInTier[_rng.nextInt(lockedInTier.length)];
      isNewUnlock = true;
      await metaProgression.unlockCharacterFromSlot(chosen.id);
    } else {
      chosen = effectivePool[_rng.nextInt(effectivePool.length)];
      isNewUnlock = false;
      duplicateReward = await metaProgression.grantDuplicateSlotReward(
        chosen,
        rng: _rng,
      );
    }

    final outcome = SlotSpinOutcome(
      character: chosen,
      rarity: chosen.rarity,
      reelSymbols: symbolsForRarity(chosen.rarity),
      isNewUnlock: isNewUnlock,
      hasDramaticAnticipation:
          chosen.rarity == CharacterRarity.epic ||
          chosen.rarity == CharacterRarity.legendary,
      duplicateReward: duplicateReward,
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
      notifyListeners();
    }
  }

  /// Enters `SlotSpinState.revealingCard` once all 3 reels have stopped.
  void revealOutcomeCard() {
    if (_state == SlotSpinState.stoppingReels ||
        _state == SlotSpinState.spinning) {
      _stoppedReelCount = 3;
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
