import 'dart:developer';
import 'dart:io';
import 'package:conquest/core/network/api_client.dart';
import 'package:conquest/data/models/user_model.dart';
import 'package:dio/dio.dart';

class TimezoneStatus {
  final String timezone;
  final int retryAfterSeconds;
  final bool changed;
  const TimezoneStatus(this.timezone, this.retryAfterSeconds, this.changed);
}

class UserRemoteSource {
  final _dio = ApiClient.instance;

  Future<UserModel> getMe() async {
    try {
      final response = await _dio.get('/users/me');
      return UserModel.fromJson(response.data);
    } catch (e) {
      log('Error fetching user: $e', name: 'UserRemoteSource');
      rethrow;
    }
  }

  Future<UserModel> getUserById(int id) async {
    try {
      final response = await _dio.get('/users/$id');
      return UserModel.fromJson(response.data);
    } catch (e) {
      log('Error fetching user: $e', name: 'UserRemoteSource');
      rethrow;
    }
  }

  Future<UserModel> updateProfile({
    String? username,
    String? fullName,
    String? profilePhoto,
  }) async {
    try {
      final response = await _dio.patch(
        '/users/me',
        data: {
          if (username != null) 'username': username,
          if (fullName != null) 'full_name': fullName,
          if (profilePhoto != null) 'profile_photo': profilePhoto,
        },
      );

      return UserModel.fromJson(response.data);
    } on DioException catch (e) {
      final detail = e.response?.data['detail'];

      if (detail is List && detail.isNotEmpty) {
        throw detail.first['msg'] as String;
      }

      if (detail is String) throw detail;

      log('Error updating profile: $e', name: 'UserRemoteSource');
      rethrow;
    }
  }

  Future<UserModel> updateAvatar(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final ext = imageFile.path.split('.').last.toLowerCase();
      final mimeType = ext == 'png'
          ? 'image/png'
          : ext == 'webp'
          ? 'image/webp'
          : 'image/jpeg';

      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'avatar.$ext',
          contentType: DioMediaType.parse(mimeType),
        ),
      });

      final sw = Stopwatch()..start();
      final response = await _dio.patch('/users/me/avatar', data: formData);
      log(
        'Client upload time: ${sw.elapsedMilliseconds}ms',
        name: 'UserRemoteSource',
      );
      return UserModel.fromJson(response.data);
    } on DioException catch (e) {
      final detail = e.response?.data['detail'];
      if (detail is String) throw detail;
      log('Error updating avatar: $e', name: 'UserRemoteSource');
      rethrow;
    }
  }

  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    try {
      await _dio.patch(
        '/users/me/password',
        data: {'current_password': current, 'new_password': next},
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      final detail = data is Map ? data['detail'] : null;

      if (detail is List && detail.isNotEmpty) {
        throw detail.first['msg'] as String;
      }

      if (detail is String) throw detail;

      log('Error changing password: ${e.type}', name: 'UserRemoteSource');
      rethrow;
    }
  }

  Future<TimezoneStatus> getTimezone() async {
    try {
      final response = await _dio.get('/users/me/timezone');
      final d = response.data as Map<String, dynamic>;
      return TimezoneStatus(
        d['timezone'] as String,
        d['retry_after_seconds'] as int? ?? 0,
        false,
      );
    } catch (e) {
      log('Error fetching timezone: $e', name: 'UserRemoteSource');
      rethrow;
    }
  }

  Future<TimezoneStatus> setTimezone(String name) async {
    try {
      final response = await _dio.put(
        '/users/me/timezone',
        data: {'timezone': name},
      );
      final d = response.data as Map<String, dynamic>;
      return TimezoneStatus(
        d['timezone'] as String,
        d['retry_after_seconds'] as int? ?? 0,
        d['changed'] as bool? ?? false,
      );
    } on DioException catch (e) {
      final detail = e.response?.data is Map
          ? e.response?.data['detail']
          : null;
      if (detail is String) throw detail;
      log('Error setting timezone: $e', name: 'UserRemoteSource');
      rethrow;
    }
  }

  Future<void> reportUser(int id, String reason, String? details) async {
    try {
      await _dio.post(
        '/users/$id/report',
        data: {'reason': reason, if (details != null) 'details': details},
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      final detail = data is Map ? data['detail'] : null;
      if (detail is List && detail.isNotEmpty) {
        throw detail.first['msg'] as String;
      }
      if (detail is String) throw detail;
      log('Error reporting user: ${e.type}', name: 'UserRemoteSource');
      rethrow;
    }
  }

  Future<void> deleteAccount(String password) async {
    try {
      await _dio.post('/users/me/delete', data: {'password': password});
    } on DioException catch (e) {
      final data = e.response?.data;
      final detail = data is Map ? data['detail'] : null;
      if (detail is String) throw detail;
      log('Error deleting account: ${e.type}', name: 'UserRemoteSource');
      rethrow;
    }
  }
}
