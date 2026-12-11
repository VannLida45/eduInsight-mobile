import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/push/push_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../models/user_model.dart';

class AuthRepository {
  AuthRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient.instance;

  final ApiClient _api;

  TokenStorage get storage => _api.storage;

  Future<AuthTokens> signIn({
    required String email,
    required String password,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.signIn,
      data: {'email': email.trim(), 'password': password},
    );
    final tokens = AuthTokens.fromJson(data);
    await _api.storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    return tokens;
  }

  Future<void> signUp({
    required String studentCode,
    required String email,
    required String password,
  }) async {
    await _api.post<dynamic>(
      ApiEndpoints.signUp,
      data: {
        'studentCode': studentCode.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
  }

  Future<AuthTokens> verifyEmail({
    required String email,
    required String code,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.verifyEmail,
      data: {'email': email.trim(), 'code': code.trim()},
    );
    final tokens = AuthTokens.fromJson(data);
    await _api.storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    return tokens;
  }

  Future<void> resendVerificationEmail({required String email}) async {
    await _api.post<dynamic>(
      ApiEndpoints.resendVerifyEmail,
      data: {'email': email.trim()},
    );
  }

  Future<void> forgotPassword({required String email}) async {
    await _api.post<dynamic>(
      ApiEndpoints.forgotPassword,
      data: {'email': email.trim()},
    );
  }

  Future<void> verifyResetCode({
    required String email,
    required String code,
  }) async {
    await _api.post<dynamic>(
      ApiEndpoints.verifyResetCode,
      data: {'email': email.trim(), 'code': code.trim()},
    );
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _api.post<dynamic>(
      ApiEndpoints.resetPassword,
      data: {
        'email': email.trim(),
        'code': code.trim(),
        'newPassword': newPassword,
      },
    );
  }

  Future<AuthTokens> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final data = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.changePassword,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
    final tokens = AuthTokens.fromJson(data);
    await _api.storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    return tokens;
  }

  Future<UserModel> getCurrentUser() async {
    final data = await _api.get<Map<String, dynamic>>(ApiEndpoints.authMe);
    return UserModel.fromJson(data);
  }

  Future<void> signOut() async {
    // Stop this phone getting the user's push notifications (needs the token, so before sign-out).
    await PushService.instance.unregisterDevice();
    final refreshToken = await _api.storage.getRefreshToken();
    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _api.post<dynamic>(
          ApiEndpoints.signOut,
          data: {'refreshToken': refreshToken},
        );
      }
    } finally {
      await _api.storage.clearTokens();
    }
  }
}
