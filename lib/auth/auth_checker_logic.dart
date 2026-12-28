import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/dg_ui_text.dart';
import '../services/push_notification_service.dart';
import '../services/platform_experience.dart';
import '../screens/mobile/mobile_auth/mobile_sign_in_screen.dart';
import '../screens/mobile/mobile_onboarding/mobile_onboarding_screen.dart';
import '../screens/web/web_auth/web_sign_in_screen.dart';
import '../screens/web/web_onboarding_screen.dart';
import '../widgets/web_startup_shimmer.dart';
import '../widgets/dg_startup_shimmer.dart';

/// Paths used by the entry/auth checker and by the GoRouter redirect guard.
/// Keep these aligned with paths registered in the app's routers.
abstract final class AuthCheckerRoutes {
  static const entry = '/auth-checker';
  static const onboarding = '/mobile-onboarding';
  static const signIn = '/mobile-sign-in';
  static const signUp = '/mobile-sign-up';
  static const forgotPassword = '/mobile-forgot-password';

  static const webSplash = '/web-splash';
  static const webOnboarding = '/web-onboarding';
  static const webSignIn = '/web-sign-in';
  static const webSignUp = '/web-sign-up';
  static const webForgotPassword = '/web-forgot-password';

  static const superHome = '/super-mobile-home';
  static const superWebHome = '/super-web/overview';
  static const adminHome = '/admin-mobile-home';
  static const endUserHome = '/enduser-mobile-home';
  static const adminWebHome = '/admin-web/overview';
  static const endUserWebHome = '/enduser-web/overview';

  static const onboardingPreferenceKey = 'deglitch_onboarding_complete';
  static const webOnboardingPreferenceKey = 'deglitch_web_onboarding_complete';

  static const publicPaths = <String>{
    onboarding,
    signIn,
    signUp,
    forgotPassword,
    webSplash,
    webOnboarding,
    webSignIn,
    webSignUp,
    webForgotPassword,
    '/auth/action',
    '/__/auth/links',
    '/mobile-splash',
    // Temporary compatibility aliases used by older auth-screen code.
    '/sign-in',
    '/sign-up',
    '/forgot-password',
  };

  static const roleDestinations = <String, String>{
    'super': superHome,
    'admin': adminHome,
    'enduser': endUserHome,
  };

  /// Browser and native desktop sessions use the dedicated wide-screen route
  /// tree. Android and iOS use the mobile route tree.
  static bool usesWebWorkspace() => usesDesktopExperience;

  static String? destinationForRole(String role, {bool useWebRoutes = false}) {
    if (useWebRoutes) {
      switch (role) {
        case 'super':
          return superWebHome;
        case 'admin':
          return adminWebHome;
        case 'enduser':
          return endUserWebHome;
        default:
          return null;
      }
    }
    return roleDestinations[role];
  }

  static String? prefixForRole(String role, {bool useWebRoutes = false}) {
    switch (role) {
      case 'super':
        return useWebRoutes ? '/super-web/' : '/super-mobile-';
      case 'admin':
        return useWebRoutes ? '/admin-web/' : '/admin-mobile-';
      case 'enduser':
        return useWebRoutes ? '/enduser-web/' : '/enduser-mobile-';
      default:
        return null;
    }
  }
}

/// Loads the signed-in user's assigned role from their profile
/// in the `users` collection, matched by the stored Firebase UID.

class AuthRoleService {
  AuthRoleService._();

  static final Map<String, Future<String>> _roleRequests = {};

  static Future<String> roleFor(User user, {bool forceRefresh = false}) {
    if (forceRefresh) {
      _roleRequests.remove(user.uid);
    }

    return _roleRequests.putIfAbsent(user.uid, () => _loadRole(user));
  }

  static void invalidate(String uid) {
    _roleRequests.remove(uid);
  }

  static void clearCache() {
    _roleRequests.clear();
  }

  static Future<String> _loadRole(User user) async {
    QuerySnapshot<Map<String, dynamic>>? result;

    // Allow time for registration to finish creating the profile.
    for (var attempt = 0; attempt < 4; attempt++) {
      result = await FirebaseFirestore.instance
          .collection('users')
          .where('id', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (result.docs.isNotEmpty || attempt == 3) {
        break;
      }

      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    if (result == null || result.docs.isEmpty) {
      throw const AuthRoleException(
        'Your account exists, but your user profile has not been created yet.',
      );
    }

    final data = result.docs.first.data();
    final rawRole = data['role'];

    if (rawRole is! String || rawRole.trim().isEmpty) {
      throw const AuthRoleException(
        'Your account does not have a role assigned yet. Please contact support.',
      );
    }

    final normalized = rawRole.trim().toLowerCase().replaceAll(
      RegExp(r'[\s_-]+'),
      '',
    );

    switch (normalized) {
      case 'super':
      case 'superadmin':
      case 'superuser':
        return 'super';

      case 'admin':
      case 'administrator':
        return 'admin';

      case 'enduser':
      case 'user':
      case 'customer':
        return 'enduser';

      default:
        throw AuthRoleException('Unsupported account role: "$rawRole".');
    }
  }
}

class AuthRoleException implements Exception {
  const AuthRoleException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Account gate shared by the platform routers. First-run startup uses each
/// platform's own splash and onboarding screens; this checker handles sign-in
/// fallback and authenticated role resolution.
class AuthChecker extends StatefulWidget {
  const AuthChecker({super.key});

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

class _AuthCheckerState extends State<AuthChecker> {
  late final Future<bool> _onboardingComplete = _readOnboardingComplete();
  late final Future<bool> _webOnboardingComplete =
      _readWebOnboardingComplete();

  Future<bool> _readWebOnboardingComplete() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getBool(
            AuthCheckerRoutes.webOnboardingPreferenceKey,
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _readOnboardingComplete() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getBool(AuthCheckerRoutes.onboardingPreferenceKey) ??
          false;
    } catch (_) {
      // If local preferences are unavailable, default to the first-run guide.
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return _AuthCheckerMessage(
            title: 'Unable to check your session',
            message: 'Please check your connection and try again.',
            primaryLabel: 'Retry',
            onPrimary: () => setState(() {}),
          );
        }

        if (authSnapshot.connectionState == ConnectionState.waiting &&
            authSnapshot.data == null) {
          return const _AuthCheckerLoading();
        }

        final user = authSnapshot.data;
        if (user == null) {
          // Browser and native desktop authentication use the wide-screen screens
          // and do not route through the native mobile onboarding presentation.
          if (AuthCheckerRoutes.usesWebWorkspace()) {
            return FutureBuilder<bool>(
              future: _webOnboardingComplete,
              builder: (context, preferencesSnapshot) {
                if (preferencesSnapshot.connectionState !=
                    ConnectionState.done) {
                  return const _AuthCheckerLoading();
                }

                if (preferencesSnapshot.data != true) {
                  return const WebOnboardingScreen();
                }

                return const WebSignInScreen();
              },
            );
          }

          return FutureBuilder<bool>(
            future: _onboardingComplete,
            builder: (context, preferencesSnapshot) {
              if (preferencesSnapshot.connectionState != ConnectionState.done) {
                return const _AuthCheckerLoading();
              }

              if (preferencesSnapshot.data != true) {
                return const MobileOnboardingScreen();
              }

              return const MobileSignInScreen();
            },
          );
        }

        return _AuthenticatedRoleGate(user: user);
      },
    );
  }
}

class _AuthenticatedRoleGate extends StatefulWidget {
  const _AuthenticatedRoleGate({required this.user});
  final User user;

  @override
  State<_AuthenticatedRoleGate> createState() => _AuthenticatedRoleGateState();
}

class _AuthenticatedRoleGateState extends State<_AuthenticatedRoleGate> {
  late Future<String> _roleFuture;

  @override
  void initState() {
    super.initState();
    _roleFuture = AuthRoleService.roleFor(widget.user);
  }

  @override
  void didUpdateWidget(covariant _AuthenticatedRoleGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid) {
      _roleFuture = AuthRoleService.roleFor(widget.user, forceRefresh: true);
    }
  }

  void _retry() {
    setState(() {
      _roleFuture = AuthRoleService.roleFor(widget.user, forceRefresh: true);
    });
  }

  Future<void> _signOut() async {
    if (supportsNativePushNotifications) {
      try {
        await PushNotificationService.instance
            .unregisterCurrentInstallation();
      } catch (error) {
        debugPrint('Push-token cleanup skipped during sign-out: $error');
      }
    }
    await FirebaseAuth.instance.signOut();
    AuthRoleService.invalidate(widget.user.uid);
    if (!mounted) return;
    context.go(AuthCheckerRoutes.entry);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _roleFuture,
      builder: (context, roleSnapshot) {
        if (roleSnapshot.connectionState != ConnectionState.done) {
          return const _AuthCheckerLoading();
        }

        if (roleSnapshot.hasError) {
          final error = roleSnapshot.error;
          final message = error is AuthRoleException
              ? error.message
              : 'We could not load your account role. Check your connection and try again.';
          return _AuthCheckerMessage(
            title: 'Account setup needs attention',
            message: message,
            primaryLabel: 'Retry',
            onPrimary: _retry,
            secondaryLabel: 'Sign out',
            onSecondary: _signOut,
          );
        }

        final role = roleSnapshot.data!;
        final useWebRoutes = AuthCheckerRoutes.usesWebWorkspace();
        final destination = AuthCheckerRoutes.destinationForRole(
          role,
          useWebRoutes: useWebRoutes,
        );
        if (destination == null) {
          return _AuthCheckerMessage(
            title: 'Role route not configured',
            message:
                'The "$role" role has no destination registered in the app router.',
            primaryLabel: 'Retry',
            onPrimary: _retry,
            secondaryLabel: 'Sign out',
            onSecondary: _signOut,
          );
        }

        return _NavigateToRole(destination: destination);
      },
    );
  }
}

class _NavigateToRole extends StatefulWidget {
  const _NavigateToRole({required this.destination});
  final String destination;

  @override
  State<_NavigateToRole> createState() => _NavigateToRoleState();
}

class _NavigateToRoleState extends State<_NavigateToRole> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(widget.destination);
    });
  }

  @override
  void didUpdateWidget(covariant _NavigateToRole oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.destination != widget.destination) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(widget.destination);
      });
    }
  }

  @override
  Widget build(BuildContext context) => const _AuthCheckerLoading();
}

/// GoRouter redirect guard. Use as `redirect: AuthRouterGuard.redirect` and
/// pair it with [GoRouterAuthRefresh] so sign-in/sign-out events are observed.
class AuthRouterGuard {
  AuthRouterGuard._();

  static bool _authenticationFlowInProgress = false;

  /// Public auth routes remain mounted until the screen finishes creating or
  /// resolving the Firestore profile and explicitly navigates to the checker.
  static void setAuthenticationInProgress(bool value) {
    _authenticationFlowInProgress = value;
  }

  static Future<String?> redirect(
    BuildContext context,
    GoRouterState state,
  ) async {
    final path = state.uri.path;

    // Password-reset action links remain public even if another account is
    // currently signed in on this device.
    if (path == '/auth/action' || path == '/__/auth/links') return null;

    // Keep platform-specific auth URLs on their matching presentation. This
    // also makes old deep links resolve safely after the web/mobile split.
    final useWebRoutes = AuthCheckerRoutes.usesWebWorkspace();
    if (useWebRoutes) {
      if (path == AuthCheckerRoutes.onboarding) {
        return AuthCheckerRoutes.webOnboarding;
      }
      if (path == AuthCheckerRoutes.signIn) {
        return AuthCheckerRoutes.webSignIn;
      }
      if (path == AuthCheckerRoutes.signUp) {
        return AuthCheckerRoutes.webSignUp;
      }
      if (path == AuthCheckerRoutes.forgotPassword) {
        return AuthCheckerRoutes.webForgotPassword;
      }
      if (path == '/mobile-splash') {
        return AuthCheckerRoutes.webSplash;
      }
    } else {
      if (path == AuthCheckerRoutes.webSplash) {
        return '/mobile-splash';
      }
      if (path == AuthCheckerRoutes.webOnboarding) {
        return AuthCheckerRoutes.onboarding;
      }
      if (path == AuthCheckerRoutes.webSignIn) {
        return AuthCheckerRoutes.signIn;
      }
      if (path == AuthCheckerRoutes.webSignUp) {
        return AuthCheckerRoutes.signUp;
      }
      if (path == AuthCheckerRoutes.webForgotPassword) {
        return AuthCheckerRoutes.forgotPassword;
      }
    }

    if (path == '/') return AuthCheckerRoutes.entry;
    if (path == '/mobile-splash' || path == AuthCheckerRoutes.entry) {
      return null;
    }

    final user = FirebaseAuth.instance.currentUser;
    final isPublic = AuthCheckerRoutes.publicPaths.contains(path);

    if (user == null) {
      return isPublic ? null : AuthCheckerRoutes.entry;
    }

    // Wait for the auth screen to finish UID-scoped Firestore profile
    // provisioning before redirecting. Auth screens navigate to the checker
    // once both Firebase Authentication and Firestore are ready.
    if (isPublic && _authenticationFlowInProgress) return null;

    // Authenticated users entering a public page outside an active auth flow
    // should pass through the checker so their role selects the right shell.
    if (isPublic) return AuthCheckerRoutes.entry;

    try {
      final role = await AuthRoleService.roleFor(user);
      final expectedPrefix = AuthCheckerRoutes.prefixForRole(
        role,
        useWebRoutes: useWebRoutes,
      );
      if (expectedPrefix == null) return AuthCheckerRoutes.entry;

      // Support Reports exposes account and reporter information and its
      // trusted API is explicitly Super-only. Enforce the same rule in routing.
      if (path.contains('support-reports') && role != 'super') {
        return AuthCheckerRoutes.destinationForRole(
              role,
              useWebRoutes: useWebRoutes,
            ) ??
            AuthCheckerRoutes.entry;
      }

      if (path.startsWith(expectedPrefix)) return null;
      return AuthCheckerRoutes.destinationForRole(
            role,
            useWebRoutes: useWebRoutes,
          ) ??
          AuthCheckerRoutes.entry;
    } catch (_) {
      // The checker presents a recoverable message for missing/invalid roles.
      return AuthCheckerRoutes.entry;
    }
  }
}

/// Re-runs GoRouter redirects whenever Firebase authentication state changes.
class GoRouterAuthRefresh extends ChangeNotifier {
  GoRouterAuthRefresh(Stream<dynamic> stream) {
    _subscription = stream.listen((event) {
      // Refresh a user's cached role on auth events and discard cache on sign-out.
      if (event is User) {
        AuthRoleService.invalidate(event.uid);
      } else {
        AuthRoleService.clearCache();
      }
      notifyListeners();
    });
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class _AuthCheckerLoading extends StatelessWidget {
  const _AuthCheckerLoading();

  @override
  Widget build(BuildContext context) => usesDesktopExperience
      ? const WebStartupShimmer()
      : const DgStartupShimmer();
}

class _AuthCheckerMessage extends StatelessWidget {
  const _AuthCheckerMessage({
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final Future<void> Function()? onSecondary;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4F9FF),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.account_circle_outlined,
                  color: Color(0xFF0878F9),
                  size: 54,
                ),
                const Gap(16),
                DgText(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF102D50),
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Gap(10),
                DgText(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF5D7895), height: 1.5),
                ),
                const Gap(22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onPrimary,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0878F9),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: DgText(primaryLabel),
                  ),
                ),
                if (secondaryLabel != null && onSecondary != null) ...[
                  const Gap(10),
                  TextButton(
                    onPressed: () => onSecondary!(),
                    child: DgText(secondaryLabel!),
                  ),
                ],
                const Gap(8),
                TextButton(
                  onPressed: () => context.go(AuthCheckerRoutes.entry),
                  child: const DgText('Return to account check'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
