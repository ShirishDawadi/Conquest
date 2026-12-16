import 'dart:async';
import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/core/validators/input_validators.dart';
import 'package:conquest/presentation/viewmodels/forgot_password_viewmodel.dart';
import 'package:conquest/presentation/views/shared_widgets/app_snack_bar.dart';
import 'package:conquest/presentation/views/shared_widgets/app_text_field.dart';
import 'package:conquest/presentation/views/shared_widgets/glass_container.dart';
import 'package:conquest/presentation/views/shared_widgets/otp_boxes.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String? _emailError;
  String? _codeError;
  String? _passwordError;
  String? _confirmError;

  bool _codeStep = false;
  bool _obscurePassword = true;
  Timer? _resendTimer;
  int _resendIn = 0;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _submitEmail() {
    setState(() {
      _emailError = InputValidators.validateEmail(_emailController.text);
    });
    if (_emailError != null) return;

    FocusScope.of(context).unfocus();
    _sendCode();
  }

  Future<void> _sendCode() async {
    final sent = await ref
        .read(forgotPasswordProvider.notifier)
        .sendCode(_emailController.text.trim());
    if (!sent || !mounted) return;

    _resendTimer?.cancel();
    setState(() {
      _codeStep = true;
      _codeError = null;
      _codeController.clear();
      _resendIn = 60;
    });
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _resendIn--);
      if (_resendIn <= 0) timer.cancel();
    });
  }

  Future<void> _reset() async {
    final code = _codeController.text.trim();
    final password = _passwordController.text.trim();

    setState(() {
      _codeError = code.length == 6 ? null : 'Enter the 6-digit code';
      _passwordError = InputValidators.validatePassword(
        _passwordController.text,
      );
      _confirmError = _confirmController.text == _passwordController.text
          ? null
          : 'Passwords do not match';
    });
    if (_codeError != null ||
        _passwordError != null ||
        _confirmError != null) {
      return;
    }

    FocusScope.of(context).unfocus();

    final done = await ref
        .read(forgotPasswordProvider.notifier)
        .reset(_emailController.text.trim(), code, password);
    if (!done || !mounted) return;

    Navigator.pop(context, true);
  }

  void _backToEmail() {
    setState(() => _codeStep = false);
  }

  void _handleError(Object e) {
    final response = e is DioException ? e.response : null;
    final data = response?.data;
    final detail = data is Map && data['detail'] is String
        ? data['detail'] as String
        : null;

    if (_codeStep &&
        detail != null &&
        (detail.contains('code') || detail.contains('attempts'))) {
      setState(() => _codeError = detail);
      return;
    }

    showAppSnackBar(
      context,
      detail ??
          (response?.statusCode == 429
              ? 'Too many requests, try again later'
              : 'Something went wrong'),
    );
  }

  Widget _visibilityToggle() {
    return IconButton(
      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
      onPressed: () {
        setState(() => _obscurePassword = !_obscurePassword);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isLoading = ref.watch(forgotPasswordProvider).isLoading;

    ref.listen(forgotPasswordProvider, (previous, next) {
      if (previous is! AsyncLoading) return;
      next.whenOrNull(error: (e, _) => _handleError(e));
    });

    return PopScope(
      canPop: !_codeStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToEmail();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Positioned(
              bottom: -(screenHeight * 0.75),
              left: -(screenWidth),
              child: Hero(
                tag: 'logo',
                child: SvgPicture.asset(
                  'assets/images/logo_screen.svg',
                  width: screenWidth * 3,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.03),
                  child: GlassContainer(
                    borderRadius: 24,
                    blur: 100,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.05,
                        vertical: screenWidth * 0.075,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'reset',
                            style: TextStyle(
                              fontSize: 24,
                              fontFamily: 'Vertigo',
                              letterSpacing: 10,
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (!_codeStep)
                            AppTextField(
                              label: 'Email',
                              controller: _emailController,
                              iconAsset: 'assets/icons/email.svg',
                              keyboardType: TextInputType.emailAddress,
                              maxLength: 254,
                              error: _emailError,
                            )
                          else ...[
                            Text(
                              'If ${_emailController.text.trim()} is registered, a code is on its way',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            OtpBoxes(
                              controller: _codeController,
                              error: _codeError,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'New Password',
                              maxLength: 16,
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              error: _passwordError,
                              suffixIcon: _visibilityToggle(),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Confirm Password',
                              maxLength: 16,
                              controller: _confirmController,
                              obscureText: _obscurePassword,
                              error: _confirmError,
                              suffixIcon: _visibilityToggle(),
                            ),
                          ],
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isLoading
                                  ? null
                                  : _codeStep
                                  ? _reset
                                  : _submitEmail,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.greenish_3,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: isLoading
                                  ? const CupertinoActivityIndicator(
                                      color: Colors.white,
                                    )
                                  : Text(
                                      _codeStep ? 'Reset Password' : 'Send Code',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                          if (_codeStep) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.master_mid,
                              ),
                              onPressed: _resendIn > 0 || isLoading
                                  ? null
                                  : _sendCode,
                              child: Text(
                                _resendIn > 0
                                    ? 'Resend in ${_resendIn}s'
                                    : 'Resend code',
                              ),
                            ),
                            TextButton(
                              onPressed: _backToEmail,
                              child: const Text(
                                'Change email',
                                style: TextStyle(color: AppColors.greenish_3),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}