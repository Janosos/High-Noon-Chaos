import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'supabase_http_stub.dart'
    if (dart.library.io) 'supabase_http_io.dart'
    if (dart.library.js_interop) 'supabase_http_web.dart';

/// Supported Global Top 50 Ranking tabs (`Supervivencia`, `Bajas`, `Monedas`).
enum LeaderboardSortBy {
  survival('survival', 'Supervivencia'),
  kills('kills', 'Bajas'),
  coins('coins', 'Monedas');

  const LeaderboardSortBy(this.queryValue, this.label);

  final String queryValue;
  final String label;
}

enum RunSyncStatus { idle, notLoggedIn, submitting, saved, error }

/// Authenticated player account snapshot (`auth.users` + `public.profiles`).
class CowboyAccountUser {
  const CowboyAccountUser({
    required this.id,
    required this.email,
    required this.username,
    this.bestSurvivalSeconds = 0.0,
    this.totalKills = 0,
    this.totalCoins = 0,
    this.totalRuns = 0,
    this.globalRank,
  });

  final String id;
  final String email;
  final String username;
  final double bestSurvivalSeconds;
  final int totalKills;
  final int totalCoins;
  final int totalRuns;
  final int? globalRank;

  String get formattedBestTime {
    final secs = bestSurvivalSeconds.floor();
    final mm = (secs ~/ 60).toString().padLeft(2, '0');
    final ss = (secs % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }
}

/// One entry in the Global Top 50 Leaderboard (`public.profiles`).
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.favoriteCharacterId,
    required this.favoriteCharacterName,
    required this.survivalCharacterId,
    required this.survivalCharacterName,
    required this.survivalRunMaxLevel,
    required this.bestSurvivalSeconds,
    required this.bestRunKills,
    required this.bestPlayerLevel,
    required this.totalKills,
    required this.totalCoins,
    required this.totalRuns,
    required this.totalVictories,
    required this.unlockedCharactersCount,
    required this.achievementsUnlockedCount,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json, {int? rank}) {
    int asInt(Object? v, [int fallback = 0]) {
      if (v is int) return v;
      if (v is num) return v.round();
      if (v is String) return int.tryParse(v) ?? fallback;
      return fallback;
    }

    double asDouble(Object? v, [double fallback = 0.0]) {
      if (v is double) return v;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? fallback;
      return fallback;
    }

    final favCharId =
        (json['favoriteCharacterId'] ??
                json['favorite_character_id'] ??
                'arturo_morgan')
            .toString();
    final favCharName =
        (json['favoriteCharacterName'] ??
                json['favorite_character_name'] ??
                'Arthur Morgan')
            .toString();
    final bestLvl = asInt(
      json['bestPlayerLevel'] ?? json['best_player_level'],
      1,
    );
    final coinsVal = asInt(
      json['totalCoins'] ?? json['total_coins'] ?? json['total_gold_earned'],
    );

    return LeaderboardEntry(
      rank: rank ?? asInt(json['rank'], 1),
      userId: (json['userId'] ?? json['user_id'] ?? json['id'] ?? '').toString(),
      username: (json['username'] ?? 'forajido').toString(),
      favoriteCharacterId: favCharId,
      favoriteCharacterName: favCharName,
      survivalCharacterId:
          (json['survivalCharacterId'] ??
                  json['survival_character_id'] ??
                  favCharId)
              .toString(),
      survivalCharacterName:
          (json['survivalCharacterName'] ??
                  json['survival_character_name'] ??
                  favCharName)
              .toString(),
      survivalRunMaxLevel: asInt(
        json['survivalRunMaxLevel'] ?? json['survival_run_max_level'],
        bestLvl,
      ),
      bestSurvivalSeconds: asDouble(
        json['bestSurvivalSeconds'] ?? json['best_survival_seconds'],
      ),
      bestRunKills: asInt(json['bestRunKills'] ?? json['best_run_kills']),
      bestPlayerLevel: bestLvl,
      totalKills: asInt(json['totalKills'] ?? json['total_kills']),
      totalCoins: coinsVal,
      totalRuns: asInt(json['totalRuns'] ?? json['total_runs']),
      totalVictories: asInt(json['totalVictories'] ?? json['total_victories']),
      unlockedCharactersCount: asInt(
        json['unlockedCharactersCount'] ?? json['unlocked_characters_count'],
        1,
      ),
      achievementsUnlockedCount: asInt(
        json['achievementsUnlockedCount'] ??
            json['achievements_unlocked_count'],
      ),
    );
  }

  final int rank;
  final String userId;
  final String username;
  final String favoriteCharacterId;
  final String favoriteCharacterName;
  final String survivalCharacterId;
  final String survivalCharacterName;
  final int survivalRunMaxLevel;
  final double bestSurvivalSeconds;
  final int bestRunKills;
  final int bestPlayerLevel;
  final int totalKills;
  final int totalCoins;
  final int totalRuns;
  final int totalVictories;
  final int unlockedCharactersCount;
  final int achievementsUnlockedCount;

  String get formattedBestTime {
    final secs = bestSurvivalSeconds.floor();
    final mm = (secs ~/ 60).toString().padLeft(2, '0');
    final ss = (secs % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }
}

/// Manages Outlaw Account Authentication (`username`), Multiplatform Cloud Save,
/// and Global Top 50 Rankings (`Supervivencia`, `Bajas`, `Monedas`).
///
/// User-visible errors expose **only** standardized `HNC-*` error codes
/// (documented in `docs/ERROR_CODES.md`).
class SupabaseRankingService extends ChangeNotifier {
  SupabaseRankingService({
    SharedPreferences? preferences,
    SupabaseHttpTransport? transport,
    this.onCloudSnapshotReceived,
    this.onAuthenticatedUserActive,
    this.onBeforeLogout,
    this.onLoggedOut,
  }) : _prefs = preferences,
       _transport = transport ?? createPlatformHttpTransport();

  static const String _envPublicUrl1 = String.fromEnvironment(
    'NEXT_PUBLIC_SUPABASE_URL',
  );
  static const String _envPublicUrl2 = String.fromEnvironment('SUPABASE_URL');
  static const String _envAnonKey1 = String.fromEnvironment(
    'NEXT_PUBLIC_SUPABASE_ANON_KEY',
  );
  static const String _envAnonKey2 = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
  static const String _envPubKey1 = String.fromEnvironment(
    'NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY',
  );
  static const String _envPubKey2 = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static const String _keyAccessToken = 'hnc_sb_access_token';
  static const String _keyRefreshToken = 'hnc_sb_refresh_token';
  static const String _keyExpiresAt = 'hnc_sb_expires_at';
  static const String _keyUserId = 'hnc_sb_user_id';
  static const String _keyUserEmail = 'hnc_sb_user_email';
  static const String _keyUsername = 'hnc_sb_username';

  static final RegExp _usernameRegex = RegExp(r'^[A-Za-z0-9_.-]{3,24}$');
  static final RegExp _errorCodePattern = RegExp(r'HNC-[A-Z]+-\d{3}');

  SharedPreferences? _prefs;
  final SupabaseHttpTransport _transport;

  /// Invoked whenever a cloud save payload (`cloud_save_data`) arrives on login
  /// or profile refresh so multi-device progression merges automatically.
  Future<void> Function(Map<String, dynamic> cloudSave)?
      onCloudSnapshotReceived;

  /// Invoked when an authenticated [userId] becomes active so local progression
  /// binds to that account (and resets first if previously bound to another user).
  Future<void> Function(String userId)? onAuthenticatedUserActive;

  /// Invoked right before clearing the active session on logout so unsaved
  /// progress for the outgoing account can be synced safely.
  Future<void> Function()? onBeforeLogout;

  /// Invoked after logout clears the session so local progression resets and
  /// never leaks into a subsequent account on the same device.
  Future<void> Function()? onLoggedOut;

  bool _initialized = false;
  bool _configProbed = false;
  String _supabaseUrl = '';
  String _supabaseAnonKey = '';

  String? _accessToken;
  String? _refreshToken;
  int? _expiresAtEpochSec;
  CowboyAccountUser? _currentUser;

  bool _isAuthBusy = false;
  bool _isCloudSaving = false;
  String? _authError;
  String? _authNotice;

  bool _isLoadingLeaderboard = false;
  String? _leaderboardError;
  LeaderboardSortBy _sortBy = LeaderboardSortBy.survival;
  List<LeaderboardEntry> _top50 = const <LeaderboardEntry>[];

  RunSyncStatus _runSyncStatus = RunSyncStatus.idle;
  String? _runSyncMessage;
  int? _lastGlobalRank;

  bool get isInitialized => _initialized;
  bool get isAuthenticated =>
      _currentUser != null && (_accessToken?.isNotEmpty ?? false);
  CowboyAccountUser? get currentUser => _currentUser;
  bool get isAuthBusy => _isAuthBusy;
  bool get isCloudSaving => _isCloudSaving;
  String? get authError => _authError;
  String? get authNotice => _authNotice;

  bool get isLoadingLeaderboard => _isLoadingLeaderboard;
  String? get leaderboardError => _leaderboardError;
  LeaderboardSortBy get sortBy => _sortBy;
  List<LeaderboardEntry> get top50 => List<LeaderboardEntry>.unmodifiable(_top50);

  RunSyncStatus get runSyncStatus => _runSyncStatus;
  String? get runSyncMessage => _runSyncMessage;
  int? get lastGlobalRank => _lastGlobalRank;

  bool get hasServerApi => (_transport.sameOriginApiBase?.isNotEmpty ?? false);
  bool get hasDirectSupabaseConfig =>
      _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;

  static String formatErrorCode(String code) => 'Código de error: $code';

  static String _extractErrorCode(
    Map<String, dynamic>? payload, {
    required String fallbackCode,
  }) {
    final direct = payload?['code']?.toString();
    if (direct != null && _errorCodePattern.hasMatch(direct)) {
      return _errorCodePattern.firstMatch(direct)!.group(0)!;
    }
    final rawErr =
        payload?['error']?.toString() ??
        payload?['msg']?.toString() ??
        payload?['error_description']?.toString() ??
        '';
    final embedded = _errorCodePattern.firstMatch(rawErr);
    if (embedded != null) {
      return embedded.group(0)!;
    }
    if (RegExp(r'ocupado|profiles_username', caseSensitive: false).hasMatch(
      rawErr,
    )) {
      return 'HNC-AUTH-004';
    }
    if (RegExp(r'already|registered|exists', caseSensitive: false).hasMatch(
      rawErr,
    )) {
      return 'HNC-AUTH-005';
    }
    if (RegExp(r'invalid|credenciales|login', caseSensitive: false).hasMatch(
      rawErr,
    )) {
      return 'HNC-AUTH-006';
    }
    return fallbackCode;
  }

  static String _cleanVal(String? raw) {
    if (raw == null) return '';
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '[SENSITIVE]') return '';
    return trimmed;
  }

  String _resolveApiUrl(String apiPath) {
    final base = _transport.sameOriginApiBase;
    if (base != null && base.isNotEmpty) {
      final normalizedBase = base.endsWith('/')
          ? base.substring(0, base.length - 1)
          : base;
      return '$normalizedBase$apiPath';
    }
    return apiPath;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;

    final localEnv = _transport.readLocalPublicEnv();
    _supabaseUrl = _firstNonEmpty(<String?>[
      _envPublicUrl1,
      _envPublicUrl2,
      localEnv['NEXT_PUBLIC_SUPABASE_URL'],
      localEnv['SUPABASE_URL'],
    ]);
    _supabaseAnonKey = _firstNonEmpty(<String?>[
      _envAnonKey1,
      _envAnonKey2,
      _envPubKey1,
      _envPubKey2,
      localEnv['NEXT_PUBLIC_SUPABASE_ANON_KEY'],
      localEnv['SUPABASE_ANON_KEY'],
      localEnv['NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY'],
      localEnv['SUPABASE_PUBLISHABLE_KEY'],
    ]);

    final savedToken = prefs.getString(_keyAccessToken);
    final savedUid = prefs.getString(_keyUserId);
    final savedEmail = prefs.getString(_keyUserEmail);
    final savedUsername = prefs.getString(_keyUsername);

    if (savedToken != null &&
        savedToken.isNotEmpty &&
        savedUid != null &&
        savedUid.isNotEmpty) {
      _accessToken = savedToken;
      _refreshToken = prefs.getString(_keyRefreshToken);
      _expiresAtEpochSec = prefs.getInt(_keyExpiresAt);
      _currentUser = CowboyAccountUser(
        id: savedUid,
        email: savedEmail ?? '',
        username: (savedUsername != null && savedUsername.isNotEmpty)
            ? savedUsername
            : 'forajido',
      );
      await onAuthenticatedUserActive?.call(savedUid);
    }

    _initialized = true;
    notifyListeners();

    if (hasServerApi) {
      await _ensurePublicConfigProbed();
    }
    if (isAuthenticated && (hasServerApi || hasDirectSupabaseConfig)) {
      await refreshProfileSilently();
    }
  }

  String _firstNonEmpty(List<String?> candidates) {
    for (final item in candidates) {
      final cleaned = _cleanVal(item);
      if (cleaned.isNotEmpty) return cleaned;
    }
    return '';
  }

  Future<void> _ensurePublicConfigProbed() async {
    if (_configProbed || hasDirectSupabaseConfig || !hasServerApi) {
      return;
    }
    _configProbed = true;
    final resp = await _transport.send(
      method: 'GET',
      url: _resolveApiUrl('/api/public-config'),
    );
    if (!resp.isOk) return;
    final decoded = _tryDecodeMap(resp.body);
    if (decoded == null) return;
    final remoteUrl = _cleanVal(decoded['supabaseUrl']?.toString());
    final remoteAnon = _cleanVal(decoded['supabaseAnonKey']?.toString());
    if (remoteUrl.isNotEmpty && remoteAnon.isNotEmpty) {
      _supabaseUrl = remoteUrl;
      _supabaseAnonKey = remoteAnon;
      notifyListeners();
    }
  }

  void clearAuthFeedback() {
    if (_authError != null || _authNotice != null) {
      _authError = null;
      _authNotice = null;
      notifyListeners();
    }
  }

  /// Registers a new cowboy account with non-duplicate `username`, `email`, and `password`.
  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final cleanUsername = username.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (!_usernameRegex.hasMatch(cleanUsername)) {
      _authError = formatErrorCode('HNC-AUTH-001');
      _authNotice = null;
      notifyListeners();
      return false;
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      _authError = formatErrorCode('HNC-AUTH-002');
      _authNotice = null;
      notifyListeners();
      return false;
    }
    if (password.length < 6) {
      _authError = formatErrorCode('HNC-AUTH-003');
      _authNotice = null;
      notifyListeners();
      return false;
    }

    _isAuthBusy = true;
    _authError = null;
    _authNotice = null;
    notifyListeners();

    try {
      await _ensurePublicConfigProbed();

      if (hasServerApi) {
        final resp = await _transport.send(
          method: 'POST',
          url: _resolveApiUrl('/api/auth/register'),
          headers: const <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, String>{
            'username': cleanUsername,
            'email': cleanEmail,
            'password': password,
          }),
        );
        final data = _tryDecodeMap(resp.body);
        if (resp.isOk && data != null) {
          if (data['accessToken'] != null) {
            await _applyAuthPayload(data, fallbackUsername: cleanUsername);
            _authNotice = 'Cuenta @$cleanUsername activa.';
            return true;
          }
          if (data['requiresLogin'] == true) {
            _authNotice = 'Cuenta @$cleanUsername creada. Inicia sesión.';
            return true;
          }
        } else if (resp.statusCode != 404 &&
            resp.statusCode != 502 &&
            resp.statusCode != 503) {
          final code = _extractErrorCode(
            data,
            fallbackCode: resp.statusCode == 409
                ? 'HNC-AUTH-004'
                : 'HNC-AUTH-500',
          );
          _authError = formatErrorCode(code);
          return false;
        }
      }

      if (!hasDirectSupabaseConfig) {
        _authError = formatErrorCode('HNC-CFG-001');
        return false;
      }

      // Pre-check case-insensitive username availability
      final checkResp = await _transport.send(
        method: 'GET',
        url:
            '$_supabaseUrl/rest/v1/profiles?select=id&username=ilike.${Uri.encodeQueryComponent(cleanUsername)}&limit=1',
        headers: _supabasePublicHeaders(),
      );
      if (checkResp.isOk && checkResp.body.trim().startsWith('[')) {
        final existing = jsonDecode(checkResp.body) as List<dynamic>;
        if (existing.isNotEmpty) {
          _authError = formatErrorCode('HNC-AUTH-004');
          return false;
        }
      }

      final signUpResp = await _transport.send(
        method: 'POST',
        url: '$_supabaseUrl/auth/v1/signup',
        headers: _supabasePublicHeaders(),
        body: jsonEncode(<String, Object>{
          'email': cleanEmail,
          'password': password,
          'data': <String, String>{'username': cleanUsername},
        }),
      );
      final signUpData = _tryDecodeMap(signUpResp.body);
      if (!signUpResp.isOk || signUpData == null) {
        final code = _extractErrorCode(
          signUpData,
          fallbackCode: 'HNC-AUTH-500',
        );
        _authError = formatErrorCode(code);
        return false;
      }

      final token = signUpData['access_token']?.toString();
      final userMap = signUpData['user'] is Map<String, dynamic>
          ? signUpData['user'] as Map<String, dynamic>
          : signUpData;
      final uid = userMap['id']?.toString() ?? '';

      if (token != null && token.isNotEmpty && uid.isNotEmpty) {
        await _persistSession(
          accessToken: token,
          refreshToken: signUpData['refresh_token']?.toString(),
          expiresAt: _asIntOrNull(signUpData['expires_at']),
          user: CowboyAccountUser(
            id: uid,
            email: cleanEmail,
            username: cleanUsername,
          ),
        );
        _authNotice = 'Cuenta @$cleanUsername activa.';
        return true;
      }

      _authNotice = 'Cuenta @$cleanUsername creada. Inicia sesión.';
      return true;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  /// Signs in an existing cowboy using email (or username) + password.
  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    final cleanId = identifier.trim();
    if (cleanId.isEmpty || password.isEmpty) {
      _authError = formatErrorCode('HNC-AUTH-008');
      _authNotice = null;
      notifyListeners();
      return false;
    }

    _isAuthBusy = true;
    _authError = null;
    _authNotice = null;
    notifyListeners();

    try {
      await _ensurePublicConfigProbed();

      if (hasServerApi) {
        final resp = await _transport.send(
          method: 'POST',
          url: _resolveApiUrl('/api/auth/login'),
          headers: const <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, String>{
            'identifier': cleanId,
            'email': cleanId,
            'password': password,
          }),
        );
        final data = _tryDecodeMap(resp.body);
        if (resp.isOk && data != null && data['accessToken'] != null) {
          await _applyAuthPayload(data, fallbackUsername: cleanId);
          _authNotice = 'Sesión activa como @${_currentUser!.username}.';
          return true;
        } else if (resp.statusCode != 404 &&
            resp.statusCode != 502 &&
            resp.statusCode != 503) {
          final code = _extractErrorCode(data, fallbackCode: 'HNC-AUTH-006');
          _authError = formatErrorCode(code);
          return false;
        }
      }

      if (!hasDirectSupabaseConfig) {
        _authError = formatErrorCode('HNC-CFG-001');
        return false;
      }

      final tokenResp = await _transport.send(
        method: 'POST',
        url: '$_supabaseUrl/auth/v1/token?grant_type=password',
        headers: _supabasePublicHeaders(),
        body: jsonEncode(<String, String>{
          'email': cleanId.toLowerCase(),
          'password': password,
        }),
      );
      final tokenData = _tryDecodeMap(tokenResp.body);
      if (!tokenResp.isOk || tokenData == null) {
        _authError = formatErrorCode(
          _extractErrorCode(tokenData, fallbackCode: 'HNC-AUTH-006'),
        );
        return false;
      }

      final token = tokenData['access_token']?.toString() ?? '';
      final userMap = tokenData['user'] as Map<String, dynamic>? ?? const {};
      final uid = userMap['id']?.toString() ?? '';
      final userEmail = userMap['email']?.toString() ?? cleanId;
      final metaMap =
          userMap['user_metadata'] as Map<String, dynamic>? ?? const {};
      var resolvedUsername =
          metaMap['username']?.toString() ?? userEmail.split('@').first;

      final profResp = await _transport.send(
        method: 'GET',
        url: '$_supabaseUrl/rest/v1/profiles?select=*&id=eq.$uid&limit=1',
        headers: _supabasePublicHeaders(bearerToken: token),
      );
      Map<String, dynamic>? profRow;
      if (profResp.isOk && profResp.body.trim().startsWith('[')) {
        final rows = jsonDecode(profResp.body) as List<dynamic>;
        if (rows.isNotEmpty && rows.first is Map<String, dynamic>) {
          profRow = rows.first as Map<String, dynamic>;
          resolvedUsername =
              profRow['username']?.toString() ?? resolvedUsername;
        }
      }

      await _persistSession(
        accessToken: token,
        refreshToken: tokenData['refresh_token']?.toString(),
        expiresAt: _asIntOrNull(tokenData['expires_at']),
        user: _buildUserFromProfile(
          id: uid,
          email: userEmail,
          username: resolvedUsername,
          profile: profRow,
        ),
      );
      await _notifyCloudSaveIfPresent(profRow);
      _authNotice = 'Sesión activa como @$resolvedUsername.';
      return true;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  /// Signs out the current cowboy, syncs outgoing cloud state if possible,
  /// clears saved tokens, and resets local progression so another account never
  /// inherits this user's data.
  Future<void> logout() async {
    _isAuthBusy = true;
    _authError = null;
    _authNotice = null;
    notifyListeners();

    try {
      if (isAuthenticated && onBeforeLogout != null) {
        try {
          await onBeforeLogout!();
        } catch (_) {}
      }
      final token = _accessToken;
      if (hasServerApi) {
        await _transport.send(
          method: 'POST',
          url: _resolveApiUrl('/api/auth/logout'),
          headers: token != null
              ? <String, String>{'Authorization': 'Bearer $token'}
              : const <String, String>{},
        );
      } else if (hasDirectSupabaseConfig && token != null) {
        await _transport.send(
          method: 'POST',
          url: '$_supabaseUrl/auth/v1/logout',
          headers: _supabasePublicHeaders(bearerToken: token),
        );
      }
    } finally {
      await _clearSession();
      if (onLoggedOut != null) {
        try {
          await onLoggedOut!();
        } catch (_) {}
      }
      _runSyncStatus = RunSyncStatus.idle;
      _runSyncMessage = null;
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  /// Saves cross-platform progression (`cloudSaveData`) to `/api/progress/sync`.
  Future<bool> saveCloudProgress(Map<String, dynamic> cloudSaveData) async {
    if (!isAuthenticated) {
      _authError = formatErrorCode('HNC-SAVE-001');
      _authNotice = null;
      notifyListeners();
      return false;
    }

    _isCloudSaving = true;
    _authError = null;
    _authNotice = null;
    notifyListeners();

    try {
      await _ensureFreshTokenIfNeeded();
      final token = _accessToken;
      if (token == null || token.isEmpty) {
        _authError = formatErrorCode('HNC-AUTH-007');
        return false;
      }

      final resp = await _transport.send(
        method: 'POST',
        url: _resolveApiUrl('/api/progress/sync'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(<String, Object>{'cloudSaveData': cloudSaveData}),
      );
      final data = _tryDecodeMap(resp.body);
      if (resp.isOk && data != null && data['ok'] == true) {
        final prof = data['profile'] as Map<String, dynamic>?;
        if (_currentUser != null && prof != null) {
          _currentUser = _buildUserFromProfile(
            id: _currentUser!.id,
            email: _currentUser!.email,
            username: prof['username']?.toString() ?? _currentUser!.username,
            profile: prof,
            globalRank: _currentUser!.globalRank,
          );
        }
        _authNotice = 'Progreso guardado correctamente.';
        return true;
      }

      _authError = formatErrorCode(
        _extractErrorCode(
          data,
          fallbackCode: resp.statusCode == 503
              ? 'HNC-NET-001'
              : 'HNC-SAVE-500',
        ),
      );
      return false;
    } finally {
      _isCloudSaving = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfileSilently() async {
    if (!isAuthenticated) return;
    await _ensureFreshTokenIfNeeded();
    final token = _accessToken;
    if (token == null || token.isEmpty) return;

    if (hasServerApi) {
      final resp = await _transport.send(
        method: 'GET',
        url: _resolveApiUrl('/api/auth/me'),
        headers: <String, String>{'Authorization': 'Bearer $token'},
      );
      if (resp.statusCode == 401) {
        await _clearSession();
        notifyListeners();
        return;
      }
      final data = _tryDecodeMap(resp.body);
      if (resp.isOk && data != null && data['user'] is Map<String, dynamic>) {
        final u = data['user'] as Map<String, dynamic>;
        final prof = data['profile'] as Map<String, dynamic>?;
        _currentUser = _buildUserFromProfile(
          id: u['id']?.toString() ?? _currentUser!.id,
          email: u['email']?.toString() ?? _currentUser!.email,
          username: u['username']?.toString() ?? _currentUser!.username,
          profile: prof,
          globalRank: _asIntOrNull(data['globalRank']),
        );
        await _notifyCloudSaveIfPresent(prof);
        notifyListeners();
        return;
      }
    }

    if (hasDirectSupabaseConfig && _currentUser != null) {
      final uid = _currentUser!.id;
      final profResp = await _transport.send(
        method: 'GET',
        url: '$_supabaseUrl/rest/v1/profiles?select=*&id=eq.$uid&limit=1',
        headers: _supabasePublicHeaders(bearerToken: token),
      );
      if (profResp.statusCode == 401) {
        await _clearSession();
        notifyListeners();
        return;
      }
      if (profResp.isOk && profResp.body.trim().startsWith('[')) {
        final rows = jsonDecode(profResp.body) as List<dynamic>;
        if (rows.isNotEmpty && rows.first is Map<String, dynamic>) {
          final prof = rows.first as Map<String, dynamic>;
          _currentUser = _buildUserFromProfile(
            id: uid,
            email: _currentUser!.email,
            username: prof['username']?.toString() ?? _currentUser!.username,
            profile: prof,
            globalRank: _currentUser!.globalRank,
          );
          await _notifyCloudSaveIfPresent(prof);
          notifyListeners();
        }
      }
    }
  }

  /// Submits completed match statistics + cloud save snapshot to `/api/runs/submit`.
  Future<bool> submitFinishedRun({
    required String characterId,
    required String characterName,
    required double survivalSeconds,
    required int kills,
    required int playerLevel,
    required int goldEarned,
    required int tokensEarned,
    required int bossesDefeated,
    required int weaponsEvolved,
    required bool victory,
    required bool voluntaryRetreat,
    required int unlockedCharactersCount,
    required int achievementsUnlockedCount,
    int totalWalletCoins = 0,
    Map<String, dynamic>? cloudSaveData,
  }) async {
    if (!isAuthenticated) {
      _runSyncStatus = RunSyncStatus.notLoggedIn;
      _runSyncMessage =
          'Inicia sesión para guardar tu progreso automáticamente';
      notifyListeners();
      return false;
    }

    _runSyncStatus = RunSyncStatus.submitting;
    _runSyncMessage = 'Guardando progreso y récord...';
    notifyListeners();

    await _ensureFreshTokenIfNeeded();
    final token = _accessToken;
    if (token == null || token.isEmpty) {
      _runSyncStatus = RunSyncStatus.notLoggedIn;
      _runSyncMessage = formatErrorCode('HNC-AUTH-007');
      notifyListeners();
      return false;
    }

    final resp = await _transport.send(
      method: 'POST',
      url: _resolveApiUrl('/api/runs/submit'),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(<String, Object?>{
        'characterId': characterId,
        'characterName': characterName,
        'survivalSeconds': survivalSeconds,
        'kills': kills,
        'playerLevel': playerLevel,
        'goldEarned': goldEarned,
        'tokensEarned': tokensEarned,
        'bossesDefeated': bossesDefeated,
        'weaponsEvolved': weaponsEvolved,
        'victory': victory,
        'voluntaryRetreat': voluntaryRetreat,
        'unlockedCharactersCount': unlockedCharactersCount,
        'achievementsUnlockedCount': achievementsUnlockedCount,
        'totalWalletCoins': totalWalletCoins,
        'cloudSaveData': cloudSaveData,
      }),
    );

    final data = _tryDecodeMap(resp.body);
    if (resp.isOk && data != null && data['ok'] == true) {
      _lastGlobalRank = _asIntOrNull(data['globalRank']);
      final prof = data['profile'] as Map<String, dynamic>?;
      if (_currentUser != null && prof != null) {
        _currentUser = _buildUserFromProfile(
          id: _currentUser!.id,
          email: _currentUser!.email,
          username: prof['username']?.toString() ?? _currentUser!.username,
          profile: prof,
          globalRank: _lastGlobalRank,
        );
      }
      _runSyncStatus = RunSyncStatus.saved;
      final rankLabel = _lastGlobalRank != null ? ' • Top #$_lastGlobalRank' : '';
      _runSyncMessage = 'Partida guardada en el Ranking$rankLabel';
      notifyListeners();
      return true;
    }

    _runSyncStatus = RunSyncStatus.error;
    _runSyncMessage = formatErrorCode(
      _extractErrorCode(
        data,
        fallbackCode: resp.statusCode == 503 ? 'HNC-NET-001' : 'HNC-RUN-500',
      ),
    );
    notifyListeners();
    return false;
  }

  /// Fetches the Top 50 Global Leaderboard (`survival`, `kills`, or `coins`).
  Future<void> fetchTop50({LeaderboardSortBy? sortBy}) async {
    if (sortBy != null) {
      _sortBy = sortBy;
    }
    _isLoadingLeaderboard = true;
    _leaderboardError = null;
    notifyListeners();

    try {
      await _ensurePublicConfigProbed();

      if (hasServerApi) {
        final resp = await _transport.send(
          method: 'GET',
          url: _resolveApiUrl(
            '/api/leaderboard?sort=${_sortBy.queryValue}&limit=50',
          ),
        );
        final data = _tryDecodeMap(resp.body);
        if (resp.isOk && data != null && data['entries'] is List) {
          final rawList = data['entries'] as List<dynamic>;
          _top50 = <LeaderboardEntry>[
            for (var i = 0; i < rawList.length; i++)
              if (rawList[i] is Map<String, dynamic>)
                LeaderboardEntry.fromJson(
                  rawList[i] as Map<String, dynamic>,
                  rank: i + 1,
                ),
          ];
          return;
        } else if (resp.statusCode != 404 &&
            resp.statusCode != 502 &&
            resp.statusCode != 503) {
          _leaderboardError = formatErrorCode(
            _extractErrorCode(data, fallbackCode: 'HNC-RANK-500'),
          );
          return;
        }
      }

      if (!hasDirectSupabaseConfig) {
        _leaderboardError = formatErrorCode('HNC-CFG-001');
        return;
      }

      final orderClause = switch (_sortBy) {
        LeaderboardSortBy.kills => 'total_kills.desc,best_survival_seconds.desc',
        LeaderboardSortBy.coins => 'total_coins.desc,total_gold_earned.desc',
        LeaderboardSortBy.survival =>
          'best_survival_seconds.desc,survival_run_max_level.desc,total_kills.desc',
      };

      final directResp = await _transport.send(
        method: 'GET',
        url:
            '$_supabaseUrl/rest/v1/profiles?select=id,username,favorite_character_id,favorite_character_name,survival_character_id,survival_character_name,survival_run_max_level,best_survival_seconds,best_run_kills,best_player_level,total_kills,total_coins,total_gold_earned,total_runs,total_victories,unlocked_characters_count,achievements_unlocked_count&order=$orderClause&limit=50',
        headers: _supabasePublicHeaders(bearerToken: _accessToken),
      );
      if (directResp.isOk && directResp.body.trim().startsWith('[')) {
        final rows = jsonDecode(directResp.body) as List<dynamic>;
        _top50 = <LeaderboardEntry>[
          for (var i = 0; i < rows.length; i++)
            if (rows[i] is Map<String, dynamic>)
              LeaderboardEntry.fromJson(
                rows[i] as Map<String, dynamic>,
                rank: i + 1,
              ),
        ];
        return;
      }

      final errMap = _tryDecodeMap(directResp.body);
      _leaderboardError = formatErrorCode(
        _extractErrorCode(
          errMap,
          fallbackCode: directResp.statusCode == 503
              ? 'HNC-NET-001'
              : 'HNC-RANK-500',
        ),
      );
    } finally {
      _isLoadingLeaderboard = false;
      notifyListeners();
    }
  }

  Future<void> _ensureFreshTokenIfNeeded() async {
    final exp = _expiresAtEpochSec;
    final refresh = _refreshToken;
    if (exp == null || refresh == null || refresh.isEmpty) return;

    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (exp - nowSec > 60 || !hasDirectSupabaseConfig) return;

    final resp = await _transport.send(
      method: 'POST',
      url: '$_supabaseUrl/auth/v1/token?grant_type=refresh_token',
      headers: _supabasePublicHeaders(),
      body: jsonEncode(<String, String>{'refresh_token': refresh}),
    );
    final data = _tryDecodeMap(resp.body);
    if (resp.isOk &&
        data != null &&
        data['access_token'] != null &&
        _currentUser != null) {
      await _persistSession(
        accessToken: data['access_token'].toString(),
        refreshToken: data['refresh_token']?.toString() ?? refresh,
        expiresAt: _asIntOrNull(data['expires_at']),
        user: _currentUser!,
      );
    }
  }

  Map<String, String> _supabasePublicHeaders({String? bearerToken}) {
    return <String, String>{
      'Content-Type': 'application/json',
      'apikey': _supabaseAnonKey,
      'Authorization':
          'Bearer ${(bearerToken != null && bearerToken.isNotEmpty) ? bearerToken : _supabaseAnonKey}',
    };
  }

  Future<void> _applyAuthPayload(
    Map<String, dynamic> data, {
    required String fallbackUsername,
  }) async {
    final token = data['accessToken']?.toString() ?? '';
    final refresh = data['refreshToken']?.toString();
    final expiresAt = _asIntOrNull(data['expiresAt']);
    final userMap = data['user'] as Map<String, dynamic>? ?? const {};
    final prof = data['profile'] as Map<String, dynamic>?;

    final user = _buildUserFromProfile(
      id: userMap['id']?.toString() ?? '',
      email: userMap['email']?.toString() ?? '',
      username: userMap['username']?.toString() ?? fallbackUsername,
      profile: prof,
    );

    await _persistSession(
      accessToken: token,
      refreshToken: refresh,
      expiresAt: expiresAt,
      user: user,
    );
    await _notifyCloudSaveIfPresent(prof);
  }

  Future<void> _notifyCloudSaveIfPresent(Map<String, dynamic>? profile) async {
    if (profile == null || onCloudSnapshotReceived == null) return;
    final raw = profile['cloud_save_data'];
    final merged = <String, dynamic>{
      if (raw is Map<String, dynamic>) ...raw,
    };

    double maxDouble(Object? a, Object? b) {
      final da = double.tryParse('${a ?? 0}') ?? 0.0;
      final db = double.tryParse('${b ?? 0}') ?? 0.0;
      return da >= db ? da : db;
    }

    int maxInt(Object? a, Object? b) {
      final ia = _asIntOrNull(a) ?? 0;
      final ib = _asIntOrNull(b) ?? 0;
      return ia >= ib ? ia : ib;
    }

    final bestSurv = maxDouble(
      merged['bestSurvivalSeconds'],
      profile['best_survival_seconds'],
    );
    final totKills = maxInt(merged['totalKills'], profile['total_kills']);
    final totRuns = maxInt(merged['totalRuns'], profile['total_runs']);
    final totBosses = maxInt(
      merged['totalBossesDefeated'],
      profile['total_bosses_defeated'],
    );
    final totEvolved = maxInt(
      merged['totalWeaponsEvolved'],
      profile['total_weapons_evolved'],
    );

    if (bestSurv > 0) {
      merged['bestSurvivalSeconds'] = bestSurv;
    }
    if (totKills > 0) {
      merged['totalKills'] = totKills;
    }
    if (totRuns > 0) {
      merged['totalRuns'] = totRuns;
    }
    if (totBosses > 0) {
      merged['totalBossesDefeated'] = totBosses;
    }
    if (totEvolved > 0) {
      merged['totalWeaponsEvolved'] = totEvolved;
    }
    final favChar = profile['favorite_character_id']?.toString();
    if (merged['selectedCharacter'] == null &&
        favChar != null &&
        favChar.isNotEmpty) {
      merged['selectedCharacter'] = favChar;
    }

    if (merged.isNotEmpty) {
      await onCloudSnapshotReceived!(merged);
    }
  }

  CowboyAccountUser _buildUserFromProfile({
    required String id,
    required String email,
    required String username,
    Map<String, dynamic>? profile,
    int? globalRank,
  }) {
    final coinsVal =
        _asIntOrNull(profile?['total_coins']) ??
        _asIntOrNull(profile?['total_gold_earned']) ??
        0;
    return CowboyAccountUser(
      id: id,
      email: email,
      username: profile?['username']?.toString() ?? username,
      bestSurvivalSeconds:
          double.tryParse('${profile?['best_survival_seconds'] ?? 0}') ?? 0.0,
      totalKills: _asIntOrNull(profile?['total_kills']) ?? 0,
      totalCoins: coinsVal,
      totalRuns: _asIntOrNull(profile?['total_runs']) ?? 0,
      globalRank: globalRank,
    );
  }

  Future<void> _persistSession({
    required String accessToken,
    required String? refreshToken,
    required int? expiresAt,
    required CowboyAccountUser user,
  }) async {
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _expiresAtEpochSec = expiresAt;
    _currentUser = user;

    await prefs.setString(_keyAccessToken, accessToken);
    if (refreshToken != null) {
      await prefs.setString(_keyRefreshToken, refreshToken);
    }
    if (expiresAt != null) {
      await prefs.setInt(_keyExpiresAt, expiresAt);
    }
    await prefs.setString(_keyUserId, user.id);
    await prefs.setString(_keyUserEmail, user.email);
    await prefs.setString(_keyUsername, user.username);
    if (user.id.isNotEmpty) {
      await onAuthenticatedUserActive?.call(user.id);
    }
  }

  Future<void> _clearSession() async {
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;
    _accessToken = null;
    _refreshToken = null;
    _expiresAtEpochSec = null;
    _currentUser = null;
    await prefs.remove(_keyAccessToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.remove(_keyExpiresAt);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUsername);
  }

  static Map<String, dynamic>? _tryDecodeMap(String raw) {
    if (raw.trim().isEmpty) return null;
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map<String, dynamic>) {
        return parsed;
      }
    } catch (_) {}
    return null;
  }

  static int? _asIntOrNull(Object? v) {
    if (v is int) return v;
    if (v is num) return v.round();
    if (v is String) return int.tryParse(v);
    return null;
  }
}
