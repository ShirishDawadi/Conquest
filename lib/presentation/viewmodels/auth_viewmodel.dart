import 'package:conquest/core/database/app_database.dart';
import 'package:conquest/core/services/activity_sync_service.dart';
import 'package:conquest/data/sources/remote/auth_remote_source.dart';
import 'package:conquest/presentation/viewmodels/leaderboard_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/map_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/pending_rewards_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/quest_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/reward_fly_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/step_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/steps_stats_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/summary_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/user_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthViewModel extends AsyncNotifier<bool> {
  final _storage = const FlutterSecureStorage();

  @override
  Future<bool> build() async => false;

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final auth = await AuthRemoteSource().login(email, password);
      await _storage.write(key: 'access_token', value: auth.accessToken);
      await _storage.write(key: 'refresh_token', value: auth.refreshToken);
      return true;
    });
  }

  /// Emails the verification code. Returns true if it was sent.
  Future<bool> sendRegisterCode(
    String username,
    String email,
    String password,
  ) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await AuthRemoteSource().register(username, email, password);
      return false;
    });
    state = result;
    return !result.hasError;
  }

  Future<void> verifyRegister(
    String username,
    String email,
    String password,
    String code,
  ) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await AuthRemoteSource().verifyRegister(username, email, password, code);
      final auth = await AuthRemoteSource().login(email, password);
      await _storage.write(key: 'access_token', value: auth.accessToken);
      await _storage.write(key: 'refresh_token', value: auth.refreshToken);
      return true;
    });
  }

  Future<void> logout() async {
    try {
      if (ref.read(mapProvider).isTracking) {
        await ref.read(mapProvider.notifier).stopTracking();
      }
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith('quest_meta_'))) {
      await prefs.remove(k);
    }
    await prefs.remove('tz_manual');

    ActivitySyncService().stop();

    await _storage.deleteAll();
    await AppDatabase().deleteDb();

    ref.invalidate(stepProvider);
    ref.invalidate(questProvider);
    ref.invalidate(userProvider);
    ref.invalidate(leaderboardProvider);
    ref.invalidate(stepsStatsProvider);
    ref.invalidate(daySummaryProvider);
    ref.invalidate(mapProvider);
    ref.invalidate(pendingRewardsProvider);
    ref.invalidate(stepsSyncedProvider);
    ref.invalidate(progressEventProvider);
    ref.invalidate(rewardFlyProvider);

    if (ref.mounted) {
      state = const AsyncData(false);
    }
  }
}

final authViewModelProvider = AsyncNotifierProvider<AuthViewModel, bool>(
  AuthViewModel.new,
);