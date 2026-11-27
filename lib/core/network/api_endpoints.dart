/// Backend API configuration. Fill in once the backend is available.
class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://api.example.com';

  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String profile = '/users/me';
}
