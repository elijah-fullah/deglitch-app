import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:gap/gap.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../controllers/super_mobile_router/super_mobile_router.dart';
import '../controllers/super_web_router/super_web_router.dart';
import '../controllers/auth_controller.dart';
import '../l10n/app_localizations.dart';
import '../services/app_protection_service.dart';
import '../services/dg_ui_text.dart';
import '../services/gateway_auto_connect_supervisor.dart';
import '../services/language_controller.dart';
import '../services/platform_experience.dart';
import '../services/push_notification_service.dart';
import '../widgets/dg_privacy_pages.dart';
import '../widgets/dg_startup_shimmer.dart';
import '../widgets/dg_voice_layer.dart';
import '../widgets/web_startup_shimmer.dart';
export 'auth_checker_logic.dart'
    show
        AuthChecker,
        AuthCheckerRoutes,
        AuthRoleException,
        AuthRoleService,
        AuthRouterGuard,
        GoRouterAuthRefresh;

class AuthApp extends StatefulWidget {
  const AuthApp({super.key});

  @override
  State<AuthApp> createState() => _AuthAppState();
}

class _AuthAppState extends State<AuthApp> {
  late final LanguageController _languageController;
  late Future<void> _initialization;
  SuperMobileNavigation? _mobileNavigation;
  SuperWebNavigation? _webNavigation;
  GoRouter? _router;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _languageController = LanguageController();
    _initialization = _initialize();
    AppProtectionService.instance.start();
    unawaited(GatewayAutoConnectSupervisor.instance.start());
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) unawaited(AppProtectionService.instance.onSignedIn());
      if (!Get.isRegistered<AuthController>()) return;
      Get.find<AuthController>().getUserData();
      unawaited(GatewayAutoConnectSupervisor.instance.onAuthChanged());
    });
  }

  Future<void> _initialize() async {
    await _languageController.load();

    if (!Get.isRegistered<AuthController>()) {
      Get.put<AuthController>(AuthController(), permanent: true);
    }
    Get.find<AuthController>().getUserData();
    // Optional: FCM setup runs independently so token/network delays never
    // hold the app's authentication gate or first screen hostage.
    if (supportsNativePushNotifications) {
      unawaited(PushNotificationService.instance.start());
    }

    if (_router == null) {
      if (usesDesktopExperience) {
        final navigation = SuperWebNavigation(_languageController);
        _webNavigation = navigation;
        _router = navigation.superWebRouter;
      } else {
        final navigation = SuperMobileNavigation(_languageController);
        _mobileNavigation = navigation;
        _router = navigation.superMobileRouter;
      }
    }
  }

  void _retryInitialization() {
    setState(() {
      _initialization = _initialize();
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    unawaited(AppProtectionService.instance.stop());
    unawaited(GatewayAutoConnectSupervisor.instance.stop());
    _mobileNavigation?.dispose();
    _webNavigation?.dispose();
    if (supportsNativePushNotifications) {
      unawaited(PushNotificationService.instance.dispose());
    }
    _languageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: _AppInitializationScreen(),
          );
        }

        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: _languageController.locale,
            supportedLocales: LanguageController.supportedLocales,
            localizationsDelegates: _localizationsDelegates,
            home: _AppInitializationError(onRetry: _retryInitialization),
          );
        }

        return AnimatedBuilder(
          animation: _languageController,
          builder: (context, _) {
            return MaterialApp.router(
              theme: ThemeData(
                fontFamilyFallback: DgUiText.fontFallback(
                  _languageController.locale,
                ),
              ),
              title: 'DēGlitch',
              debugShowCheckedModeBanner: false,
              locale: _languageController.locale,
              supportedLocales: LanguageController.supportedLocales,
              localizationsDelegates: _localizationsDelegates,
              builder: (context, child) {
                if (child == null) return const SizedBox.shrink();
                return DgTranslationScope(
                  child: DgKillSwitchBanner(child: DgVoiceLayer(child: child)),
                );
              },
              routerConfig: _router!,
            );
          },
        );
      },
    );
  }
}

const List<LocalizationsDelegate<dynamic>> _localizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      _KrioAwareMaterialLocalizationsDelegate(),
      _KrioAwareCupertinoLocalizationsDelegate(),
      GlobalWidgetsLocalizations.delegate,
    ];

class _AppInitializationScreen extends StatelessWidget {
  const _AppInitializationScreen();

  @override
  Widget build(BuildContext context) {
    return usesDesktopExperience
        ? const WebStartupShimmer()
        : const DgStartupShimmer();
  }
}

class _AppInitializationError extends StatelessWidget {
  const _AppInitializationError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FF),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFF0878F9),
                  size: 48,
                ),
                const Gap(16),
                const DgText(
                  'DēGlitch could not finish starting',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF102D50),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Gap(10),
                const DgText(
                  'Check the app setup and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF5D7895), height: 1.5),
                ),
                const Gap(22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onRetry,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0878F9),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const DgText('Retry'),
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

/// Flutter's Material labels fall back to English when the app language is
/// Krio; DēGlitch's own AppLocalizations strings remain in Krio.
class _KrioAwareMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _KrioAwareMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return locale.languageCode == 'kri' ||
        GlobalMaterialLocalizations.delegate.isSupported(locale);
  }

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final frameworkLocale = locale.languageCode == 'kri'
        ? const Locale('en')
        : locale;
    return GlobalMaterialLocalizations.delegate.load(frameworkLocale);
  }

  @override
  bool shouldReload(_KrioAwareMaterialLocalizationsDelegate old) => false;
}

/// Flutter's Cupertino labels fall back to English when the app language is
/// Krio; DēGlitch's own AppLocalizations strings remain in Krio.
class _KrioAwareCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _KrioAwareCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return locale.languageCode == 'kri' ||
        GlobalCupertinoLocalizations.delegate.isSupported(locale);
  }

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    final frameworkLocale = locale.languageCode == 'kri'
        ? const Locale('en')
        : locale;
    return GlobalCupertinoLocalizations.delegate.load(frameworkLocale);
  }

  @override
  bool shouldReload(_KrioAwareCupertinoLocalizationsDelegate old) => false;
}
