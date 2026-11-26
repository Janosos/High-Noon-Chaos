import 'package:flame/components.dart';

/// Mixin implemented by every pooled Flame [Component] (`EnemyComponent`,
/// `ProjectileComponent`, `PickupComponent`, `FloatingTextComponent`) to
/// avoid heap allocations and Garbage Collector spikes during 60 FPS combat.
mixin Poolable on Component {
  bool _isPooledActive = false;

  /// Whether this component is currently acquired and live in the world.
  bool get isPooledActive => _isPooledActive;

  /// Invoked immediately when acquired from an [EntityPool].
  /// Implementations should reset timers, hit flags, opacity, and collision state.
  void onAcquire() {}

  /// Invoked immediately before returning to an [EntityPool].
  /// Implementations should clear target references and transient velocities.
  void onRelease() {}
}

/// Snapshot of allocation and reuse telemetry for an [EntityPool].
class PoolMetrics {
  const PoolMetrics({
    required this.name,
    required this.totalCreated,
    required this.activeCount,
    required this.availableCount,
    required this.peakActiveCount,
    required this.acquireCount,
    required this.reuseHits,
  });

  final String name;
  final int totalCreated;
  final int activeCount;
  final int availableCount;
  final int peakActiveCount;
  final int acquireCount;
  final int reuseHits;

  /// Fraction (`0.0..1.0`) of acquisitions satisfied without allocating.
  double get reuseRatio => acquireCount == 0 ? 1.0 : reuseHits / acquireCount;

  @override
  String toString() =>
      'PoolMetrics($name: active=$activeCount, free=$availableCount, '
      'created=$totalCreated, peak=$peakActiveCount, '
      'reuse=${(reuseRatio * 100).toStringAsFixed(1)}%)';
}

/// Generic O(1) object pool for Flame [Component] subclasses.
///
/// Designed for High Noon Chaos's mandatory pooling categories:
/// - `EnemyPool` (bandits, scorpions, mutant cacti, vultures, skeletons, bosses)
/// - `ProjectilePool` (bullets, dynamite, bottles, horseshoes, cactus spines)
/// - `PickupPool` (bronze/silver/gold Sheriff XP stars, gold coins, boss chests)
/// - `FloatingTextPool` (cartoon floating damage, crit, and heal numbers)
class EntityPool<T extends Component> {
  EntityPool({
    required this.name,
    required this.factory,
    int initialCapacity = 0,
    this.maxIdleCapacity = 2048,
    this.onAcquireHook,
    this.onReleaseHook,
  }) {
    if (initialCapacity > 0) {
      prewarm(initialCapacity);
    }
  }

  final String name;
  final T Function() factory;
  final int maxIdleCapacity;
  final void Function(T instance)? onAcquireHook;
  final void Function(T instance)? onReleaseHook;

  final List<T> _available = <T>[];
  final Set<T> _active = <T>{};

  int _totalCreated = 0;
  int _peakActiveCount = 0;
  int _acquireCount = 0;
  int _reuseHits = 0;

  int get activeCount => _active.length;
  int get availableCount => _available.length;
  int get totalCreated => _totalCreated;
  int get peakActiveCount => _peakActiveCount;

  /// Snapshot list of currently active entities safe against concurrent
  /// `acquire` / `release` mutations (e.g. when AoE explosions, fire puddles,
  /// lassos, or boomerangs defeat enemies mid-loop).
  List<T> get activeEntities => _active.toList(growable: false);

  /// Direct read-only view of the underlying active set for tight read-only
  /// scans (such as neighbor steering) that never `acquire` or `release`.
  Iterable<T> get unsafeActiveSet => _active;

  PoolMetrics get metrics => PoolMetrics(
    name: name,
    totalCreated: _totalCreated,
    activeCount: _active.length,
    availableCount: _available.length,
    peakActiveCount: _peakActiveCount,
    acquireCount: _acquireCount,
    reuseHits: _reuseHits,
  );

  /// Pre-allocates up to [targetIdleCount] reusable instances ahead of combat.
  void prewarm(int targetIdleCount) {
    while (_available.length < targetIdleCount &&
        _available.length < maxIdleCapacity) {
      _available.add(_createInstance());
    }
  }

  /// Acquires a recycled or newly created component in O(1) average time.
  ///
  /// Skips any component still flagged `isRemoving` during the current Flame
  /// tick so re-adding to `world` never races with pending lifecycle removal.
  /// If [mountTo] is provided, mounts the component onto [mountTo] when not
  /// already attached.
  T acquire({Component? mountTo}) {
    _acquireCount += 1;
    T? instance;

    for (var i = _available.length - 1; i >= 0; i--) {
      final candidate = _available[i];
      if (!candidate.isRemoving && !candidate.isMounted) {
        // O(1) swap-and-pop removal from free list.
        final last = _available.removeLast();
        if (i < _available.length) {
          _available[i] = last;
        }
        instance = candidate;
        _reuseHits += 1;
        break;
      }
    }

    instance ??= _createInstance();
    _active.add(instance);
    if (_active.length > _peakActiveCount) {
      _peakActiveCount = _active.length;
    }

    if (instance is Poolable) {
      instance._isPooledActive = true;
      instance.onAcquire();
    }
    onAcquireHook?.call(instance);

    if (mountTo != null && instance.parent != mountTo) {
      mountTo.add(instance);
    }
    return instance;
  }

  /// Recycles [instance] back into the pool in O(1) time and detaches it from
  /// its parent Flame component tree. Safe against duplicate calls.
  bool release(T instance) {
    if (!_active.remove(instance)) {
      return false;
    }

    if (instance is Poolable) {
      instance._isPooledActive = false;
      instance.onRelease();
    }
    onReleaseHook?.call(instance);

    if (instance.parent != null && !instance.isRemoving) {
      instance.removeFromParent();
    }

    if (_available.length < maxIdleCapacity) {
      _available.add(instance);
    }
    return true;
  }

  /// Releases all currently active instances (e.g. when restarting or ending a run).
  void releaseAll() {
    if (_active.isEmpty) {
      return;
    }
    final snapshot = _active.toList(growable: false);
    for (final entity in snapshot) {
      release(entity);
    }
  }

  /// Clears both active and idle buffers.
  void dispose() {
    releaseAll();
    _available.clear();
  }

  T _createInstance() {
    _totalCreated += 1;
    return factory();
  }
}

/// Centralized coordinator of named [EntityPool]s registered in `HighNoonGame`.
///
/// Canonical pool keys exposed for `Agent_Gameplay_Flame`:
/// - [keyEnemies] (`enemies`)
/// - [keyProjectiles] (`projectiles`)
/// - [keyPickups] (`pickups`)
/// - [keyFloatingTexts] (`floating_texts`)
class PoolRegistry {
  static const String keyEnemies = 'enemies';
  static const String keyProjectiles = 'projectiles';
  static const String keyPickups = 'pickups';
  static const String keyFloatingTexts = 'floating_texts';

  final Map<String, Object> _typedPools = <String, Object>{};

  /// Registers a typed [EntityPool] under [key] (replacing any previous pool).
  EntityPool<T> register<T extends Component>(String key, EntityPool<T> pool) {
    _typedPools[key] = pool;
    return pool;
  }

  /// Retrieves a previously registered typed [EntityPool] by [key].
  EntityPool<T>? maybeGet<T extends Component>(String key) {
    final stored = _typedPools[key];
    if (stored is EntityPool<T>) {
      return stored;
    }
    return null;
  }

  /// Retrieves a required typed [EntityPool] by [key].
  EntityPool<T> get<T extends Component>(String key) {
    final pool = maybeGet<T>(key);
    if (pool == null) {
      throw StateError('EntityPool<$T> "$key" has not been registered.');
    }
    return pool;
  }

  /// Sum of `activeCount` across every registered pool.
  int get totalActiveEntities {
    var sum = 0;
    for (final raw in _typedPools.values) {
      if (raw is EntityPool) {
        sum += raw.activeCount;
      }
    }
    return sum;
  }

  /// Metrics snapshot for every registered pool.
  List<PoolMetrics> get allMetrics {
    final result = <PoolMetrics>[];
    for (final raw in _typedPools.values) {
      if (raw is EntityPool) {
        result.add(raw.metrics);
      }
    }
    return result;
  }

  /// Releases all active entities across all registered pools.
  void releaseAll() {
    for (final raw in _typedPools.values) {
      if (raw is EntityPool) {
        raw.releaseAll();
      }
    }
  }

  void clear() {
    for (final raw in _typedPools.values) {
      if (raw is EntityPool) {
        raw.dispose();
      }
    }
    _typedPools.clear();
  }
}
