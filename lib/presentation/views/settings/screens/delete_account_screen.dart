import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/presentation/viewmodels/auth_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/user_viewmodel.dart';
import 'package:conquest/presentation/views/shared_widgets/app_text_field.dart';
import 'package:conquest/presentation/views/shared_widgets/glass_container.dart';
import 'package:conquest/presentation/views/shared_widgets/page_header.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _isSubmitting = false;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(
      () => setState(() => _passwordError = null),
    );
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1500),
          backgroundColor: AppColors.master_mid,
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

  Future<void> _delete() async {
    if (_passwordController.text.isEmpty) {
      setState(() => _passwordError = 'Enter your password');
      return;
    }

    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete account?', style: TextStyle(fontSize: 16)),
        content: const Text(
          'All your progress, sessions and photos will be permanently deleted. This cannot be undone.',
          style: TextStyle(fontSize: 12),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final error = await ref
        .read(userProvider.notifier)
        .deleteAccount(_passwordController.text);

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isSubmitting = false;
        if (error.isFieldError) _passwordError = error.message;
      });
      if (!error.isFieldError) _showError(error.message);
      return;
    }

    final nav = Navigator.of(context);
    await ref.read(authViewModelProvider.notifier).logout();
    nav.pushNamedAndRemoveUntil('/landing', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.75);
    final border = scheme.onSurface.withValues(alpha: 0.5);

    Widget bullet(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ', style: TextStyle(fontSize: 12, color: muted)),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 12, color: muted)),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              children: [
                const AppPageHeader(title: 'Delete Account', font: 16),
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
                            border: Border.all(
                              color: AppColors.master_mid.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                          child: Icon(
                            Icons.delete_outline,
                            size: 32,
                            color: AppColors.master_mid.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Center(
                        child: Text(
                          'This permanently deletes your account.',
                          style: TextStyle(fontFamily: 'Gpkn', fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            bullet('Your profile, XP, level and streaks'),
                            bullet('Your step history and daily quests'),
                            bullet('Your GPS sessions and routes'),
                            bullet('Your object photos'),
                            bullet('Your place on the leaderboard'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      AppTextField(
                        label: 'Confirm with your password',
                        controller: _passwordController,
                        obscureText: _obscure,
                        maxLength: 16,
                        error: _passwordError,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure ? Icons.visibility_off : Icons.visibility,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _isSubmitting ? null : _delete,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.master_mid,
                            disabledBackgroundColor: AppColors.master_mid
                                .withValues(alpha: 0.5),
                            foregroundColor: Colors.white,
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
                                  'Delete My Account',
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
