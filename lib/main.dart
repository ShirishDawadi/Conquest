import 'package:conquest/core/services/location_service.dart';
import 'package:conquest/core/theme/app_theme.dart';
import 'package:conquest/presentation/viewmodels/theme_viewmodel.dart';
import 'package:conquest/presentation/views/auth/landing_screen.dart';
import 'package:conquest/presentation/views/shell/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  await LocationService().initialize();

  final storage = const FlutterSecureStorage();
  final token = await storage.read(key: 'access_token');
  final themeMode = await ThemeModeNotifier.load();

  runApp(
    ProviderScope(
      overrides: [
        themeModeProvider.overrideWith(() => ThemeModeNotifier(themeMode)),
      ],
      child: MainApp(isLoggedIn: token != null),
    ),
  );
}

class MainApp extends ConsumerWidget {
  final bool isLoggedIn;
  const MainApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),
      debugShowCheckedModeBanner: false,
      // showPerformanceOverlay: true,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ref.watch(themeModeProvider),
      home: isLoggedIn ? const MainScreen() : const LandingScreen(),
      routes: {
        '/home': (context) => const MainScreen(),
        '/landing': (context) => const LandingScreen(),
      },
    );
  }
}
