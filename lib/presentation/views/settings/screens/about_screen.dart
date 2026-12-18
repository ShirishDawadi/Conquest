import 'package:conquest/presentation/viewmodels/app_info_viewmodel.dart';
import 'package:conquest/presentation/views/settings/screens/licenses_screen.dart';
import 'package:conquest/presentation/views/shared_widgets/page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

const _privacyPolicyUrl = 'https://conquest.shirishdawadi.com.np/privacy';
const _termsUrl = 'https://conquest.shirishdawadi.com.np/terms';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Could not open link')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.75);
    final border = scheme.onSurface.withValues(alpha: 0.5);
    final info = ref.watch(packageInfoProvider).value;

    final versionText = info == null
        ? ''
        : 'v${info.version}${info.buildNumber.isNotEmpty ? ' (${info.buildNumber})' : ''}';

    Widget row({
      required IconData icon,
      required String title,
      required VoidCallback onTap,
    }) => InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 8, 16),
        child: Row(
          children: [
            Icon(icon, size: 24),
            const SizedBox(width: 22),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 14))),
            SvgPicture.asset(
              'assets/icons/nav_right.svg',
              colorFilter: ColorFilter.mode(muted, BlendMode.srcIn),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            children: [
              const AppPageHeader(title: 'About'),
              const SizedBox(height: 32),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/images/logo_square.png',
                  width: 96,
                  height: 96,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'conquest',
                style: TextStyle(fontFamily: 'Vertigo', fontSize: 28),
              ),
              const SizedBox(height: 4),
              Text(
                'Outside is the new meta.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  versionText.isEmpty ? '...' : versionText,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 32),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    row(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Privacy Policy',
                      onTap: () => _open(context, _privacyPolicyUrl),
                    ),
                    Divider(
                      height: 0.5,
                      indent: 20,
                      endIndent: 20,
                      color: border,
                    ),
                    row(
                      icon: Icons.description_outlined,
                      title: 'Terms of Service',
                      onTap: () => _open(context, _termsUrl),
                    ),
                    Divider(
                      height: 0.5,
                      indent: 20,
                      endIndent: 20,
                      color: border,
                    ),
                    row(
                      icon: Icons.article_outlined,
                      title: 'Open Source Licenses',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LicensesScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text(
                '© ${DateTime.now().year} Conquest',
                style: TextStyle(fontSize: 10, color: muted),
              ),
              const SizedBox(height: 4),
              Text(
                'Made in Nepal',
                style: TextStyle(fontSize: 10, color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}