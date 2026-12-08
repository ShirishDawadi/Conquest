import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/presentation/viewmodels/user_viewmodel.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _reasons = {
  'username': 'Inappropriate name or username',
  'photo': 'Inappropriate photo',
  'cheating': 'Cheating',
  'other': 'Other',
};

class ReportSheet extends ConsumerStatefulWidget {
  final int userId;
  const ReportSheet({super.key, required this.userId});

  static Future<void> show(BuildContext context, int userId) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ReportSheet(userId: userId),
    );
  }

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  final _details = TextEditingController();
  String? _reason;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    final text = _details.text.trim();
    final error = await ref
        .read(userProvider.notifier)
        .reportUser(widget.userId, _reason!, text.isEmpty ? null : text);

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _busy = false;
        _error = error.message;
      });
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1500),
          backgroundColor: AppColors.greenish_3,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: const Center(
            child: Text(
              'Report sent. Thank you.',
              style: TextStyle(
                fontFamily: 'Gpkn',
                color: Colors.white,
                fontSize: 10,
              ),
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.75);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Report user',
                style: TextStyle(fontFamily: 'Vertigo', fontSize: 18),
              ),
              const SizedBox(height: 4),
              Text(
                'Why are you reporting this user?',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 8),
              for (final e in _reasons.entries)
                InkWell(
                  onTap: _busy ? null : () => setState(() => _reason = e.key),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _reason == e.key
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 22,
                          color: _reason == e.key ? AppColors.greenish_3 : null,
                        ),
                        const SizedBox(width: 12),
                        Text(e.value, style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _details,
                maxLength: 300,
                maxLines: 3,
                cursorColor: AppColors.greenish_4,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Add details (optional)',
                  hintStyle: TextStyle(fontSize: 14, color: muted),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.greenish_2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppColors.greenish_3,
                      width: 2,
                    ),
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.master_mid,
                    ),
                  ),
                ),
              SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy || _reason == null ? null : _send,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.master_mid,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _busy
                      ? const CupertinoActivityIndicator(color: Colors.white)
                      : const Text('Send Report'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
