import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../services/sonara_vault.dart';
import '../theme/settings_provider.dart';
import 'role_guard.dart';

class AuthState {
  final bool isInitialized;
  final bool isAuthenticated;
  final bool isGuest;
  final bool isLoading;
  final String? error;
  final String token;
  final AuthSession session;

  const AuthState({
    this.isInitialized = false,
    this.isAuthenticated = false,
    this.isGuest = false,
    this.isLoading = false,
    this.error,
    this.token = '',
    this.session = const AuthSession(
      userId: 'guest_local',
      displayName: 'Tamu Sonara',
      handle: '@tamu',
      email: 'tamu@sonara.local',
      role: UserRole.user,
      isCloudConnected: false,
    ),
  });

  AuthState copyWith({
    bool? isInitialized,
    bool? isAuthenticated,
    bool? isGuest,
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? token,
    AuthSession? session,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isGuest: isGuest ?? this.isGuest,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      token: token ?? this.token,
      session: session ?? this.session,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;
  static const _accountsFile = 'accounts.json';
  static const _legacySessionKey = 'sonara_auth_session_v1';
  static const _legacyLocalUsersKey = 'sonara_local_users_v1';

  AuthNotifier(this._ref) : super(const AuthState()) {
    _restoreSession();
  }

  String _makeHandle(String name, String email) {
    final base = (name.isNotEmpty ? name : email.split('@').first)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '');
    return '@${base.isEmpty ? 'sonara' : base}';
  }

  Future<Map<String, dynamic>> _loadAccountsDoc() async {
    final existing = await SonaraVault.readJson(_accountsFile);
    if (existing is Map<String, dynamic>) {
      return Map<String, dynamic>.from(existing);
    }

    // One-time migration from legacy SharedPreferences keys if present
    final Map<String, dynamic> doc = {
      'users': <Map<String, dynamic>>[],
      'activeSession': null,
    };
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacyUsersRaw = prefs.getString(_legacyLocalUsersKey);
      if (legacyUsersRaw != null && legacyUsersRaw.isNotEmpty) {
        final list = jsonDecode(legacyUsersRaw) as List<dynamic>;
        final migrated = <Map<String, dynamic>>[];
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final salt = SonaraVault.generateSalt();
            final rawPass = item['password'] as String? ?? '';
            migrated.add({
              'id': item['id'] ?? 'local_${DateTime.now().millisecondsSinceEpoch}',
              'name': item['name'] ?? 'Pengguna Sonara',
              'email': (item['email'] as String? ?? '').toLowerCase(),
              'salt': item['salt'] ?? salt,
              'passwordHash': item['passwordHash'] ??
                  SonaraVault.hashPassword(rawPass, salt),
              'role': item['role'] ?? UserRole.user.name,
            });
          }
        }
        doc['users'] = migrated;
      }
      final legacySessionRaw = prefs.getString(_legacySessionKey);
      if (legacySessionRaw != null && legacySessionRaw.isNotEmpty) {
        doc['activeSession'] = jsonDecode(legacySessionRaw);
      }
      if ((doc['users'] as List).isNotEmpty || doc['activeSession'] != null) {
        await SonaraVault.writeJson(_accountsFile, doc);
      }
    } catch (_) {}
    return doc;
  }

  Future<void> _restoreSession() async {
    try {
      final doc = await _loadAccountsDoc();
      final active = doc['activeSession'];
      if (active is! Map<String, dynamic>) {
        if (mounted) state = state.copyWith(isInitialized: true, isAuthenticated: false);
        return;
      }
      final role = RoleGuard.parseRoleFromJwtClaim(active['role'] as String?);
      final session = AuthSession(
        userId: active['userId'] as String? ?? 'usr_local',
        displayName: active['displayName'] as String? ?? 'Pengguna Sonara',
        handle: active['handle'] as String? ?? '@sonara',
        email: active['email'] as String? ?? '',
        role: role,
        isCloudConnected: active['isCloudConnected'] as bool? ?? false,
      );
      if (mounted) {
        state = state.copyWith(
          isInitialized: true,
          isAuthenticated: true,
          isGuest: active['isGuest'] as bool? ?? false,
          token: active['token'] as String? ?? '',
          session: session,
        );
      }
    } catch (_) {
      if (mounted) state = state.copyWith(isInitialized: true, isAuthenticated: false);
    }
  }

  Future<void> _persistSession(AuthState next) async {
    try {
      final doc = await _loadAccountsDoc();
      doc['activeSession'] = {
        'userId': next.session.userId,
        'displayName': next.session.displayName,
        'handle': next.session.handle,
        'email': next.session.email,
        'role': next.session.role.name,
        'isCloudConnected': next.session.isCloudConnected,
        'isGuest': next.isGuest,
        'token': next.token,
      };
      await SonaraVault.writeJson(_accountsFile, doc);
    } catch (_) {}
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.length < 2) {
      state = state.copyWith(error: 'Nama minimal 2 karakter.');
      return false;
    }
    if (!cleanEmail.contains('@')) {
      state = state.copyWith(error: 'Masukkan alamat email yang valid.');
      return false;
    }
    if (password.length < 6) {
      state = state.copyWith(error: 'Kata sandi minimal 6 karakter.');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    final api = _ref.read(sonaraSettingsProvider).apiBaseUrl.trim();

    if (api.isNotEmpty) {
      try {
        final base = api.endsWith('/') ? api.substring(0, api.length - 1) : api;
        final res = await http
            .post(
              Uri.parse('$base/api/auth/register'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'name': cleanName,
                'email': cleanEmail,
                'password': password,
              }),
            )
            .timeout(const Duration(seconds: 10));
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final u = body['user'] as Map<String, dynamic>;
          final session = AuthSession(
            userId: u['id'] as String? ?? 'usr_cloud',
            displayName: u['name'] as String? ?? cleanName,
            handle: _makeHandle(cleanName, cleanEmail),
            email: u['email'] as String? ?? cleanEmail,
            role: RoleGuard.parseRoleFromJwtClaim(u['role'] as String?),
            isCloudConnected: true,
          );
          final next = state.copyWith(
            isInitialized: true,
            isAuthenticated: true,
            isGuest: false,
            isLoading: false,
            clearError: true,
            token: body['token'] as String? ?? '',
            session: session,
          );
          state = next;
          await _persistSession(next);
          return true;
        }
        state = state.copyWith(
          isLoading: false,
          error: body['error'] as String? ?? 'Pendaftaran gagal.',
        );
        return false;
      } catch (_) {
        state = state.copyWith(
          isLoading: false,
          error: 'Gagal terhubung ke server Sonara. Periksa koneksi atau URL API.',
        );
        return false;
      }
    }

    // Mode Lokal (SonaraVault accounts.json dengan SHA-256 + salt)
    try {
      final doc = await _loadAccountsDoc();
      final List<dynamic> list = List<dynamic>.from(
        (doc['users'] as List<dynamic>?) ?? const [],
      );
      final exists = list.any(
        (e) => (e as Map<String, dynamic>)['email'] == cleanEmail,
      );
      if (exists) {
        state = state.copyWith(
          isLoading: false,
          error: 'Email sudah terdaftar di perangkat ini. Silakan masuk.',
        );
        return false;
      }

      final isOwner = list.isEmpty || cleanEmail == 'owner@sonara.app';
      final role = isOwner ? UserRole.owner : UserRole.user;
      final userId = 'local_${DateTime.now().millisecondsSinceEpoch}';
      final salt = SonaraVault.generateSalt();
      final hash = SonaraVault.hashPassword(password, salt);

      list.add({
        'id': userId,
        'name': cleanName,
        'email': cleanEmail,
        'salt': salt,
        'passwordHash': hash,
        'role': role.name,
        'createdAt': DateTime.now().toIso8601String(),
      });
      doc['users'] = list;

      final session = AuthSession(
        userId: userId,
        displayName: cleanName,
        handle: _makeHandle(cleanName, cleanEmail),
        email: cleanEmail,
        role: role,
        isCloudConnected: false,
      );
      final next = state.copyWith(
        isInitialized: true,
        isAuthenticated: true,
        isGuest: false,
        isLoading: false,
        clearError: true,
        token: '',
        session: session,
      );
      doc['activeSession'] = {
        'userId': session.userId,
        'displayName': session.displayName,
        'handle': session.handle,
        'email': session.email,
        'role': session.role.name,
        'isCloudConnected': false,
        'isGuest': false,
        'token': '',
      };
      await SonaraVault.writeJson(_accountsFile, doc);
      state = next;
      return true;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Gagal menyimpan akun lokal.',
      );
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@') || password.isEmpty) {
      state = state.copyWith(error: 'Email dan kata sandi wajib diisi.');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    final api = _ref.read(sonaraSettingsProvider).apiBaseUrl.trim();

    if (api.isNotEmpty) {
      try {
        final base = api.endsWith('/') ? api.substring(0, api.length - 1) : api;
        final res = await http
            .post(
              Uri.parse('$base/api/auth/login'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'email': cleanEmail, 'password': password}),
            )
            .timeout(const Duration(seconds: 10));
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final u = body['user'] as Map<String, dynamic>;
          final name = u['name'] as String? ?? 'Pengguna Sonara';
          final session = AuthSession(
            userId: u['id'] as String? ?? 'usr_cloud',
            displayName: name,
            handle: _makeHandle(name, cleanEmail),
            email: u['email'] as String? ?? cleanEmail,
            role: RoleGuard.parseRoleFromJwtClaim(u['role'] as String?),
            isCloudConnected: true,
          );
          final next = state.copyWith(
            isInitialized: true,
            isAuthenticated: true,
            isGuest: false,
            isLoading: false,
            clearError: true,
            token: body['token'] as String? ?? '',
            session: session,
          );
          state = next;
          await _persistSession(next);
          return true;
        }
        state = state.copyWith(
          isLoading: false,
          error: body['error'] as String? ?? 'Email atau kata sandi salah.',
        );
        return false;
      } catch (_) {
        state = state.copyWith(
          isLoading: false,
          error: 'Gagal terhubung ke server Sonara.',
        );
        return false;
      }
    }

    // Mode Lokal (verifikasi SHA-256 + salt)
    try {
      final doc = await _loadAccountsDoc();
      final List<dynamic> list = List<dynamic>.from(
        (doc['users'] as List<dynamic>?) ?? const [],
      );
      Map<String, dynamic>? found;
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        if (m['email'] != cleanEmail) continue;
        final salt = m['salt'] as String?;
        final savedHash = m['passwordHash'] as String?;
        if (salt != null && savedHash != null) {
          if (SonaraVault.hashPassword(password, salt) == savedHash) {
            found = m;
            break;
          }
        } else if (m['password'] == password) {
          found = m;
          break;
        }
      }
      if (found == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Akun tidak ditemukan atau kata sandi salah. Silakan daftar dulu.',
        );
        return false;
      }
      final name = found['name'] as String? ?? 'Pengguna Sonara';
      final session = AuthSession(
        userId: found['id'] as String? ?? 'usr_local',
        displayName: name,
        handle: _makeHandle(name, cleanEmail),
        email: cleanEmail,
        role: RoleGuard.parseRoleFromJwtClaim(found['role'] as String?),
        isCloudConnected: false,
      );
      final next = state.copyWith(
        isInitialized: true,
        isAuthenticated: true,
        isGuest: false,
        isLoading: false,
        clearError: true,
        token: '',
        session: session,
      );
      state = next;
      await _persistSession(next);
      return true;
    } catch (_) {
      state = state.copyWith(isLoading: false, error: 'Gagal masuk di mode lokal.');
      return false;
    }
  }

  Future<void> continueAsGuest() async {
    const guestSession = AuthSession(
      userId: 'guest_local',
      displayName: 'Tamu Sonara',
      handle: '@tamu',
      email: 'tamu@sonara.local',
      role: UserRole.user,
      isCloudConnected: false,
    );
    final next = state.copyWith(
      isInitialized: true,
      isAuthenticated: true,
      isGuest: true,
      isLoading: false,
      clearError: true,
      token: '',
      session: guestSession,
    );
    state = next;
    await _persistSession(next);
  }

  Future<void> logout() async {
    try {
      final doc = await _loadAccountsDoc();
      doc['activeSession'] = null;
      await SonaraVault.writeJson(_accountsFile, doc);
    } catch (_) {}
    state = const AuthState(isInitialized: true, isAuthenticated: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
