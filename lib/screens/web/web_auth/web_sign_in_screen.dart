import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/auth_profile_service.dart';
import '../../../services/auth_provider_service.dart';
import '../../../auth/auth_checker_logic.dart';
import '../../../widgets/deglitch_brand.dart';
import 'web_auth_controls.dart';
import 'web_auth_components.dart';
import '../../../services/auth_copy.dart';
import '../../../config/google_desktop_oauth.dart';

class WebSignInScreen extends StatefulWidget {
  const WebSignInScreen({super.key});
  @override
  State<WebSignInScreen> createState() => _WebSignInScreenState();
}

class _WebSignInScreenState extends State<WebSignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showPassword = false;
  bool _rememberEmail = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _restoreRememberedEmail();
  }

  Future<void> _restoreRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final remembered = prefs.getString('deglitch_remembered_email');
    if (!mounted || remembered == null || remembered.isEmpty) return;
    setState(() {
      _emailController.text = remembered;
      _rememberEmail = true;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return authText(context, 'enterEmail');
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email))
      return authText(context, 'invalidEmail');
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate() || _loading) return;
    setState(() => _loading = true);
    AuthRouterGuard.setAuthenticationInProgress(true);
    try {
      final result = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (result.user != null) {
        await AuthProfileService.instance.ensureProfile(result.user!);
      }
      final prefs = await SharedPreferences.getInstance();
      if (_rememberEmail) {
        await prefs.setString(
          'deglitch_remembered_email',
          _emailController.text.trim(),
        );
      } else {
        await prefs.remove('deglitch_remembered_email');
      }
      if (!mounted) return;
      context.go(AuthCheckerRoutes.entry);
    } on FirebaseAuthException catch (error) {
      if (mounted) showAuthMessage(context, authErrorText(context, error.code));
    } catch (_) {
      if (mounted)
        showAuthMessage(context, authText(context, 'genericAuthError'));
    } finally {
      AuthRouterGuard.setAuthenticationInProgress(false);
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() => _signInWithSocial(() {
    if (AuthProviderService.opensSystemBrowser &&
        GoogleDesktopOAuth.isConfigured) {
      showAuthMessage(context, authText(context, 'finishInBrowser'));
    }
    return AuthProviderService.signInWithGoogle();
  });

  Future<void> _signInWithApple() =>
      _signInWithSocial(AuthProviderService.signInWithApple);

  Future<bool> _confirmSocialTerms() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const DgText(
          'Continue with your account?',
          style: TextStyle(color: deglitchNavy, fontWeight: FontWeight.w800),
        ),
        content: const DgText(
          'By continuing, you agree to the DēGlitch Terms of Service and Privacy Policy.',
          style: TextStyle(color: Color(0xFF6986A7), height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const DgText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const DgText('Agree and continue'),
          ),
        ],
      ),
    );
    return accepted == true;
  }

  Future<void> _signInWithSocial(
    Future<UserCredential> Function() signIn,
  ) async {
    if (_loading) return;
    setState(() => _loading = true);
    AuthRouterGuard.setAuthenticationInProgress(true);
    try {
      final result = await signIn();
      final user = result.user;
      if (user == null) throw StateError('The provider returned no user.');
      final termsAlreadyAccepted = await AuthProfileService.instance
          .hasAcceptedTerms(user);
      if (!termsAlreadyAccepted) {
        final accepted = await _confirmSocialTerms();
        if (!mounted) return;
        if (!accepted) {
          // Keep the provider identity intact, but do not create a DēGlitch
          // profile or enter the workspace until the user accepts the terms.
          await FirebaseAuth.instance.signOut();
          return;
        }
      }
      await AuthProfileService.instance.ensureProfile(
        user,
        acceptedTerms: termsAlreadyAccepted ? null : true,
      );
      AuthRoleService.invalidate(user.uid);
      if (mounted) context.go(AuthCheckerRoutes.entry);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      if (error.code == 'popup-closed-by-user' ||
          error.code == 'user-cancelled' ||
          error.code == 'web-context-cancelled' ||
          error.code == 'cancelled-popup-request' ||
          error.code == 'canceled') {
        return;
      }
      showAuthMessage(context, authErrorText(context, error.code));
    } catch (error) {
      debugPrint('SOCIAL SIGN-IN ERROR: $error');
      if (mounted) {
        showAuthMessage(context, authText(context, 'genericAuthError'));
      }
    } finally {
      AuthRouterGuard.setAuthenticationInProgress(false);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => WebAuthShell(
    child: Form(
      key: _formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WebAuthBrandHeader(),
          const Gap(24),
          AuthTitle(
            title: authText(context, 'welcomeBack'),
            subtitle: authText(context, 'loginSubtitle'),
          ),
          const Gap(27),
          AuthTextField(
            controller: _emailController,
            hint: authText(context, 'email'),
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email, AutofillHints.username],
            validator: _validateEmail,
          ),
          const Gap(13),
          AuthTextField(
            controller: _passwordController,
            hint: authText(context, 'password'),
            icon: Icons.lock_outline_rounded,
            obscureText: !_showPassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            validator: (value) => (value == null || value.isEmpty)
                ? authText(context, 'enterPassword')
                : null,
            suffixIcon: IconButton(
              tooltip: DgUiText.translate(
                context,
                _showPassword ? 'Hide password' : 'Show password',
              ),
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(
                _showPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFF6C8EAF),
                size: 19,
              ),
            ),
          ),
          const Gap(7),
          Row(
            children: [
              SizedBox(
                height: 38,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _rememberEmail,
                      onChanged: (value) =>
                          setState(() => _rememberEmail = value ?? false),
                      activeColor: deglitchBlue,
                      checkColor: Colors.white,
                      fillColor: WidgetStateProperty.resolveWith<Color?>(
                        (states) => states.contains(WidgetState.selected)
                            ? deglitchBlue
                            : Colors.white,
                      ),
                      side: const BorderSide(
                        color: Color(0xFFB8DDF7),
                        width: 1.2,
                      ),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    DgText(
                      authText(context, 'rememberMe'),
                      style: const TextStyle(
                        color: Color(0xFF6986A7),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.go('/web-forgot-password'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: DgText(
                  authText(context, 'forgotPassword'),
                  style: const TextStyle(
                    color: deglitchBlue,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const Gap(8),
          AuthPrimaryButton(
            label: authText(context, _loading ? 'signingIn' : 'signIn'),
            onPressed: _submit,
            loading: _loading,
          ),
          const Gap(24),
          AuthSocialButtons(
            onGooglePressed: _signInWithGoogle,
            onApplePressed: _signInWithApple,
            showGoogle: AuthProviderService.googleSignInEnabled,
            showApple: true,
            enabled: !_loading,
          ),
          const Gap(18),
          AuthFooterLink(
            lead: authText(context, 'noAccount'),
            action: authText(context, 'createAccount'),
            onTap: () => context.go('/web-sign-up'),
          ),
        ],
      ),
    ),
  );
}
