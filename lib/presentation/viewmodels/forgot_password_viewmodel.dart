import 'package:conquest/data/sources/remote/auth_remote_source.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ForgotPasswordViewModel extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> sendCode(String email) =>
      _run(() => AuthRemoteSource().forgotPassword(email));

  Future<bool> reset(String email, String code, String newPassword) =>
      _run(() => AuthRemoteSource().resetPassword(email, code, newPassword));

  Future<bool> _run(Future<void> Function() request) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(request);
    if (ref.mounted) state = result;
    return !result.hasError;
  }
}

final forgotPasswordProvider =
    AsyncNotifierProvider.autoDispose<ForgotPasswordViewModel, void>(
      ForgotPasswordViewModel.new,
    );