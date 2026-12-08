import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/presentation/viewmodels/app_info_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/auth_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/theme_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/user_viewmodel.dart';
import 'package:conquest/presentation/views/profile/edit_profile_screen.dart';
import 'package:conquest/presentation/views/settings/screens/about_screen.dart';
import 'package:conquest/presentation/views/settings/screens/change_password_screen.dart';
import 'package:conquest/presentation/views/settings/screens/delete_account_screen.dart';
import 'package:conquest/presentation/views/settings/screens/timezone_screen.dart';
import 'package:conquest/presentation/views/shared_widgets/glass_container.dart';
import 'package:conquest/presentation/views/shared_widgets/page_header.dart';
import 'package:conquest/presentation/views/shared_widgets/profile_avatar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  String _themeLabel(ThemeMode m) => switch (m) {
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
    ThemeMode.system => 'System',
  };

  String _offsetLabel() {
    final o = DateTime.now().timeZoneOffset;
    final sign = o.isNegative ? '-' : '+';
    final h = o.inHours.abs().toString().padLeft(2, '0');
    final m = (o.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return 'UTC $sign$h:$m';
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final nav = Navigator.of(context);
    await ref.read(authViewModelProvider.notifier).logout();
    nav.pushNamedAndRemoveUntil('/landing', (_) => false);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.75);
    final border = scheme.onSurface.withValues(alpha: 0.5);
    final user = ref.watch(userProvider).value;
    final themeMode = ref.watch(themeModeProvider);
    final isSystem = themeMode == ThemeMode.system;
    final appInfo = ref.watch(packageInfoProvider).value;
    final tzStatus = ref.watch(serverTimezoneProvider).value;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 0, 5),
      child: Text(
        text,
        style: const TextStyle(fontFamily: 'Gpkn', fontSize: 12),
      ),
    );

    Widget group(List<Widget> rows) => Container(
      decoration: BoxDecoration(
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i != rows.length - 1)
              Divider(height: 0.5, indent: 20, endIndent: 20, color: border),
          ],
        ],
      ),
    );

    Widget row({
      required IconData icon,
      required String title,
      required String subtitle,
      VoidCallback? onTap,
      Color? color,
    }) => InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 8, 14),
        child: Row(
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(width: 22),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 14, color: color)),
                  Text(subtitle, style: TextStyle(fontSize: 10, color: muted)),
                ],
              ),
            ),
            SvgPicture.asset(
              'assets/icons/nav_right.svg',
              colorFilter: ColorFilter.mode(muted, BlendMode.srcIn),
            ),
          ],
        ),
      ),
    );

    Widget themeCard() => Container(
      decoration: BoxDecoration(
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 14, 10),
            child: Row(
              children: [
                const Icon(Icons.palette_outlined, size: 24),
                const SizedBox(width: 22),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Theme', style: TextStyle(fontSize: 14)),
                      Text(
                        _themeLabel(themeMode),
                        style: TextStyle(fontSize: 10, color: muted),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 30,
                  child: FittedBox(
                    child: CupertinoSwitch(
                      value: isSystem,
                      activeTrackColor: AppColors.greenish_3,
                      onChanged: (on) {
                        final notifier = ref.read(themeModeProvider.notifier);
                        final dark =
                            Theme.of(context).brightness == Brightness.dark;
                        final next = on
                            ? ThemeMode.system
                            : (dark ? ThemeMode.dark : ThemeMode.light);
                        Future.delayed(
                          const Duration(milliseconds: 250),
                          () => notifier.set(next),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: isSystem
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ThemeChoice(
                          isDark: true,
                          selected: themeMode == ThemeMode.dark,
                          onTap: () => ref
                              .read(themeModeProvider.notifier)
                              .set(ThemeMode.dark),
                        ),
                        _ThemeChoice(
                          isDark: false,
                          selected: themeMode == ThemeMode.light,
                          onTap: () => ref
                              .read(themeModeProvider.notifier)
                              .set(ThemeMode.light),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppPageHeader(title: 'Setting'),
              const SizedBox(height: 16),
              if (user != null)
                InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EditProfileScreen(),
                    ),
                  ),
                  child: GlassContainer(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Hero(
                          tag: 'profile-avatar',
                          child: ProfileAvatar(
                            photoUrl: user.profilePhoto,
                            radius: 25,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName ?? user.username,
                                style: const TextStyle(
                                  fontFamily: 'Vertigo',
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '@${user.username}',
                                style: TextStyle(fontSize: 10, color: muted),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: muted),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              label('Appearance'),
              themeCard(),
              label('Account'),
              group([
                row(
                  icon: Icons.lock_outline,
                  title: 'Change Password',
                  subtitle: 'Keep your account secure',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ChangePasswordScreen(),
                    ),
                  ),
                ),
                row(
                  icon: Icons.access_time,
                  title: 'TimeZone',
                  subtitle: tzStatus?.timezone ?? _offsetLabel(),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TimezoneScreen()),
                    );
                    ref.invalidate(serverTimezoneProvider);
                  },
                ),
              ]),
              label('More'),
              group([
                row(
                  icon: Icons.info_outline,
                  title: 'About',
                  subtitle: appInfo == null
                      ? 'App version'
                      : 'App version v${appInfo.version}',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                row(
                  icon: Icons.delete_outline,
                  title: 'Delete Account',
                  subtitle: 'Permanently delete your account',
                  color: AppColors.master_mid.withValues(alpha: 0.85),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DeleteAccountScreen(),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _logout(context, ref),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.logout, size: 24),
                      const SizedBox(width: 22),
                      Text(
                        'Logout',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.master_mid.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  final bool isDark;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChoice({
    required this.isDark,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? Colors.black : Colors.white;
    final fg = isDark ? Colors.white : Colors.black;
    final line = fg.withValues(alpha: 0.25);

    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: line,
        borderRadius: BorderRadius.circular(2),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 90,
            height: 150,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected
                    ? AppColors.greenish_3
                    : Colors.grey.withValues(alpha: 0.5),
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: bar(34, 5)),
                const SizedBox(height: 10),
                Container(
                  height: 22,
                  decoration: BoxDecoration(
                    border: Border.all(color: line),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                bar(30, 3),
                const SizedBox(height: 3),
                Container(
                  height: 18,
                  decoration: BoxDecoration(
                    border: Border.all(color: line),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 8),
                bar(30, 3),
                const SizedBox(height: 3),
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: line),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 24,
            color: selected ? AppColors.greenish_3 : null,
          ),
        ],
      ),
    );
  }
}
