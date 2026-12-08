import 'dart:io';
import 'package:conquest/core/services/reward_applier.dart';
import 'package:conquest/core/utils/connectivity_utils.dart';
import 'package:conquest/data/models/user_model.dart';
import 'package:conquest/data/models/user_progress_model.dart';
import 'package:conquest/data/sources/local/user_local_source.dart';
import 'package:conquest/data/sources/remote/user_remote_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProfileError {
  final String message;
  final bool isFieldError;
  const ProfileError(this.message, {this.isFieldError = false});
}

enum ProgressEventType { levelUp, leagueUp }

class ProgressEvent {
  final ProgressEventType type;
  final int level;
  final String league;
  const ProgressEvent(this.type, this.level, this.league);
}

class UserViewModel extends AsyncNotifier<UserModel> {
  final _source = UserRemoteSource();
  final _local = UserLocalSource();
  bool isSaving = false;

  @override
  Future<UserModel> build() async {
    RewardApplier.onProgress = applyProgress;
    ref.onDispose(() => RewardApplier.onProgress = null);

    final cached = await _local.getUser();

    if (cached != null) {
      _refreshFromServer();
      return cached;
    }

    final fresh = await _source.getMe();
    await _local.saveUser(fresh);
    return fresh;
  }

  Future<void> _refreshFromServer() async {
    try {
      final fresh = await _source.getMe();
      await _local.saveUser(fresh);
      state = AsyncData(fresh);
    } catch (_) {}
  }

  Future<bool> _isOffline(Object e) async {
    if (e is DioException && e.type == DioExceptionType.connectionError) {
      return true;
    }
    return !await ConnectivityUtils.isOnline();
  }

  Future<ProfileError?> setTimezone(String name) async {
    try {
      final result = await _source.setTimezone(name);
      if (!result.changed && result.timezone != name) {
        final hours = (result.retryAfterSeconds / 3600).ceil();
        return ProfileError('You can change this again in ${hours}h');
      }
      return null;
    } catch (e) {
      if (await _isOffline(e)) {
        return const ProfileError('No internet connection');
      }
      return const ProfileError('Something went wrong');
    }
  }

  Future<ProfileError?> updateProfile({
    String? username,
    String? fullName,
    String? profilePhoto,
  }) async {
    isSaving = true;
    ref.notifyListeners();

    try {
      final updated = await _source.updateProfile(
        username: username,
        fullName: fullName,
        profilePhoto: profilePhoto,
      );

      await _local.saveUser(updated);
      state = AsyncData(updated);
      return null;
    } catch (e) {
      if (await _isOffline(e)) {
        return const ProfileError('No internet connection');
      }

      final msg = e.toString().toLowerCase();

      if (msg.contains('spaces')) {
        return const ProfileError(
          'Username cannot contain spaces',
          isFieldError: true,
        );
      }
      if (msg.contains('3 characters')) {
        return const ProfileError(
          'Username must be at least 3 characters',
          isFieldError: true,
        );
      }
      if (msg.contains('already taken')) {
        return const ProfileError('Username already taken', isFieldError: true);
      }

      return const ProfileError('Something went wrong');
    } finally {
      isSaving = false;
      ref.notifyListeners();
    }
  }

  Future<ProfileError?> changePassword({
    required String current,
    required String next,
  }) async {
    try {
      await _source.changePassword(current: current, next: next);
      return null;
    } catch (e) {
      if (await _isOffline(e)) {
        return const ProfileError('No internet connection');
      }

      if (e is DioException && e.response?.statusCode == 429) {
        return const ProfileError('Too many attempts. Try again later');
      }

      final msg = e.toString().toLowerCase();

      if (msg.contains('current password')) {
        return const ProfileError(
          'Current password is incorrect',
          isFieldError: true,
        );
      }
      if (msg.contains('different')) {
        return const ProfileError(
          'New password must be different',
          isFieldError: true,
        );
      }
      if (msg.contains('spaces')) {
        return const ProfileError(
          'Password cannot contain spaces',
          isFieldError: true,
        );
      }
      if (msg.contains('characters')) {
        return const ProfileError(
          'Password must be 8 to 16 characters',
          isFieldError: true,
        );
      }

      return const ProfileError('Something went wrong');
    }
  }

  Future<String?> updateAvatar(File imageFile) async {
    ref.notifyListeners();
    try {
      final updated = await _source.updateAvatar(imageFile);
      await _local.saveUser(updated);
      state = AsyncData(updated);
      ref.notifyListeners();
      return null;
    } catch (e) {
      ref.notifyListeners();
      if (await _isOffline(e)) return 'No internet connection';

      final msg = e.toString().toLowerCase();
      if (msg.contains('large')) return 'Image too large, max 5MB';
      if (msg.contains('valid image')) return 'File is not a valid image';
      return 'Failed to upload image';
    }
  }

  Future<void> applyProgress(UserProgress p) async {
    final current = state.value;
    if (current == null) return;

    final updated = current.applyProgress(p);
    await _local.saveUser(updated);
    state = AsyncData(updated);

    if (p.league != current.league) {
      ref
          .read(progressEventProvider.notifier)
          .fire(ProgressEvent(ProgressEventType.leagueUp, p.level, p.league));
    } else if (p.level > current.level) {
      ref
          .read(progressEventProvider.notifier)
          .fire(ProgressEvent(ProgressEventType.levelUp, p.level, p.league));
    }
  }

  Future<ProfileError?> reportUser(
    int id,
    String reason,
    String? details,
  ) async {
    try {
      await _source.reportUser(id, reason, details);
      return null;
    } catch (e) {
      if (await _isOffline(e)) {
        return const ProfileError('No internet connection');
      }
      if (e is DioException && e.response?.statusCode == 429) {
        return const ProfileError('Too many reports. Try again later');
      }
      if (e.toString().toLowerCase().contains('already')) {
        return const ProfileError('You already reported this user');
      }
      return const ProfileError('Something went wrong');
    }
  }

  Future<ProfileError?> deleteAccount(String password) async {
    try {
      await _source.deleteAccount(password);
      return null;
    } catch (e) {
      if (await _isOffline(e)) {
        return const ProfileError('No internet connection');
      }
      if (e is DioException && e.response?.statusCode == 429) {
        return const ProfileError('Too many attempts. Try again later');
      }
      if (e.toString().toLowerCase().contains('password')) {
        return const ProfileError('Incorrect password', isFieldError: true);
      }
      return const ProfileError('Something went wrong');
    }
  }

  Future<void> reload() async {
    final fresh = await _source.getMe();
    await _local.saveUser(fresh);
    state = AsyncData(fresh);
  }

  void refresh() => ref.invalidateSelf();
}

final userProvider = AsyncNotifierProvider<UserViewModel, UserModel>(
  UserViewModel.new,
);

final otherUserProvider = FutureProvider.autoDispose.family<UserModel, int>((
  ref,
  userId,
) {
  return UserRemoteSource().getUserById(userId);
});

class ProgressEventNotifier extends Notifier<ProgressEvent?> {
  @override
  ProgressEvent? build() => null;

  void fire(ProgressEvent e) => state = e;
  void clear() => state = null;
}

final progressEventProvider =
    NotifierProvider<ProgressEventNotifier, ProgressEvent?>(
      ProgressEventNotifier.new,
    );

final serverTimezoneProvider = FutureProvider.autoDispose<TimezoneStatus>(
  (ref) => UserRemoteSource().getTimezone(),
);
