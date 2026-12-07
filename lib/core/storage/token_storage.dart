import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists auth tokens strictly in secure storage and non-sensitive UI state
/// in SharedPreferences.
class TokenStorage {
  TokenStorage({
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'accessToken';
  static const _refreshTokenKey = 'refreshToken';
  static const _rememberedLoginKey = 'rememberedLogin';
  static const _rememberMeKey = 'rememberMe';
  static const _biometricEnabledKey = 'biometricEnabled';
  static const _completedTasksPrefix = 'completed_study_tasks_';

  final FlutterSecureStorage _secureStorage;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _secureStorage.write(key: _accessTokenKey, value: accessToken),
      _secureStorage.write(key: _refreshTokenKey, value: refreshToken),
    ]);
  }

  Future<String?> getAccessToken() async {
    try {
      return await _secureStorage.read(key: _accessTokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<String?> getRefreshToken() async {
    try {
      return await _secureStorage.read(key: _refreshTokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearTokens() async {
    try {
      await Future.wait([
        _secureStorage.delete(key: _accessTokenKey),
        _secureStorage.delete(key: _refreshTokenKey),
      ]);
    } catch (_) {}
  }

  Future<void> saveRememberedLogin({
    required bool rememberMe,
    required String identifier,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, rememberMe);
    if (rememberMe && identifier.isNotEmpty) {
      await prefs.setString(_rememberedLoginKey, identifier);
    } else {
      await prefs.remove(_rememberedLoginKey);
    }
  }

  Future<(bool, String)> getRememberedLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final remember = prefs.getBool(_rememberMeKey) ?? true;
      final value = prefs.getString(_rememberedLoginKey) ?? '';
      return (remember, value);
    } catch (_) {
      return (true, '');
    }
  }

  Future<bool> isBiometricEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_biometricEnabledKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricEnabledKey, enabled);
  }

  Future<Set<String>> getCompletedStudyTasks(String dateKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList('$_completedTasksPrefix$dateKey') ?? const [])
          .toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> saveCompletedStudyTasks(
    String dateKey,
    Set<String> taskIds,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      '$_completedTasksPrefix$dateKey',
      taskIds.toList(),
    );
  }
}
