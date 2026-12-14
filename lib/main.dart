import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/accessibility/accessibility_providers.dart';
import 'core/constants/app_constants.dart';
import 'core/firebase/firebase_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Use clean HTML5 path URLs on web
  if (kIsWeb) {
    usePathUrlStrategy();
  }

  // Initialize SharedPreferences for persistent accessibility settings
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (e) {
    debugPrint('[diet2dine] SharedPreferences init note: $e');
  }

  // Initialize Firebase (and connect to Emulator Suite in local development)
  await FirebaseConfig.initialize();

  runApp(
    ProviderScope(
      overrides: [
        if (prefs != null) sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const Diet2DineApp(),
    ),
  );
}

class Diet2DineApp extends ConsumerWidget {
  const Diet2DineApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final a11y = ref.watch(accessibilityProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      themeMode: ThemeMode.light,
      theme: AppTheme.lightTheme(fontScale: a11y.fontScaleMultiplier),
      builder: (context, child) {
        return ListenableBuilder(
          listenable: router.routeInformationProvider,
          builder: (context, _) {
            final path = router.routeInformationProvider.value.uri.path;
            final isAdminRoute = path.startsWith('/care') ||
                path.startsWith('/admin') ||
                path == '/diet-plan-builder' ||
                path == '/clinical-recipes';
            final activeTheme = isAdminRoute
                ? AppTheme.adminPortalTheme(fontScale: a11y.fontScaleMultiplier)
                : AppTheme.lightTheme(fontScale: a11y.fontScaleMultiplier);
            return Theme(
              data: activeTheme,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        );
      },
    );
  }
}
