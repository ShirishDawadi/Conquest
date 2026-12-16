import 'dart:async';
import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/core/validators/input_validators.dart';
import 'package:conquest/presentation/viewmodels/auth_viewmodel.dart';
import 'package:conquest/presentation/views/home/steps_reset_screen.dart';
import 'package:conquest/presentation/views/shared_widgets/app_text_field.dart';
import 'package:conquest/presentation/views/shared_widgets/glass_container.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;

  final _fullnameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _codeController = TextEditingController();

  String? _fullNameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _codeError;

  bool _codeStep = false;
  Timer? _resendTimer;
  int _resendIn = 0;

  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _fullnameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _codeController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _showMessage(String message, {Color? color}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1500),
          backgroundColor: color ?? AppColors.master_mid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Center(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Gpkn',
                color: Colors.white,
                fontSize: 10,
              ),
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _register() {
    setState(() {
      _fullNameError = InputValidators.validateFullName(
        _fullnameController.text,
      );

      _emailError = InputValidators.validateEmail(_emailController.text);

      _passwordError = InputValidators.validatePassword(
        _passwordController.text,
      );

      _confirmError = _confirmController.text == _passwordController.text
          ? null
          : 'Passwords do not match';
    });

    if (_fullNameError != null ||
        _emailError != null ||
        _passwordError != null ||
        _confirmError != null) {
      return;
    }

    FocusScope.of(context).unfocus();
    _sendCode();
  }

  Future<void> _sendCode() async {
    final sent = await ref
        .read(authViewModelProvider.notifier)
        .sendRegisterCode(
          _fullnameController.text.trim(),
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
    if (!sent || !mounted) return;
    _showCodeStep();
    _showMessage('Code sent', color: AppColors.greenish_3);
  }

  void _showCodeStep() {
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

  void _backToForm() {
    setState(() => _codeStep = false);
  }

  void _verify() {
    final code = _codeController.text.trim();
    setState(() {
      _codeError = code.length == 6 ? null : 'Enter the 6-digit code';
    });
    if (_codeError != null) return;

    FocusScope.of(context).unfocus();

    ref
        .read(authViewModelProvider.notifier)
        .verifyRegister(
          _fullnameController.text.trim(),
          _emailController.text.trim(),
          _passwordController.text.trim(),
          code,
        );
  }

  void _handleError(Object e) {
    final response = e is DioException ? e.response : null;
    final data = response?.data;
    final detail = data is Map && data['detail'] is String
        ? data['detail'] as String
        : null;

    if (detail == 'Email already registered') {
      setState(() {
        _codeStep = false;
        _emailError = detail;
      });
      return;
    }

    if (!_codeStep && detail != null && detail.startsWith('Please wait')) {
      _showCodeStep();
      return;
    }

    if (_codeStep &&
        detail != null &&
        (detail.contains('code') || detail.contains('attempts'))) {
      setState(() => _codeError = detail);
      return;
    }

    _showMessage(
      detail ??
          (response?.statusCode == 429
              ? 'Too many requests, try again later'
              : 'Registration Failed'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final showCode = _codeStep;

    ref.listen(authViewModelProvider, (previous, next) {
      if (previous is! AsyncLoading) return;

      next.when(
        data: (success) {
          if (success) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const StepsResetScreen()),
              (route) => false,
            );
          }
        },
        loading: () {},
        error: (e, _) => _handleError(e),
      );
    });

    return PopScope(
      canPop: !_codeStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToForm();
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
            FadeTransition(
              opacity: _fade,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: SizedBox(
                  height: screenHeight,
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).viewInsets.bottom,
                    ),
                    child: Center(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: GlassContainer(
                            borderRadius: 24,
                            blur: 100,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 30,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'sign up',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontFamily: 'Vertigo',
                                      letterSpacing: 10,
                                    ),
                                  ),
                                  const SizedBox(height: 32),
                                  if (!showCode) ...[
                                    AppTextField(
                                      label: 'Full Name',
                                      controller: _fullnameController,
                                      iconAsset: 'assets/icons/profile.svg',
                                      maxLength: 20,
                                      error: _fullNameError,
                                    ),
                                    const SizedBox(height: 16),

                                    AppTextField(
                                      label: 'Email',
                                      controller: _emailController,
                                      iconAsset: 'assets/icons/email.svg',
                                      keyboardType: TextInputType.emailAddress,
                                      maxLength: 254,
                                      error: _emailError,
                                    ),
                                    const SizedBox(height: 16),

                                    AppTextField(
                                      label: 'Password',
                                      maxLength: 16,
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      error: _passwordError,
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off
                                              : Icons.visibility,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    AppTextField(
                                      label: 'Confirm Password',
                                      maxLength: 16,
                                      controller: _confirmController,
                                      obscureText: _obscurePassword,
                                      error: _confirmError,
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off
                                              : Icons.visibility,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                      ),
                                    ),
                                  ] else ...[
                                    Text(
                                      'Enter the code sent to\n${_emailController.text.trim()}',
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    _OtpBoxes(
                                      controller: _codeController,
                                      error: _codeError,
                                    ),
                                  ],
                                  const SizedBox(height: 24),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed:
                                          ref
                                              .watch(authViewModelProvider)
                                              .isLoading
                                          ? null
                                          : showCode
                                          ? _verify
                                          : _register,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.greenish_3,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child:
                                          ref
                                              .watch(authViewModelProvider)
                                              .isLoading
                                          ? const CupertinoActivityIndicator(
                                              color: Colors.white,
                                            )
                                          : Text(
                                              showCode ? 'Verify' : 'Sign Up',
                                              style: const TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                    ),
                                  ),
                                  if (showCode) ...[
                                    const SizedBox(height: 8),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.master_mid,
                                      ),
                                      onPressed:
                                          _resendIn > 0 ||
                                              ref
                                                  .watch(authViewModelProvider)
                                                  .isLoading
                                          ? null
                                          : _sendCode,
                                      child: Text(
                                        _resendIn > 0
                                            ? 'Resend in ${_resendIn}s'
                                            : 'Resend code',
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _backToForm,
                                      child: const Text(
                                        'Change email',
                                        style: TextStyle(
                                          color: AppColors.greenish_3,
                                        ),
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

class _OtpBoxes extends StatefulWidget {
  const _OtpBoxes({required this.controller, this.error});

  final TextEditingController controller;
  final String? error;

  @override
  State<_OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<_OtpBoxes> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Stack(
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([widget.controller, _focusNode]),
              builder: (context, _) {
                final code = widget.controller.text;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (i) {
                    final active =
                        _focusNode.hasFocus && i == code.length.clamp(0, 5);
                    return Container(
                      width: screenWidth * 0.11,
                      height: screenWidth * 0.13,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          width: active ? 2 : 1,
                          color: widget.error != null
                              ? scheme.error
                              : active
                              ? scheme.onSurface
                              : scheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        i < code.length ? code[i] : '',
                        style: TextStyle(
                          fontSize: screenWidth * 0.055,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  autofocus: true,
                  showCursor: false,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (widget.error != null) ...[
          const SizedBox(height: 8),
          Text(
            widget.error!,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
