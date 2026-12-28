import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../auth/auth_checker_logic.dart';
import '../../layout/super_mobile_layout/super_mobile_layout.dart';
import '../../layout/admin_mobile_layout/admin_mobile_layout.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_change_password/admin_mobile_change_password.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_connection_history/admin_mobile_connection_history.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_diagnostics/admin_mobile_diagnostics.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_home/admin_mobile_home.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_more/admin_mobile_more.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_profile/admin_mobile_about_deglitch.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_profile/admin_mobile_account_information.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_profile/admin_mobile_activity_preferences.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_profile/admin_mobile_help_support.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_profile/admin_mobile_language_settings.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_profile/admin_mobile_network_profiles.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_profile/admin_mobile_profile.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_profile/admin_mobile_security_privacy.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_servers/admin_mobile_servers.dart';
import '../../layout/enduser_mobile_layout/enduser_mobile_layout.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_change_password/enduser_mobile_change_password.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_connection_history/enduser_mobile_connection_history.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_diagnostics/enduser_mobile_diagnostics.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_home/enduser_mobile_home.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_more/enduser_mobile_more.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_notifications/enduser_mobile_notifications.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_about_deglitch.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_account_information.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_activity_preferences.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_help_support.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_language_settings.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_network_profiles.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_profile.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_security_privacy.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_servers/enduser_mobile_servers.dart';
import '../../screens/mobile/mobile_auth/mobile_forgot_password_screen.dart';
import '../../screens/mobile/mobile_auth/mobile_password_reset_action_screen.dart';
import '../../screens/mobile/mobile_auth/mobile_sign_in_screen.dart';
import '../../screens/mobile/mobile_auth/mobile_sign_up_screen.dart';
import '../../screens/mobile/mobile_onboarding/mobile_onboarding_screen.dart';
import '../../screens/mobile/mobile_onboarding/mobile_splash_screen.dart';
import '../../screens/mobile/super_mobile/super_mobile_change_password/super_mobile_change_password.dart';
import '../../screens/mobile/super_mobile/super_mobile_connection_history/super_mobile_connection_history.dart';
import '../../screens/mobile/super_mobile/super_mobile_diagnostics/super_mobile_diagnostics.dart';
import '../../screens/mobile/super_mobile/super_mobile_home/super_mobile_home.dart';
import '../../screens/mobile/super_mobile/super_mobile_more/super_mobile_more.dart';
import '../../screens/mobile/super_mobile/super_mobile_notifications/super_mobile_notifications.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_about_deglitch.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_account_information.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_activity_preferences.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_help_support.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_language_settings.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_network_profiles.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_profile.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_security_privacy.dart';
import '../../screens/mobile/super_mobile/super_mobile_profile/super_mobile_support_reports.dart';
import '../../screens/mobile/super_mobile/super_mobile_servers/super_mobile_servers.dart';
import '../../services/connection_history_service.dart';
import '../../services/language_controller.dart';
import '../../services/push_notification_service.dart';
import '../../services/dg_ui_text.dart';

Map<String, String> _firebaseActionParameters(Uri uri) {
  final result = <String, String>{...uri.queryParameters};

  void mergeNested(String? raw) {
    if (raw == null || raw.isEmpty) return;
    final nested = Uri.tryParse(raw);
    if (nested == null) return;
    for (final entry in nested.queryParameters.entries) {
      result.putIfAbsent(entry.key, () => entry.value);
    }
    final innerLink = nested.queryParameters['link'];
    if (innerLink != null && innerLink != raw) mergeNested(innerLink);
  }

  for (final key in ['link', 'deep_link_id', 'continueUrl']) {
    final nested = result[key];
    if (nested != null) mergeNested(nested);
  }
  return result;
}

class SuperMobileNavigation {
  SuperMobileNavigation(this.languageController);

  final LanguageController languageController;

  late final GoRouterAuthRefresh _authRefresh = GoRouterAuthRefresh(
    FirebaseAuth.instance.authStateChanges(),
  );

  static String get initRoute {
    final isMobilePlatform =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return isMobilePlatform
        ? '/mobile-splash'
        : AuthCheckerRoutes.entry;
  }


  static final GlobalKey<NavigatorState> superMobileLayoutKey =
      GlobalKey<NavigatorState>(debugLabel: 'super-mobile-layout');

  static final GlobalKey<NavigatorState> superMobileHomeKey =
      GlobalKey<NavigatorState>(debugLabel: 'super-mobile-home');

  static final GlobalKey<NavigatorState> superMobileServersKey =
      GlobalKey<NavigatorState>(debugLabel: 'super-mobile-servers');

  static final GlobalKey<NavigatorState> superMobileDiagnosticsKey =
      GlobalKey<NavigatorState>(debugLabel: 'super-mobile-diagnostics');

  static final GlobalKey<NavigatorState> superMobileProfileKey =
      GlobalKey<NavigatorState>(debugLabel: 'super-mobile-profile');

  static final GlobalKey<NavigatorState> superMobileMoreKey =
      GlobalKey<NavigatorState>(debugLabel: 'super-mobile-more');


  static final GlobalKey<NavigatorState> adminMobileLayoutKey =
      GlobalKey<NavigatorState>(debugLabel: 'admin-mobile-layout');

  static final GlobalKey<NavigatorState> adminMobileHomeKey =
      GlobalKey<NavigatorState>(debugLabel: 'admin-mobile-home');

  static final GlobalKey<NavigatorState> adminMobileServersKey =
      GlobalKey<NavigatorState>(debugLabel: 'admin-mobile-servers');

  static final GlobalKey<NavigatorState> adminMobileDiagnosticsKey =
      GlobalKey<NavigatorState>(debugLabel: 'admin-mobile-diagnostics');

  static final GlobalKey<NavigatorState> adminMobileProfileKey =
      GlobalKey<NavigatorState>(debugLabel: 'admin-mobile-profile');

  static final GlobalKey<NavigatorState> adminMobileMoreKey =
      GlobalKey<NavigatorState>(debugLabel: 'admin-mobile-more');

  static final GlobalKey<NavigatorState> endUserMobileLayoutKey =
      GlobalKey<NavigatorState>(debugLabel: 'enduser-mobile-layout');

  static final GlobalKey<NavigatorState> endUserMobileHomeKey =
      GlobalKey<NavigatorState>(debugLabel: 'enduser-mobile-home');

  static final GlobalKey<NavigatorState> endUserMobileServersKey =
      GlobalKey<NavigatorState>(debugLabel: 'enduser-mobile-servers');

  static final GlobalKey<NavigatorState> endUserMobileDiagnosticsKey =
      GlobalKey<NavigatorState>(debugLabel: 'enduser-mobile-diagnostics');

  static final GlobalKey<NavigatorState> endUserMobileProfileKey =
      GlobalKey<NavigatorState>(debugLabel: 'enduser-mobile-profile');

  static final GlobalKey<NavigatorState> endUserMobileMoreKey =
      GlobalKey<NavigatorState>(debugLabel: 'enduser-mobile-more');

  late final GoRouter superMobileRouter = GoRouter(
    navigatorKey: superMobileLayoutKey,
    initialLocation: initRoute,
    refreshListenable: _authRefresh,
    redirect: AuthRouterGuard.redirect,
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFFF4F9FF),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.route_outlined,
                size: 44,
                color: Color(0xFF0878F9),
              ),
              const SizedBox(height: 12),
              const DgText(
                'This destination is not registered yet',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              DgText(
                'Path: ${state.uri.path}\n${state.error}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  // If a role destination is missing, returning to the checker
                  // would send the same role back to the same missing route.
                  await PushNotificationService.instance
                      .unregisterCurrentInstallation();
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    context.go(AuthCheckerRoutes.entry);
                  }
                },
                child: const DgText('Sign out and restart'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(path: '/', redirect: (context, state) => AuthCheckerRoutes.entry),
      GoRoute(
        path: AuthCheckerRoutes.entry,
        name: 'auth-checker',
        builder: (context, state) => const AuthChecker(),
      ),
      // Keep the earlier auth URLs working while screen code is being migrated.
      GoRoute(
        path: '/sign-in',
        redirect: (context, state) => AuthCheckerRoutes.signIn,
      ),
      GoRoute(
        path: '/sign-up',
        redirect: (context, state) => AuthCheckerRoutes.signUp,
      ),
      GoRoute(
        path: '/forgot-password',
        redirect: (context, state) => AuthCheckerRoutes.forgotPassword,
      ),
      // Native public entry and account flows.

      GoRoute(
        path: '/mobile-splash',
        name: 'mobile-splash',
        builder: (context, state) => MobileSplashScreen(key: state.pageKey),
      ),
      GoRoute(
        path: '/mobile-onboarding',
        name: 'mobile-onboarding',
        builder: (context, state) => MobileOnboardingScreen(key: state.pageKey),
      ),
      GoRoute(
        path: '/mobile-sign-in',
        name: 'mobile-sign-in',
        builder: (context, state) => MobileSignInScreen(key: state.pageKey),
      ),
      GoRoute(
        path: '/mobile-sign-up',
        name: 'mobile-sign-up',
        builder: (context, state) => MobileSignUpScreen(key: state.pageKey),
      ),
      GoRoute(
        path: '/mobile-forgot-password',
        name: 'mobile-forgot-password',
        builder: (context, state) =>
            MobileForgotPasswordScreen(key: state.pageKey),
      ),
      GoRoute(
        path: '/auth/action',
        name: 'firebase-auth-action',
        builder: (context, state) {
          final action = _firebaseActionParameters(state.uri);
          return MobilePasswordResetActionScreen(
            key: state.pageKey,
            mode: action['mode'] ?? '',
            oobCode: action['oobCode'] ?? '',
          );
        },
      ),
      // Firebase Hosting mobile action links can arrive here when
      // ActionCodeSettings.handleCodeInApp is enabled.
      GoRoute(
        path: '/__/auth/links',
        name: 'firebase-hosting-auth-link',
        builder: (context, state) {
          final action = _firebaseActionParameters(state.uri);
          return MobilePasswordResetActionScreen(
            key: state.pageKey,
            mode: action['mode'] ?? '',
            oobCode: action['oobCode'] ?? '',
          );
        },
      ),
      // Role-specific landing routes. Detailed admin capabilities remain
      // disabled until their backend permissions and workflows are specified.

      GoRoute(
        path: '/super-mobile-notifications',
        name: 'super-mobile-notifications',
        builder: (context, state) => const SuperMobileNotifications(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return SuperMobileLayout(superMobileNavigationShell: navigationShell);
        },
        branches: [
          // 0. Home
          StatefulShellBranch(
            navigatorKey: superMobileHomeKey,
            routes: [
              GoRoute(
                path: '/super-mobile-home',
                name: 'super-mobile-home',
                builder: (context, state) {
                  return SuperMobileHome(key: state.pageKey);
                },
                routes: [
                  GoRoute(
                    path: 'super-mobile-connection-history',
                    name: 'super-mobile-connection-history',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileConnectionHistory(
                          key: state.pageKey,
                          onClearHistory:
                              ConnectionHistoryService.instance.clear,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 1. Servers
          StatefulShellBranch(
            navigatorKey: superMobileServersKey,
            routes: [
              GoRoute(
                path: '/super-mobile-servers',
                name: 'super-mobile-servers',
                builder: (context, state) {
                  return SuperMobileServers(key: state.pageKey);
                },
              ),
            ],
          ),

          // 2. Diagnostics
          StatefulShellBranch(
            navigatorKey: superMobileDiagnosticsKey,
            routes: [
              GoRoute(
                path: '/super-mobile-diagnostics',
                name: 'super-mobile-diagnostics',
                builder: (context, state) {
                  return SuperMobileDiagnostics(key: state.pageKey);
                },
              ),
            ],
          ),

          // 3. Profile
          StatefulShellBranch(
            navigatorKey: superMobileProfileKey,
            routes: [
              GoRoute(
                path: '/super-mobile-profile',
                name: 'super-mobile-profile',
                builder: (context, state) {
                  return SuperMobileProfile(
                    key: state.pageKey,
                    onLocaleChanged: languageController.setLocale,
                  );
                },
                routes: [
                  GoRoute(
                    path: 'super-mobile-account-information',
                    name: 'super-mobile-account-information',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileAccountInformation(
                          key: state.pageKey,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'super-mobile-activity-preferences',
                    name: 'super-mobile-activity-preferences',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileActivityPreferences(
                          key: state.pageKey,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'super-mobile-network-profiles',
                    name: 'super-mobile-network-profiles',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileNetworkProfiles(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'super-mobile-security-privacy',
                    name: 'super-mobile-security-privacy',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileSecurityPrivacy(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'super-mobile-help-support',
                    name: 'super-mobile-help-support',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileHelpSupport(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'super-mobile-support-reports',
                    name: 'super-mobile-support-reports',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileSupportReports(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'super-mobile-language',
                    name: 'super-mobile-language',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileLanguageSettings(
                          key: state.pageKey,
                          onSave: languageController.setLocale,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) =>
                                SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(-1, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'super-mobile-change-password',
                    name: 'super-mobile-change-password',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: const SuperMobileChangePassword(),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) =>
                                SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(-1, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'super-mobile-about-deglitch',
                    name: 'super-mobile-about-deglitch',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: SuperMobileAboutDeGlitch(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 4. More
          StatefulShellBranch(
            navigatorKey: superMobileMoreKey,
            routes: [
              GoRoute(
                path: '/super-mobile-more',
                name: 'super-mobile-more',
                builder: (context, state) {
                  return SuperMobileMore(key: state.pageKey);
                },
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/admin-mobile',
        redirect: (context, state) => '/admin-mobile-home',
      ),
      GoRoute(
        path: '/admin-mobile-notifications',
        name: 'admin-mobile-notifications',
        builder: (context, state) => const EndUserMobileNotifications(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdminMobileLayout(adminMobileNavigationShell: navigationShell);
        },
        branches: [
          // 0. Home
          StatefulShellBranch(
            navigatorKey: adminMobileHomeKey,
            routes: [
              GoRoute(
                path: '/admin-mobile-home',
                name: 'admin-mobile-home',
                builder: (context, state) {
                  return AdminMobileHome(key: state.pageKey);
                },
                routes: [
                  GoRoute(
                    path: 'admin-mobile-connection-history',
                    name: 'admin-mobile-connection-history',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: AdminMobileConnectionHistory(
                          key: state.pageKey,
                          onClearHistory:
                              ConnectionHistoryService.instance.clear,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 1. Servers
          StatefulShellBranch(
            navigatorKey: adminMobileServersKey,
            routes: [
              GoRoute(
                path: '/admin-mobile-servers',
                name: 'admin-mobile-servers',
                builder: (context, state) {
                  return AdminMobileServers(key: state.pageKey);
                },
              ),
            ],
          ),

          // 2. Diagnostics
          StatefulShellBranch(
            navigatorKey: adminMobileDiagnosticsKey,
            routes: [
              GoRoute(
                path: '/admin-mobile-diagnostics',
                name: 'admin-mobile-diagnostics',
                builder: (context, state) {
                  return AdminMobileDiagnostics(key: state.pageKey);
                },
              ),
            ],
          ),

          // 3. Profile
          StatefulShellBranch(
            navigatorKey: adminMobileProfileKey,
            routes: [
              GoRoute(
                path: '/admin-mobile-profile',
                name: 'admin-mobile-profile',
                builder: (context, state) {
                  return AdminMobileProfile(
                    key: state.pageKey,
                    onLocaleChanged: languageController.setLocale,
                  );
                },
                routes: [
                  GoRoute(
                    path: 'admin-mobile-account-information',
                    name: 'admin-mobile-account-information',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: AdminMobileAccountInformation(
                          key: state.pageKey,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'admin-mobile-activity-preferences',
                    name: 'admin-mobile-activity-preferences',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: AdminMobileActivityPreferences(
                          key: state.pageKey,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'admin-mobile-network-profiles',
                    name: 'admin-mobile-network-profiles',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: AdminMobileNetworkProfiles(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'admin-mobile-security-privacy',
                    name: 'admin-mobile-security-privacy',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: AdminMobileSecurityPrivacy(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'admin-mobile-help-support',
                    name: 'admin-mobile-help-support',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: AdminMobileHelpSupport(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                                    GoRoute(
                    path: 'admin-mobile-language',
                    name: 'admin-mobile-language',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: AdminMobileLanguageSettings(
                          key: state.pageKey,
                          onSave: languageController.setLocale,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) =>
                                SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(-1, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'admin-mobile-change-password',
                    name: 'admin-mobile-change-password',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: const AdminMobileChangePassword(),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) =>
                                SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(-1, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'admin-mobile-about-deglitch',
                    name: 'admin-mobile-about-deglitch',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: AdminMobileAboutDeGlitch(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 4. More
          StatefulShellBranch(
            navigatorKey: adminMobileMoreKey,
            routes: [
              GoRoute(
                path: '/admin-mobile-more',
                name: 'admin-mobile-more',
                builder: (context, state) {
                  return AdminMobileMore(key: state.pageKey);
                },
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/enduser-mobile',
        redirect: (context, state) => '/enduser-mobile-home',
      ),
      GoRoute(
        path: '/enduser-mobile-notifications',
        name: 'enduser-mobile-notifications',
        builder: (context, state) => const EndUserMobileNotifications(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return EndUserMobileLayout(endUserMobileNavigationShell: navigationShell);
        },
        branches: [
          // 0. Home
          StatefulShellBranch(
            navigatorKey: endUserMobileHomeKey,
            routes: [
              GoRoute(
                path: '/enduser-mobile-home',
                name: 'enduser-mobile-home',
                builder: (context, state) {
                  return EndUserMobileHome(key: state.pageKey);
                },
                routes: [
                  GoRoute(
                    path: 'enduser-mobile-connection-history',
                    name: 'enduser-mobile-connection-history',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: EndUserMobileConnectionHistory(
                          key: state.pageKey,
                          onClearHistory:
                              ConnectionHistoryService.instance.clear,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 1. Servers
          StatefulShellBranch(
            navigatorKey: endUserMobileServersKey,
            routes: [
              GoRoute(
                path: '/enduser-mobile-servers',
                name: 'enduser-mobile-servers',
                builder: (context, state) {
                  return EndUserMobileServers(key: state.pageKey);
                },
              ),
            ],
          ),

          // 2. Diagnostics
          StatefulShellBranch(
            navigatorKey: endUserMobileDiagnosticsKey,
            routes: [
              GoRoute(
                path: '/enduser-mobile-diagnostics',
                name: 'enduser-mobile-diagnostics',
                builder: (context, state) {
                  return EndUserMobileDiagnostics(key: state.pageKey);
                },
              ),
            ],
          ),

          // 3. Profile
          StatefulShellBranch(
            navigatorKey: endUserMobileProfileKey,
            routes: [
              GoRoute(
                path: '/enduser-mobile-profile',
                name: 'enduser-mobile-profile',
                builder: (context, state) {
                  return EndUserMobileProfile(
                    key: state.pageKey,
                    onLocaleChanged: languageController.setLocale,
                  );
                },
                routes: [
                  GoRoute(
                    path: 'enduser-mobile-account-information',
                    name: 'enduser-mobile-account-information',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: EndUserMobileAccountInformation(
                          key: state.pageKey,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'enduser-mobile-activity-preferences',
                    name: 'enduser-mobile-activity-preferences',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: EndUserMobileActivityPreferences(
                          key: state.pageKey,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'enduser-mobile-network-profiles',
                    name: 'enduser-mobile-network-profiles',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: EndUserMobileNetworkProfiles(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'enduser-mobile-security-privacy',
                    name: 'enduser-mobile-security-privacy',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: EndUserMobileSecurityPrivacy(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'enduser-mobile-help-support',
                    name: 'enduser-mobile-help-support',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: EndUserMobileHelpSupport(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                                    GoRoute(
                    path: 'enduser-mobile-language',
                    name: 'enduser-mobile-language',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: EndUserMobileLanguageSettings(
                          key: state.pageKey,
                          onSave: languageController.setLocale,
                        ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) =>
                                SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(-1, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'enduser-mobile-change-password',
                    name: 'enduser-mobile-change-password',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: const EndUserMobileChangePassword(),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) =>
                                SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(-1, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'enduser-mobile-about-deglitch',
                    name: 'enduser-mobile-about-deglitch',
                    pageBuilder: (context, state) {
                      return CustomTransitionPage<void>(
                        key: state.pageKey,
                        child: EndUserMobileAboutDeGlitch(key: state.pageKey),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(-1, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              );
                            },
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // 4. More
          StatefulShellBranch(
            navigatorKey: endUserMobileMoreKey,
            routes: [
              GoRoute(
                path: '/enduser-mobile-more',
                name: 'enduser-mobile-more',
                builder: (context, state) {
                  return EndUserMobileMore(key: state.pageKey);
                },
              ),
            ],
          ),
        ],
      ),

    ],
  );

  /// Release the router and Firebase auth-refresh subscription.
  void dispose() {
    superMobileRouter.dispose();
    _authRefresh.dispose();
  }
}
