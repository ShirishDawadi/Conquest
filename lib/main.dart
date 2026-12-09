import 'package:conquest/core/network/auth_interceptor.dart';
import 'package:conquest/core/services/location_service.dart';
import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/core/theme/app_theme.dart';
import 'package:conquest/presentation/viewmodels/auth_viewmodel.dart';
import 'package:conquest/presentation/viewmodels/theme_viewmodel.dart';
import 'package:conquest/presentation/views/auth/landing_screen.dart';
import 'package:conquest/presentation/views/shell/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final navigatorKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();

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

class MainApp extends ConsumerStatefulWidget {
  final bool isLoggedIn;
  const MainApp({super.key, required this.isLoggedIn});

  @override
  ConsumerState<MainApp> createState() => _MainAppState();
}

class _MainAppState extends ConsumerState<MainApp> {
  @override
  void initState() {
    super.initState();
    AuthInterceptor.onSessionExpired = () async {
      await ref.read(authViewModelProvider.notifier).logout();
      navigatorKey.currentState?.pushNamedAndRemoveUntil(
        '/landing',
        (_) => false,
      );
            messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(milliseconds: 2000),
            backgroundColor: AppColors.master_mid,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            content: const Center(
              child: Text(
                'You were signed out. Please log in again.',
                style: TextStyle(
                  fontFamily: 'Gpkn',
                  color: Colors.white,
                  fontSize: 10,
                ),
              ),
            ),
          ),
        );
    };
  }

  @override
  void dispose() {
    AuthInterceptor.onSessionExpired = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: messengerKey,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),
      debugShowCheckedModeBanner: false,
      // showPerformanceOverlay: true,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ref.watch(themeModeProvider),
      home: widget.isLoggedIn ? const MainScreen() : const LandingScreen(),
      routes: {
        '/home': (context) => const MainScreen(),
        '/landing': (context) => const LandingScreen(),
      },
    );
  }
}