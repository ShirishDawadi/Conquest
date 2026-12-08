import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/core/validators/input_validators.dart';
import 'package:conquest/presentation/viewmodels/user_viewmodel.dart';
import 'package:conquest/presentation/views/shared_widgets/app_text_field.dart';
import 'package:conquest/presentation/views/shared_widgets/glass_container.dart';
import 'package:conquest/presentation/views/shared_widgets/page_header.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;

  String? _currentError;
  String? _newError;
  String? _confirmError;

  @override
  void initState() {
    super.initState();
    for (final c in [_currentController, _newController, _confirmController]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_isSubmitting &&
      _currentController.text.isNotEmpty &&
      _newController.text.isNotEmpty &&
      _confirmController.text.isNotEmpty;

  void _showMessage(String message, {Color? color}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1200),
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

  Future<void> _submit() async {
    setState(() {
      _currentError = InputValidators.validateCurrentPassword(
        _currentController.text,
      );
      _newError = InputValidators.validateNewPassword(
        _newController.text,
        _currentController.text,
      );
      _confirmError = InputValidators.validatePasswordMatch(
        _confirmController.text,
        _newController.text,
      );
    });

    if (_currentError != null || _newError != null || _confirmError != null) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final error = await ref
        .read(userProvider.notifier)
        .changePassword(
          current: _currentController.text,
          next: _newController.text,
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error == null) {
      _showMessage('Password updated', color: AppColors.greenish_3);
      Navigator.pop(context);
    } else if (error.isFieldError) {
      setState(() {
        if (error.message.contains('Current')) {
          _currentError = error.message;
        } else {
          _newError = error.message;
        }
      });
    } else {
      _showMessage(error.message);
    }
  }

  Widget _toggle(bool obscure, VoidCallback onTap) => IconButton(
    icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
    onPressed: onTap,
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.75);
    final border = scheme.onSurface.withValues(alpha: 0.5);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              children: [
                const AppPageHeader(title: 'Change Password', font: 16),
                const SizedBox(height: 16),
                GlassContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: border),
                          ),
                          child: const Icon(Icons.lock_outline, size: 32),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          "Choose a strong password you don't use elsewhere.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: muted , fontFamily: 'gpkn'),
                        ),
                      ),
                      const SizedBox(height: 28),
                      AppTextField(
                        label: 'Current Password',
                        controller: _currentController,
                        obscureText: _obscureCurrent,
                        maxLength: 16,
                        error: _currentError,
                        suffixIcon: _toggle(
                          _obscureCurrent,
                          () => setState(
                            () => _obscureCurrent = !_obscureCurrent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'New Password',
                        controller: _newController,
                        obscureText: _obscureNew,
                        maxLength: 16,
                        error: _newError,
                        suffixIcon: _toggle(
                          _obscureNew,
                          () => setState(() => _obscureNew = !_obscureNew),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 6, 0, 0),
                        child: Text(
                          '8 to 16 characters, no spaces',
                          style: TextStyle(fontSize: 10, color: muted),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Confirm New Password',
                        controller: _confirmController,
                        obscureText: _obscureConfirm,
                        maxLength: 16,
                        error: _confirmError,
                        suffixIcon: _toggle(
                          _obscureConfirm,
                          () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _canSubmit ? _submit : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.greenish_3,
                            disabledBackgroundColor: AppColors.greenish_3
                                .withValues(alpha: 0.5),
                            foregroundColor: Colors.white,
                            disabledForegroundColor: Colors.white.withValues(
                              alpha: 0.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CupertinoActivityIndicator(
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Update Password',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
