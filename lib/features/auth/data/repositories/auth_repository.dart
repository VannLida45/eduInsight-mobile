import '../models/user_model.dart';

/// Handles authentication. Currently a mock; replace with real API calls
/// (see core/network/api_endpoints.dart) when the backend is ready.
class AuthRepository {
  Future<UserModel> login({required String email, required String password}) async {
    await Future.delayed(const Duration(seconds: 1));
    return UserModel(id: '1', name: 'Student', email: email);
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    return UserModel(id: '1', name: name, email: email);
  }
}
