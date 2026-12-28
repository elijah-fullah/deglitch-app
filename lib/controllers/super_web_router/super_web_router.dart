import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../auth/auth_checker_logic.dart';
import '../../layout/admin_web_layout/admin_web_layout.dart';
import '../../layout/super_web_layout/super_web_layout.dart';
import '../../screens/web/admin_web_assistant/admin_web_assistant.dart';
import '../../screens/web/admin_web_dashboard/admin_web_dashboard.dart';
import '../../screens/web/admin_web_diagnostics/admin_web_diagnostics.dart';
import '../../screens/web/admin_web_history/admin_web_history.dart';
import '../../screens/web/admin_web_more/admin_web_more.dart';
import '../../screens/web/admin_web_notifications/admin_web_notifications.dart';
import '../../screens/web/admin_web_servers/admin_web_servers.dart';
import '../../screens/web/admin_web_settings/admin_web_about_deglitch.dart';
import '../../screens/web/admin_web_settings/admin_web_account_information.dart';
import '../../screens/web/admin_web_settings/admin_web_activity_preferences.dart';
import '../../screens/web/admin_web_settings/admin_web_change_password.dart';
import '../../screens/web/admin_web_settings/admin_web_help_support.dart';
import '../../screens/web/admin_web_settings/admin_web_language_settings.dart';
import '../../screens/web/admin_web_settings/admin_web_network_profiles.dart';
import '../../screens/web/admin_web_settings/admin_web_security_privacy.dart';
import '../../screens/web/admin_web_settings/admin_web_settings.dart';
import '../../screens/web/enduser_web_assistant/enduser_web_assistant.dart';
import '../../screens/web/enduser_web_dashboard/enduser_web_dashboard.dart';
import '../../screens/web/enduser_web_diagnostics/enduser_web_diagnostics.dart';
import '../../screens/web/enduser_web_history/enduser_web_history.dart';
import '../../screens/web/enduser_web_more/enduser_web_more.dart';
import '../../screens/web/enduser_web_notifications/enduser_web_notifications.dart';
import '../../screens/web/enduser_web_servers/enduser_web_servers.dart';
import '../../screens/web/enduser_web_settings/enduser_web_about_deglitch.dart';
import '../../screens/web/enduser_web_settings/enduser_web_account_information.dart';
import '../../screens/web/enduser_web_settings/enduser_web_activity_preferences.dart';
import '../../screens/web/enduser_web_settings/enduser_web_change_password.dart';
import '../../screens/web/enduser_web_settings/enduser_web_help_support.dart';
import '../../screens/web/enduser_web_settings/enduser_web_language_settings.dart';
import '../../screens/web/enduser_web_settings/enduser_web_network_profiles.dart';
import '../../screens/web/enduser_web_settings/enduser_web_security_privacy.dart';
import '../../screens/web/enduser_web_settings/enduser_web_settings.dart';
import '../../screens/web/web_auth/web_forgot_password_screen.dart';
import '../../screens/web/web_auth/web_password_reset_action_screen.dart';
import '../../screens/web/web_auth/web_sign_in_screen.dart';
import '../../screens/web/web_auth/web_sign_up_screen.dart';
import '../../screens/web/web_onboarding_screen.dart';
import '../../screens/web/web_splash_screen.dart';

// Super workspace.
import '../../screens/web/super_web_assistant/super_web_assistant.dart';
import '../../screens/web/super_web_dashboard/super_web_dashboard.dart';
import '../../screens/web/super_web_diagnostics/super_web_diagnostics.dart';
import '../../screens/web/super_web_history/super_web_history.dart';
import '../../screens/web/super_web_notifications/super_web_notifications.dart';
import '../../screens/web/super_web_servers/super_web_servers.dart';
import '../../screens/web/super_web_settings/super_web_about_deglitch.dart';
import '../../screens/web/super_web_settings/super_web_account_information.dart';
import '../../screens/web/super_web_settings/super_web_activity_preferences.dart';
import '../../screens/web/super_web_settings/super_web_change_password.dart';
import '../../screens/web/super_web_settings/super_web_help_support.dart';
import '../../screens/web/super_web_settings/super_web_language_settings.dart';
import '../../screens/web/super_web_settings/super_web_network_profiles.dart';
import '../../screens/web/super_web_settings/super_web_security_privacy.dart';
import '../../screens/web/super_web_settings/super_web_settings.dart';
import '../../screens/web/super_web_settings/super_web_support_reports.dart';

// Admin workspace.


// End User workspace.
import '../../layout/enduser_web_layout/enduser_web_layout.dart';
import '../../services/language_controller.dart';
import '../../services/dg_ui_text.dart';

Map<String, String> _webFirebaseActionParameters(Uri uri) {
  final result = <String, String>{...uri.queryParameters};

  void mergeNested(String? raw) {
    if (raw == null || raw.isEmpty) return;

    final nested = Uri.tryParse(raw);
    if (nested == null) return;

    for (final entry in nested.queryParameters.entries) {
      result.putIfAbsent(entry.key, () => entry.value);
    }

    final innerLink = nested.queryParameters['link'];
    if (innerLink != null && innerLink != raw) {
      mergeNested(innerLink);
    }
  }

  for (final key in ['link', 'deep_link_id', 'continueUrl']) {
    final nested = result[key];
    if (nested != null) {
      mergeNested(nested);
    }
  }

  return result;
}

/// Wide-screen router for browser, Windows, Linux and macOS builds.
///
/// It owns the web-style authentication routes and the Super, Admin
/// and End User workspaces.
class SuperWebNavigation {
  SuperWebNavigation(this.languageController);

  final LanguageController languageController;

  late final GoRouterAuthRefresh _authRefresh = GoRouterAuthRefresh(
    FirebaseAuth.instance.authStateChanges(),
  );

  static String get initRoute {
    // Preserve browser deep links.
    // Browser roots and native desktop launches begin with the splash screen.
    if (!kIsWeb) {
      return AuthCheckerRoutes.webSplash;
    }

    final browserUri = Uri.base;
    final browserPath = browserUri.path;

    if (browserPath.isNotEmpty && browserPath != '/') {
      final query = browserUri.hasQuery ? '?${browserUri.query}' : '';
      final fragment = browserUri.hasFragment ? '#${browserUri.fragment}' : '';

      return '$browserPath$query$fragment';
    }

    return AuthCheckerRoutes.webSplash;
  }

  // ---------------------------------------------------------------------------
  // SUPER NAVIGATORS
  // ---------------------------------------------------------------------------

  static final GlobalKey<NavigatorState> layoutKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-layout');

  static final GlobalKey<NavigatorState> overviewKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-overview');

  static final GlobalKey<NavigatorState> serversKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-servers');

  static final GlobalKey<NavigatorState> diagnosticsKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-diagnostics');

  static final GlobalKey<NavigatorState> activityPreferencesKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-activity-preferences');

  static final GlobalKey<NavigatorState> networkProfilesKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-network-profiles');

  static final GlobalKey<NavigatorState> settingsKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-settings');

  static final GlobalKey<NavigatorState> notificationsKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-notifications');

  static final GlobalKey<NavigatorState> historyKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-history');

  static final GlobalKey<NavigatorState> securityPrivacyKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-security-privacy');

  static final GlobalKey<NavigatorState> assistantKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-assistant');

  static final GlobalKey<NavigatorState> helpSupportKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-help-support');

  static final GlobalKey<NavigatorState> supportReportKey =
  GlobalKey<NavigatorState>(debugLabel: 'super-web-support-report');

  // ---------------------------------------------------------------------------
  // ADMIN NAVIGATORS
  // ---------------------------------------------------------------------------

  static final GlobalKey<NavigatorState> adminWebLayoutKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-layout');

  static final GlobalKey<NavigatorState> adminWebOverviewKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-overview');

  static final GlobalKey<NavigatorState> adminWebServersKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-servers');

  static final GlobalKey<NavigatorState> adminWebDiagnosticsKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-diagnostics');

  static final GlobalKey<NavigatorState> adminWebActivityPreferencesKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-activity-preferences');

  static final GlobalKey<NavigatorState> adminWebNetworkProfilesKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-network-profiles');

  static final GlobalKey<NavigatorState> adminWebSettingsKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-settings');

  static final GlobalKey<NavigatorState> adminWebNotificationsKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-notifications');

  static final GlobalKey<NavigatorState> adminWebHistoryKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-history');

  static final GlobalKey<NavigatorState> adminWebSecurityPrivacyKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-security-privacy');

  static final GlobalKey<NavigatorState> adminWebAssistantKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-assistant');

  static final GlobalKey<NavigatorState> adminWebHelpSupportKey =
  GlobalKey<NavigatorState>(debugLabel: 'admin-web-help-support');

  // ---------------------------------------------------------------------------
  // END USER NAVIGATORS
  // ---------------------------------------------------------------------------

  static final GlobalKey<NavigatorState> endUserWebLayoutKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-layout');

  static final GlobalKey<NavigatorState> endUserWebOverviewKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-overview');

  static final GlobalKey<NavigatorState> endUserWebServersKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-servers');

  static final GlobalKey<NavigatorState> endUserWebDiagnosticsKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-diagnostics');

  static final GlobalKey<NavigatorState> endUserWebActivityPreferencesKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-activity-preferences');

  static final GlobalKey<NavigatorState> endUserWebNetworkProfilesKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-network-profiles');

  static final GlobalKey<NavigatorState> endUserWebSettingsKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-settings');

  static final GlobalKey<NavigatorState> endUserWebNotificationsKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-notifications');

  static final GlobalKey<NavigatorState> endUserWebHistoryKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-history');

  static final GlobalKey<NavigatorState> endUserWebSecurityPrivacyKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-security-privacy');

  static final GlobalKey<NavigatorState> endUserWebAssistantKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-assistant');

  static final GlobalKey<NavigatorState> endUserWebHelpSupportKey =
  GlobalKey<NavigatorState>(debugLabel: 'enduser-web-help-support');

  // ---------------------------------------------------------------------------
  // MAIN GO ROUTER
  // ---------------------------------------------------------------------------

  late final GoRouter superWebRouter = GoRouter(
    navigatorKey: layoutKey,
    initialLocation: initRoute,
    overridePlatformDefaultLocation: kIsWeb,
    refreshListenable: _authRefresh,

    // Keep the existing authentication and role guard.
    redirect: AuthRouterGuard.redirect,

    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFFF4F9FF),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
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
                  'This web destination is unavailable',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF202F68),
                  ),
                ),
                const SizedBox(height: 8),
                DgText(
                  'Path: ${state.uri.path}\n${state.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF7185A4),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => context.go(AuthCheckerRoutes.entry),
                  child: const DgText('Return to account check'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),

    routes: [
      // -----------------------------------------------------------------------
      // AUTHENTICATION AND STARTUP
      // -----------------------------------------------------------------------

      GoRoute(
        path: '/',
        redirect: (context, state) => AuthCheckerRoutes.webSplash,
      ),

      GoRoute(
        path: AuthCheckerRoutes.entry,
        name: 'auth-checker',
        builder: (context, state) => const AuthChecker(),
      ),

      // Legacy auth aliases for wide-screen clients.
      GoRoute(
        path: '/sign-in',
        redirect: (context, state) => AuthCheckerRoutes.webSignIn,
      ),

      GoRoute(
        path: '/sign-up',
        redirect: (context, state) => AuthCheckerRoutes.webSignUp,
      ),

      GoRoute(
        path: '/forgot-password',
        redirect: (context, state) => AuthCheckerRoutes.webForgotPassword,
      ),

      GoRoute(
        path: AuthCheckerRoutes.webSplash,
        name: 'web-splash',
        builder: (context, state) => WebSplashScreen(key: state.pageKey),
      ),

      GoRoute(
        path: AuthCheckerRoutes.webOnboarding,
        name: 'web-onboarding',
        builder: (context, state) => WebOnboardingScreen(key: state.pageKey),
      ),

      GoRoute(
        path: AuthCheckerRoutes.webSignIn,
        name: 'web-sign-in',
        builder: (context, state) => WebSignInScreen(key: state.pageKey),
      ),

      GoRoute(
        path: AuthCheckerRoutes.webSignUp,
        name: 'web-sign-up',
        builder: (context, state) => WebSignUpScreen(key: state.pageKey),
      ),

      GoRoute(
        path: AuthCheckerRoutes.webForgotPassword,
        name: 'web-forgot-password',
        builder: (context, state) =>
            WebForgotPasswordScreen(key: state.pageKey),
      ),

      // Firebase action links.
      GoRoute(
        path: '/auth/action',
        name: 'firebase-auth-action',
        builder: (context, state) {
          final action = _webFirebaseActionParameters(state.uri);

          return WebPasswordResetActionScreen(
            key: state.pageKey,
            mode: action['mode'] ?? '',
            oobCode: action['oobCode'] ?? '',
          );
        },
      ),

      GoRoute(
        path: '/__/auth/links',
        name: 'firebase-hosting-auth-link',
        builder: (context, state) {
          final action = _webFirebaseActionParameters(state.uri);

          return WebPasswordResetActionScreen(
            key: state.pageKey,
            mode: action['mode'] ?? '',
            oobCode: action['oobCode'] ?? '',
          );
        },
      ),

      // -----------------------------------------------------------------------
      // SUPER WORKSPACE
      // -----------------------------------------------------------------------

      GoRoute(
        path: '/super-web',
        redirect: (context, state) => '/super-web/overview',
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return SuperWebLayout(navigationShell: navigationShell);
        },
        branches: [
          // 0. Overview.
          StatefulShellBranch(
            navigatorKey: overviewKey,
            routes: [
              GoRoute(
                path: '/super-web/overview',
                name: 'super-web-overview',
                builder: (context, state) =>
                    SuperWebDashboard(key: state.pageKey),
              ),
            ],
          ),

          // 1. Servers.
          StatefulShellBranch(
            navigatorKey: serversKey,
            routes: [
              GoRoute(
                path: '/super-web/servers',
                name: 'super-web-servers',
                builder: (context, state) =>
                    SuperWebServers(key: state.pageKey),
              ),
            ],
          ),

          // 2. Diagnostics.
          StatefulShellBranch(
            navigatorKey: diagnosticsKey,
            routes: [
              GoRoute(
                path: '/super-web/diagnostics',
                name: 'super-web-diagnostics',
                builder: (context, state) =>
                    SuperWebDiagnostics(key: state.pageKey),
              ),
            ],
          ),

          // 3. Settings.
          StatefulShellBranch(
            navigatorKey: settingsKey,
            routes: [
              GoRoute(
                path: '/super-web/settings',
                name: 'super-web-settings',
                builder: (context, state) =>
                    SuperWebSettings(key: state.pageKey),
                routes: [
                  GoRoute(
                    path: 'account-information',
                    name: 'super-web-account-information',
                    builder: (context, state) =>
                        SuperWebAccountInformation(key: state.pageKey),
                  ),
                  GoRoute(
                    path: 'language',
                    name: 'super-web-language',
                    builder: (context, state) => SuperWebLanguageSettings(
                      key: state.pageKey,
                      onSave: languageController.setLocale,
                    ),
                  ),
                  GoRoute(
                    path: 'change-password',
                    name: 'super-web-change-password',
                    builder: (context, state) =>
                    const SuperWebChangePassword(),
                  ),
                  GoRoute(
                    path: 'about',
                    name: 'super-web-about',
                    builder: (context, state) =>
                        SuperWebAboutDeGlitch(key: state.pageKey),
                  ),
                ],
              ),
            ],
          ),

          // 4. Notifications.
          StatefulShellBranch(
            navigatorKey: notificationsKey,
            routes: [
              GoRoute(
                path: '/super-web/notifications',
                name: 'super-web-notifications',
                builder: (context, state) => const SuperWebNotifications(),
              ),
            ],
          ),

          // 5. Connection history.
          StatefulShellBranch(
            navigatorKey: historyKey,
            routes: [
              GoRoute(
                path: '/super-web/history',
                name: 'super-web-history',
                builder: (context, state) =>
                    SuperWebHistory(key: state.pageKey),
              ),
            ],
          ),

          // 6. AI assistant.
          StatefulShellBranch(
            navigatorKey: assistantKey,
            routes: [
              GoRoute(
                path: '/super-web/assistant',
                name: 'super-web-assistant',
                builder: (context, state) =>
                    SuperWebAssistant(key: state.pageKey),
              ),
            ],
          ),

          // 7. Network profiles.
          StatefulShellBranch(
            navigatorKey: networkProfilesKey,
            routes: [
              GoRoute(
                path: '/super-web/network-profiles',
                name: 'super-web-network-profiles',
                builder: (context, state) =>
                    SuperWebNetworkProfiles(key: state.pageKey),
              ),
            ],
          ),

          // 8. Activity preferences.
          StatefulShellBranch(
            navigatorKey: activityPreferencesKey,
            routes: [
              GoRoute(
                path: '/super-web/activity-preferences',
                name: 'super-web-activity-preferences',
                builder: (context, state) =>
                    SuperWebActivityPreferences(key: state.pageKey),
              ),
            ],
          ),

          // 9. Security and privacy.
          StatefulShellBranch(
            navigatorKey: securityPrivacyKey,
            routes: [
              GoRoute(
                path: '/super-web/settings/security-privacy',
                name: 'super-web-security-privacy',
                builder: (context, state) =>
                    SuperWebSecurityPrivacy(key: state.pageKey),
              ),
            ],
          ),

          // 10. Help and support.
          StatefulShellBranch(
            navigatorKey: helpSupportKey,
            routes: [
              GoRoute(
                path: '/super-web/settings/help-support',
                name: 'super-web-help-support',
                builder: (context, state) =>
                    SuperWebHelpSupport(key: state.pageKey),
              ),
            ],
          ),

          // 11. Support reports: Super-only.
          StatefulShellBranch(
            navigatorKey: supportReportKey,
            routes: [
              GoRoute(
                path: '/super-web/settings/support-reports',
                name: 'super-web-support-reports',
                builder: (context, state) =>
                    SuperWebSupportReports(key: state.pageKey),
              ),
            ],
          ),
        ],
      ),

      // -----------------------------------------------------------------------
      // ADMIN WORKSPACE
      // -----------------------------------------------------------------------

      GoRoute(
        path: '/admin-web',
        redirect: (context, state) => AuthCheckerRoutes.adminWebHome,
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdminWebLayout(navigationShell: navigationShell);
        },
        branches: [
          // 0. Overview.
          StatefulShellBranch(
            navigatorKey: adminWebOverviewKey,
            routes: [
              GoRoute(
                path: '/admin-web/overview',
                name: 'admin-web-overview',
                builder: (context, state) =>
                    AdminWebDashboard(key: state.pageKey),
              ),
            ],
          ),

          // 1. Servers.
          StatefulShellBranch(
            navigatorKey: adminWebServersKey,
            routes: [
              GoRoute(
                path: '/admin-web/servers',
                name: 'admin-web-servers',
                builder: (context, state) =>
                    AdminWebServers(key: state.pageKey),
              ),
            ],
          ),

          // 2. Diagnostics.
          StatefulShellBranch(
            navigatorKey: adminWebDiagnosticsKey,
            routes: [
              GoRoute(
                path: '/admin-web/diagnostics',
                name: 'admin-web-diagnostics',
                builder: (context, state) =>
                    AdminWebDiagnostics(key: state.pageKey),
              ),
            ],
          ),

          // 3. Settings and More.
          StatefulShellBranch(
            navigatorKey: adminWebSettingsKey,
            routes: [
              GoRoute(
                path: '/admin-web/settings',
                name: 'admin-web-settings',
                builder: (context, state) =>
                    AdminWebSettings(key: state.pageKey),
                routes: [
                  GoRoute(
                    path: 'account-information',
                    name: 'admin-web-account-information',
                    builder: (context, state) =>
                        AdminWebAccountInformation(key: state.pageKey),
                  ),
                  GoRoute(
                    path: 'language',
                    name: 'admin-web-language',
                    builder: (context, state) => AdminWebLanguageSettings(
                      key: state.pageKey,
                      onSave: languageController.setLocale,
                    ),
                  ),
                  GoRoute(
                    path: 'change-password',
                    name: 'admin-web-change-password',
                    builder: (context, state) =>
                    const AdminWebChangePassword(),
                  ),
                  GoRoute(
                    path: 'about',
                    name: 'admin-web-about',
                    builder: (context, state) =>
                        AdminWebAboutDeGlitch(key: state.pageKey),
                  ),
                ],
              ),
              GoRoute(
                path: '/admin-web/more',
                name: 'admin-web-more',
                builder: (context, state) =>
                    AdminWebMore(key: state.pageKey),
              ),
            ],
          ),

          // 4. Notifications.
          StatefulShellBranch(
            navigatorKey: adminWebNotificationsKey,
            routes: [
              GoRoute(
                path: '/admin-web/notifications',
                name: 'admin-web-notifications',
                builder: (context, state) => const AdminWebNotifications(),
              ),
            ],
          ),

          // 5. Connection history.
          StatefulShellBranch(
            navigatorKey: adminWebHistoryKey,
            routes: [
              GoRoute(
                path: '/admin-web/history',
                name: 'admin-web-history',
                builder: (context, state) =>
                    AdminWebHistory(key: state.pageKey),
              ),
            ],
          ),

          // 6. AI assistant.
          StatefulShellBranch(
            navigatorKey: adminWebAssistantKey,
            routes: [
              GoRoute(
                path: '/admin-web/assistant',
                name: 'admin-web-assistant',
                builder: (context, state) =>
                    AdminWebAssistant(key: state.pageKey),
              ),
            ],
          ),

          // 7. Network profiles.
          StatefulShellBranch(
            navigatorKey: adminWebNetworkProfilesKey,
            routes: [
              GoRoute(
                path: '/admin-web/network-profiles',
                name: 'admin-web-network-profiles',
                builder: (context, state) =>
                    AdminWebNetworkProfiles(key: state.pageKey),
              ),
            ],
          ),

          // 8. Activity preferences.
          StatefulShellBranch(
            navigatorKey: adminWebActivityPreferencesKey,
            routes: [
              GoRoute(
                path: '/admin-web/activity-preferences',
                name: 'admin-web-activity-preferences',
                builder: (context, state) =>
                    AdminWebActivityPreferences(key: state.pageKey),
              ),
            ],
          ),

          // 9. Security and privacy.
          StatefulShellBranch(
            navigatorKey: adminWebSecurityPrivacyKey,
            routes: [
              GoRoute(
                path: '/admin-web/settings/security-privacy',
                name: 'admin-web-security-privacy',
                builder: (context, state) =>
                    AdminWebSecurityPrivacy(key: state.pageKey),
              ),
            ],
          ),

          // 10. Help and support.
          StatefulShellBranch(
            navigatorKey: adminWebHelpSupportKey,
            routes: [
              GoRoute(
                path: '/admin-web/settings/help-support',
                name: 'admin-web-help-support',
                builder: (context, state) =>
                    AdminWebHelpSupport(key: state.pageKey),
              ),
            ],
          ),
        ],
      ),

      // -----------------------------------------------------------------------
      // END USER WORKSPACE
      // -----------------------------------------------------------------------

      GoRoute(
        path: '/enduser-web',
        redirect: (context, state) => AuthCheckerRoutes.endUserWebHome,
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return EndUserWebLayout(navigationShell: navigationShell);
        },
        branches: [
          // 0. Overview.
          StatefulShellBranch(
            navigatorKey: endUserWebOverviewKey,
            routes: [
              GoRoute(
                path: '/enduser-web/overview',
                name: 'enduser-web-overview',
                builder: (context, state) =>
                    EndUserWebDashboard(key: state.pageKey),
              ),
            ],
          ),

          // 1. Servers.
          StatefulShellBranch(
            navigatorKey: endUserWebServersKey,
            routes: [
              GoRoute(
                path: '/enduser-web/servers',
                name: 'enduser-web-servers',
                builder: (context, state) =>
                    EndUserWebServers(key: state.pageKey),
              ),
            ],
          ),

          // 2. Diagnostics.
          StatefulShellBranch(
            navigatorKey: endUserWebDiagnosticsKey,
            routes: [
              GoRoute(
                path: '/enduser-web/diagnostics',
                name: 'enduser-web-diagnostics',
                builder: (context, state) =>
                    EndUserWebDiagnostics(key: state.pageKey),
              ),
            ],
          ),

          // 3. Settings and More.
          StatefulShellBranch(
            navigatorKey: endUserWebSettingsKey,
            routes: [
              GoRoute(
                path: '/enduser-web/settings',
                name: 'enduser-web-settings',
                builder: (context, state) =>
                    EndUserWebSettings(key: state.pageKey),
                routes: [
                  GoRoute(
                    path: 'account-information',
                    name: 'enduser-web-account-information',
                    builder: (context, state) =>
                        EndUserWebAccountInformation(key: state.pageKey),
                  ),
                  GoRoute(
                    path: 'language',
                    name: 'enduser-web-language',
                    builder: (context, state) => EndUserWebLanguageSettings(
                      key: state.pageKey,
                      onSave: languageController.setLocale,
                    ),
                  ),
                  GoRoute(
                    path: 'change-password',
                    name: 'enduser-web-change-password',
                    builder: (context, state) =>
                    const EndUserWebChangePassword(),
                  ),
                  GoRoute(
                    path: 'about',
                    name: 'enduser-web-about',
                    builder: (context, state) =>
                        EndUserWebAboutDeGlitch(key: state.pageKey),
                  ),
                ],
              ),
              GoRoute(
                path: '/enduser-web/more',
                name: 'enduser-web-more',
                builder: (context, state) =>
                    EndUserWebMore(key: state.pageKey),
              ),
            ],
          ),

          // 4. Notifications.
          StatefulShellBranch(
            navigatorKey: endUserWebNotificationsKey,
            routes: [
              GoRoute(
                path: '/enduser-web/notifications',
                name: 'enduser-web-notifications',
                builder: (context, state) => const EndUserWebNotifications(),
              ),
            ],
          ),

          // 5. Connection history.
          StatefulShellBranch(
            navigatorKey: endUserWebHistoryKey,
            routes: [
              GoRoute(
                path: '/enduser-web/history',
                name: 'enduser-web-history',
                builder: (context, state) =>
                    EndUserWebHistory(key: state.pageKey),
              ),
            ],
          ),

          // 6. AI assistant.
          StatefulShellBranch(
            navigatorKey: endUserWebAssistantKey,
            routes: [
              GoRoute(
                path: '/enduser-web/assistant',
                name: 'enduser-web-assistant',
                builder: (context, state) =>
                    EndUserWebAssistant(key: state.pageKey),
              ),
            ],
          ),

          // 7. Network profiles.
          StatefulShellBranch(
            navigatorKey: endUserWebNetworkProfilesKey,
            routes: [
              GoRoute(
                path: '/enduser-web/network-profiles',
                name: 'enduser-web-network-profiles',
                builder: (context, state) =>
                    EndUserWebNetworkProfiles(key: state.pageKey),
              ),
            ],
          ),

          // 8. Activity preferences.
          StatefulShellBranch(
            navigatorKey: endUserWebActivityPreferencesKey,
            routes: [
              GoRoute(
                path: '/enduser-web/activity-preferences',
                name: 'enduser-web-activity-preferences',
                builder: (context, state) =>
                    EndUserWebActivityPreferences(key: state.pageKey),
              ),
            ],
          ),

          // 9. Security and privacy.
          StatefulShellBranch(
            navigatorKey: endUserWebSecurityPrivacyKey,
            routes: [
              GoRoute(
                path: '/enduser-web/settings/security-privacy',
                name: 'enduser-web-security-privacy',
                builder: (context, state) =>
                    EndUserWebSecurityPrivacy(key: state.pageKey),
              ),
            ],
          ),

          // 10. Help and support.
          StatefulShellBranch(
            navigatorKey: endUserWebHelpSupportKey,
            routes: [
              GoRoute(
                path: '/enduser-web/settings/help-support',
                name: 'enduser-web-help-support',
                builder: (context, state) =>
                    EndUserWebHelpSupport(key: state.pageKey),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  void dispose() {
    superWebRouter.dispose();
    _authRefresh.dispose();
  }
}