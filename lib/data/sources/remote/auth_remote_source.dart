import 'dart:developer';
import 'package:conquest/core/network/api_client.dart';
import 'package:conquest/core/services/timezone_service.dart';
import 'package:conquest/data/models/auth_model.dart';

class AuthRemoteSource {
  final _dio = ApiClient.instance;

  Future<AuthModel> login(String email, String password) async {
    try {
      final timezone = await TimezoneService.current();
      final response = await _dio.post(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
          if (timezone != null) 'timezone': timezone,
        },
      );
      log('Login success: ${response.statusCode}');
      return AuthModel.fromJson(response.data);
    } catch (e) {
      log('Login error: $e', name: 'AuthRemoteSource');
      rethrow;
    }
  }

  Future<void> register(String username, String email, String password) async {
    try {
      final timezone = await TimezoneService.current();
      await _dio.post(
        '/auth/register',
        data: {
          'full_name': username,
          'email': email,
          'password': password,
          if (timezone != null) 'timezone': timezone,
        },
      );
      log('Register code sent', name: 'AuthRemoteSource');
    } catch (e) {
      log('Register error: $e', name: 'AuthRemoteSource');
      rethrow;
    }
  }

  Future<void> verifyRegister(
    String username,
    String email,
    String password,
    String code,
  ) async {
    try {
      final timezone = await TimezoneService.current();
      await _dio.post(
        '/auth/register/verify',
        data: {
          'full_name': username,
          'email': email,
          'password': password,
          'code': code,
          if (timezone != null) 'timezone': timezone,
        },
      );
      log('Register success', name: 'AuthRemoteSource');
    } catch (e) {
      log('Verify error: $e', name: 'AuthRemoteSource');
      rethrow;
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _dio.post('/auth/forgot-password', data: {'email': email});
      log('Reset code requested', name: 'AuthRemoteSource');
    } catch (e) {
      log('Forgot password error: $e', name: 'AuthRemoteSource');
      rethrow;
    }
  }

  Future<void> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {
    try {
      await _dio.post(
        '/auth/reset-password',
        data: {'email': email, 'code': code, 'new_password': newPassword},
      );
      log('Password reset', name: 'AuthRemoteSource');
    } catch (e) {
      log('Reset password error: $e', name: 'AuthRemoteSource');
      rethrow;
    }
  }
}