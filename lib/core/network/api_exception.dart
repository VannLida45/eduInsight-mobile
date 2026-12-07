import 'package:dio/dio.dart';

/// Structured API exception matching EduInsight backend error payloads:
/// `{ status, code, message, fields }`.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.fields = const {},
  });

  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, String> fields;

  factory ApiException.fromDioException(DioException error) {
    final response = error.response;
    if (response == null) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return const ApiException(
          message: 'Connection timed out. Please check your internet.',
          code: 'TIMEOUT',
        );
      }
      return const ApiException(
        message: 'Unable to reach EduInsight server. Please try again.',
        code: 'NETWORK_ERROR',
      );
    }

    final data = response.data;
    if (data is Map<String, dynamic>) {
      final rawFields = data['fields'];
      final parsedFields = <String, String>{};
      if (rawFields is Map) {
        for (final entry in rawFields.entries) {
          parsedFields[entry.key.toString()] = entry.value.toString();
        }
      }
      final code = data['code']?.toString();
      final serverMessage = data['message']?.toString();
      return ApiException(
        statusCode: (data['status'] as num?)?.toInt() ?? response.statusCode,
        code: code,
        message: _friendlyMessage(code, serverMessage, response.statusCode),
        fields: parsedFields,
      );
    }

    return ApiException(
      statusCode: response.statusCode,
      message: _friendlyMessage(null, response.statusMessage, response.statusCode),
    );
  }

  static String _friendlyMessage(
    String? code,
    String? serverMessage,
    int? statusCode,
  ) {
    switch (code) {
      case 'INVALID_CREDENTIALS':
        return 'Incorrect email or password. Please try again.';
      case 'EMAIL_NOT_VERIFIED':
        return 'Please verify your email with the 6-digit code first.';
      case 'ACCOUNT_DEACTIVATED':
        return 'Your account is deactivated. Please contact the Registrar.';
      case 'ACCOUNT_NOT_REGISTERED':
        return 'This account is not registered in EduInsight.';
      case 'STUDENT_NOT_FOUND':
        return 'No student record matched that ID and email.';
      case 'OTP_INCORRECT':
        return 'The 6-digit verification code is incorrect.';
      case 'OTP_EXPIRED':
        return 'This code has expired. Tap Resend to get a new one.';
      case 'PASSWORD_TOO_WEAK':
        return 'Password must be 8+ chars with upper, lower, number, and symbol.';
      case 'PASSWORD_CONTAINS_IDENTITY':
        return 'Password cannot contain your name or email.';
      case 'SESSION_EXPIRED':
      case 'SESSION_REVOKED':
        return 'Your session expired. Please sign in again.';
      case 'RATE_LIMIT_EXCEEDED':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'FORBIDDEN':
        return 'You do not have permission to perform this action.';
    }
    if (serverMessage != null && serverMessage.trim().isNotEmpty) {
      return serverMessage;
    }
    if (statusCode == 401) return 'Your session expired. Please sign in again.';
    if (statusCode == 404) return 'Requested data was not found.';
    return 'Something went wrong. Please try again.';
  }

  @override
  String toString() => message;
}
