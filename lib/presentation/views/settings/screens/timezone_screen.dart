import 'package:conquest/core/services/timezone_service.dart';
import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/presentation/viewmodels/user_viewmodel.dart';
import 'package:conquest/presentation/views/shared_widgets/glass_container.dart';
import 'package:conquest/presentation/views/shared_widgets/page_header.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TimezoneScreen extends ConsumerStatefulWidget {
  const TimezoneScreen({super.key});

  @override
  ConsumerState<TimezoneScreen> createState() => _TimezoneScreenState();
}

class _TimezoneScreenState extends ConsumerState<TimezoneScreen> {
  bool _useDevice = true;
  bool _loaded = false;
  bool _busy = false;
  String _query = '';
  List<String> _all = [];
  String? _device;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final manual = await TimezoneService.isManual();
    final device = await TimezoneService.current();
    final all = await TimezoneService.available();
    if (!mounted) return;
    setState(() {
      _useDevice = !manual;
      _device = device;
      _all = all;
      _loaded = true;
    });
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

  Future<void> _apply(String name, {required bool manual}) async {
    setState(() => _busy = true);
    final error = await ref.read(userProvider.notifier).setTimezone(name);
    if (!mounted) return;
    setState(() => _busy = false);

    if (error != null) {
      _showMessage(error.message);
      ref.invalidate(serverTimezoneProvider);
      return;
    }

    await TimezoneService.setManual(manual);
    ref.invalidate(serverTimezoneProvider);
    setState(() => _useDevice = !manual);
    _showMessage('Timezone updated', color: AppColors.greenish_3);
  }

  Future<void> _onSwitch(bool useDevice) async {
    if (useDevice) {
      final device = _device;
      if (device == null) return;
      await _apply(device, manual: false);
      return;
    }

    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text(
          'Set timezone manually?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: const Text(
          'Your timezone will stop following your phone, even when you travel.\n\n'
          'Your daily quests, streaks and rewards will follow the timezone you pick, so a wrong one can shift your quest days.\n\n'
          'You can change it only once every 24 hours.',
          style: TextStyle(fontSize: 10),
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
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Continue',
              style: TextStyle(
                color: AppColors.master_mid,
              ),
            ),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;
    await TimezoneService.setManual(true);
    setState(() => _useDevice = false);
  }

  Future<void> _confirmPick(String name) async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Change timezone?'),
        content: Text(
          '$name\n\nYour daily quests follow this timezone. You can change it once every 24 hours.',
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
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Change',
              style: TextStyle(color: AppColors.greenish_3),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await _apply(name, manual: true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.75);
    final border = scheme.onSurface.withValues(alpha: 0.5);
    final status = ref.watch(serverTimezoneProvider).value;

    final shown = _query.isEmpty
        ? _all
        : _all
              .where((t) => t.toLowerCase().contains(_query.toLowerCase()))
              .toList();

    final cooldownText = status != null && status.retryAfterSeconds > 0
        ? 'Can change again in ${(status.retryAfterSeconds / 3600).ceil()}h'
        : null;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              children: [
                const AppPageHeader(title: 'Timezone', font: 16),
                const SizedBox(height: 16),
                GlassContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Use device timezone',
                                  style: TextStyle(fontSize: 14),
                                ),
                                Text(
                                  _device ?? '',
                                  style: TextStyle(fontSize: 10, color: muted),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 30,
                            child: FittedBox(
                              child: CupertinoSwitch(
                                value: _useDevice,
                                activeTrackColor: AppColors.greenish_3,
                                onChanged: _busy || !_loaded ? null : _onSwitch,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Current: ${status?.timezone ?? '...'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      if (cooldownText != null)
                        Text(
                          cooldownText,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.master_mid,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (!_loaded)
                  const Expanded(
                    child: Center(
                      child: CupertinoActivityIndicator(radius: 12),
                    ),
                  )
                else if (_useDevice)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          'Your timezone follows your phone automatically, including when you travel. Turn this off to pick one yourself.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ),
                    ),
                  )
                else ...[
                  TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search timezones',
                      hintStyle: TextStyle(fontSize: 14, color: muted),
                      prefixIcon: Icon(Icons.search, color: muted),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: scheme.onSurface),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: shown.isEmpty
                        ? Center(
                            child: Text(
                              'No timezones found',
                              style: TextStyle(fontSize: 12, color: muted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 20),
                            itemCount: shown.length,
                            separatorBuilder: (_, _) =>
                                Divider(height: 0.5, color: border),
                            itemBuilder: (_, i) {
                              final tz = shown[i];
                              final selected = tz == status?.timezone;
                              return InkWell(
                                onTap: _busy || selected
                                    ? null
                                    : () => _confirmPick(tz),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          tz.replaceAll('_', ' '),
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ),
                                      if (selected)
                                        const Icon(
                                          Icons.check,
                                          color: AppColors.greenish_3,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
