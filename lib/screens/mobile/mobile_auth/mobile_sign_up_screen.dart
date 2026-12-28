import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import '../../../auth/auth_checker_logic.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/auth_profile_service.dart';
import '../../../services/auth_provider_service.dart';
import '../../../services/country_names.dart';
import '../../../services/password_strength_service.dart';
import '../../../widgets/deglitch_brand.dart';
import 'auth_components.dart';
import '../../../services/auth_copy.dart';
import '../../../services/email_signup_otp_service.dart';
import 'mobile_email_otp_verification_screen.dart';

class MobileSignUpScreen extends StatefulWidget {
  const MobileSignUpScreen({super.key});

  @override
  State<MobileSignUpScreen> createState() => _MobileSignUpScreenState();
}

class _MobileSignUpScreenState extends State<MobileSignUpScreen> {
  final _formKey = GlobalKey<FormState>();

  // Personal information
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _regionController = TextEditingController();

  // Authentication
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  // Location
  String? _selectedCountry;
  String? _selectedCountryCode;
  String? _normalizedPhoneNumber;
  bool _isPhoneValid = false;
  static const String _defaultPhoneCountryIso = 'CN';

  // UI states
  bool _showPassword = false;
  bool _showConfirm = false;
  bool _acceptedTerms = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedCountryCode = _defaultPhoneCountryIso;
    _selectedCountry = countryNameForIsoCode(_defaultPhoneCountryIso);
    _passwordController.addListener(_onPasswordFieldsChanged);
    _confirmController.addListener(_onPasswordFieldsChanged);
  }

  void _onPasswordFieldsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordFieldsChanged);
    _confirmController.removeListener(_onPasswordFieldsChanged);
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _regionController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();

    super.dispose();
  }

  // ---------------------------------------------------------
  // VALIDATION
  // ---------------------------------------------------------

  String? _validateFirstName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return authText(context, 'enterName');
    }
    return null;
  }

  String? _validateLastName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return authText(context, 'enterName');
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return authText(context, 'enterEmail');
    }

    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return authText(context, 'invalidEmail');
    }

    return null;
  }

  String? _validatePhone(String? value) {
    // A phone number is optional now that signup verification is email-based.
    // When one is supplied, still validate its international E.164 value.
    if (value == null || value.trim().isEmpty) return null;

    final e164 = _normalizedPhoneNumber ?? '';
    if (!_isPhoneValid || !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(e164)) {
      return DgUiText.translate(context, 'Enter a valid phone number for the selected country.');
    }
    return null;
  }

  DgPasswordStrength get _passwordStrength =>
      DgPasswordStrength.evaluate(_passwordController.text);

  String? _validatePassword(String? value) {
    final password = value ?? '';
    final strength = DgPasswordStrength.evaluate(password);
    if (password.isEmpty) return authText(context, 'enterPassword');
    if (!strength.hasMinLength) return DgUiText.translate(context, 'Use at least 12 characters.');
    if (!strength.hasUppercase) return DgUiText.translate(context, 'Include at least one uppercase letter.');
    if (!strength.hasLowercase) return DgUiText.translate(context, 'Include at least one lowercase letter.');
    if (!strength.hasNumber) return DgUiText.translate(context, 'Include at least one number.');
    if (!strength.hasSpecialCharacter) {
      return DgUiText.translate(context, 'Include at least one special character.');
    }
    return null;
  }

  bool get _hasMinLength => _passwordStrength.hasMinLength;
  bool get _hasUpper => _passwordStrength.hasUppercase;
  bool get _hasLower => _passwordStrength.hasLowercase;
  bool get _hasNumber => _passwordStrength.hasNumber;
  bool get _hasSpecial => _passwordStrength.hasSpecialCharacter;
  int get _passwordStrengthScore => _passwordStrength.score;

  String? _validateConfirm(String? value) {
    if (value == null || value.isEmpty) {
      return authText(context, 'enterPassword');
    }

    if (value != _passwordController.text) {
      return authText(context, 'passwordsDoNotMatch');
    }

    return null;
  }

  // ---------------------------------------------------------
  // INTERNATIONAL PHONE AND COUNTRY SELECTION
  // ---------------------------------------------------------

  void _handlePhoneNumberChanged(PhoneNumber number) {
    final iso = number.isoCode?.trim().toUpperCase();
    final phone = number.phoneNumber?.trim();
    final normalized = phone?.replaceAll(RegExp(r'[\s()-]'), '');
    if (!mounted) return;
    setState(() {
      if (iso != null && iso.isNotEmpty) {
        _selectedCountryCode = iso;
        _selectedCountry = countryNameForIsoCode(iso) ?? iso;
      }
      _normalizedPhoneNumber = normalized;
    });
  }

  Widget _buildInternationalPhoneInput() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: Color(0xFFDCEEFF), width: 1.2),
    );
    return InternationalPhoneNumberInput(
      initialValue: PhoneNumber(isoCode: _defaultPhoneCountryIso),
      textFieldController: _phoneController,
      onInputChanged: _handlePhoneNumberChanged,
      onInputValidated: (valid) {
        if (mounted && _isPhoneValid != valid) {
          setState(() => _isPhoneValid = valid);
        }
      },
      selectorConfig: SelectorConfig(
        selectorType: PhoneInputSelectorType.BOTTOM_SHEET,
        showFlags: true,
        useEmoji: true,
        setSelectorButtonAsPrefixIcon: true,
        useBottomSheetSafeArea: true,
      ),
      countrySelectorScrollControlled: true,
      locale: Localizations.localeOf(context).languageCode,
      formatInput: true,
      autoValidateMode: AutovalidateMode.onUserInteraction,
      keyboardType: TextInputType.number,
      keyboardAction: TextInputAction.next,
      textStyle: const TextStyle(
        color: Color(0xFF183A66),
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      selectorTextStyle: const TextStyle(
        color: Color(0xFF3679B9),
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
      inputDecoration: InputDecoration(
        hintText: DgUiText.translate(context, 'Phone number'),
        hintStyle: const TextStyle(color: Color(0xFF85A1BF), fontSize: 13),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.9),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 17,
          horizontal: 15,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: deglitchBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE56A78)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE56A78), width: 1.3),
        ),
      ),
      validator: _validatePhone,
      errorMessage: 'Invalid phone number',
      maxLength: 20,
    );
  }

  Widget _passwordCriterion(String label, bool satisfied) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        satisfied ? Icons.check_circle_rounded : Icons.circle_outlined,
        size: 13,
        color: satisfied ? const Color(0xFF10A879) : const Color(0xFF9AB0C7),
      ),
      const Gap(4),
      DgText(
        label,
        style: TextStyle(
          color: satisfied ? const Color(0xFF267A66) : const Color(0xFF7193B7),
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );

  Widget _buildPasswordStrength() {
    final score = _passwordStrengthScore;
    final hasPassword = _passwordController.text.isNotEmpty;
    final label = !hasPassword
        ? 'Start typing to check password strength'
        : score <= 2
        ? 'Weak password'
        : score <= 4
        ? 'Getting stronger'
        : 'Strong password';
    final color = score <= 2
        ? const Color(0xFFE45C66)
        : score <= 4
        ? const Color(0xFFE9A23B)
        : const Color(0xFF10A879);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DgText(
            'Password strength',
            style: TextStyle(
              color: Color(0xFF12447F),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Gap(4),
          DgText(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Gap(8),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: score / 5,
              minHeight: 6,
              backgroundColor: const Color(0xFFE9F1F9),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const Gap(10),
          Wrap(
            spacing: 12,
            runSpacing: 7,
            children: [
              _passwordCriterion('12+ characters', _hasMinLength),
              _passwordCriterion('Uppercase', _hasUpper),
              _passwordCriterion('Lowercase', _hasLower),
              _passwordCriterion('Number', _hasNumber),
              _passwordCriterion('Special character', _hasSpecial),
              _passwordCriterion(
                'Passwords match',
                _confirmController.text.isNotEmpty &&
                    _confirmController.text == _passwordController.text,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // REGISTRATION
  // ---------------------------------------------------------

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_loading) return;

    final emailError = _validateEmail(_emailController.text);
    if (emailError != null) {
      showAuthMessage(context, emailError);
      return;
    }

    // Validate the complete registration form before requesting an email OTP.
    if (!_formKey.currentState!.validate()) return;

    if (!_acceptedTerms) {
      showAuthMessage(context, authText(context, 'mustAcceptTerms'));
      return;
    }

    setState(() => _loading = true);
    AuthRouterGuard.setAuthenticationInProgress(true);

    try {
      final normalizedEmail = _emailController.text.trim().toLowerCase();
      _emailController.text = normalizedEmail;
      final fullName =
          '${_firstNameController.text.trim()} '
          '${_lastNameController.text.trim()}';

      // The trusted sendSignupEmailOtp endpoint checks email availability,
      // rate-limits requests and sends the branded six-digit email code.
      // There is no separate preflight call and no SMS request in this flow.
      final customToken = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => MobileEmailOtpVerificationScreen(
            email: normalizedEmail,
            displayName: fullName.trim(),
          ),
        ),
      );
      if (!mounted || customToken == null || customToken.isEmpty) return;

      // The Admin backend creates the pending Firebase UID only after the OTP
      // is verified. Sign in with that custom token before linking a password.
      final customCredential = await FirebaseAuth.instance
          .signInWithCustomToken(customToken);
      var signupUser = customCredential.user;
      if (signupUser == null) {
        throw StateError('Email verification returned no Firebase user.');
      }

      final hasPasswordProvider = signupUser.providerData.any(
        (provider) => provider.providerId == 'password',
      );
      final emailCredential = EmailAuthProvider.credential(
        email: normalizedEmail,
        password: _passwordController.text,
      );

      if (hasPasswordProvider) {
        // The backend may resume an earlier interrupted, unverified
        // email/password registration. In that case the password provider is
        // already linked, so update the password on this freshly signed-in UID.
        await signupUser.updatePassword(_passwordController.text);
      } else {
        final linked = await signupUser.linkWithCredential(emailCredential);
        signupUser = linked.user ?? signupUser;
      }

      await signupUser.updateDisplayName(fullName.trim());

      // The backend verifies that the password provider is linked, marks the
      // account emailVerified=true, and clears the pending signup record.
      await EmailSignupOtpService.instance.completeSignupVerification();
      await signupUser.reload();

      final verifiedUser = FirebaseAuth.instance.currentUser;
      if (verifiedUser == null || !verifiedUser.emailVerified) {
        throw StateError(
          'Firebase did not confirm the completed email verification.',
        );
      }

      // Keep the existing DēGlitch profile schema and country/profile fields.
      // The phone number is a profile value only in this flow; it is not
      // verified through SMS and must not be marked phoneVerified.
      await AuthProfileService.instance.ensureProfile(
        verifiedUser,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        phone: _normalizedPhoneNumber,
        country: _selectedCountry,
        countryCode: _selectedCountryCode,
        region: _regionController.text.trim(),
        phoneVerified: false,
        acceptedTerms: true,
        acceptedPhoneVerification: false,
      );
      AuthRoleService.invalidate(verifiedUser.uid);

      if (!mounted) return;

      showAuthMessage(context, authText(context, 'accountCreated'));
      context.go(AuthCheckerRoutes.entry);
    } on EmailSignupOtpException catch (error) {
      debugPrint('EMAIL OTP SIGN-UP ERROR: ${error.message}');
      if (mounted) showAuthMessage(context, error.message);
    } on FirebaseAuthException catch (error) {
      debugPrint('AUTH ERROR: ${error.code}');
      debugPrint('AUTH MESSAGE: ${error.message}');

      if (!mounted) return;
      final details = (error.message ?? '').toLowerCase();

      if (details.contains('trust anchor') ||
          details.contains('certpathvalidatorexception')) {
        showAuthMessage(
          context,
          'Unable to establish a secure connection to Firebase. '
          'Please check your internet connection, device date and time, '
          'and try again.',
        );
      } else {
        showAuthMessage(context, authErrorText(context, error.code));
      }
    } on FirebaseException catch (error) {
      debugPrint('FIREBASE ERROR: ${error.code} - ${error.message}');
      if (mounted) {
        showAuthMessage(
          context,
          'Database error: ${error.message ?? error.code}',
        );
      }
    } catch (error, stackTrace) {
      debugPrint('REGISTRATION ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        showAuthMessage(context, authText(context, 'genericAuthError'));
      }
    } finally {
      AuthRouterGuard.setAuthenticationInProgress(false);
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() =>
      _signInWithSocial(AuthProviderService.signInWithGoogle);

  Future<void> _signInWithApple() =>
      _signInWithSocial(AuthProviderService.signInWithApple);

  Future<void> _signInWithSocial(
    Future<UserCredential> Function() signIn,
  ) async {
    if (_loading) return;
    if (!_acceptedTerms) {
      showAuthMessage(context, authText(context, 'mustAcceptTerms'));
      return;
    }

    setState(() => _loading = true);
    AuthRouterGuard.setAuthenticationInProgress(true);
    try {
      final result = await signIn();
      final user = result.user;
      if (user == null) throw StateError('The provider returned no user.');

      // A social provider can return an existing Firebase identity from the
      // sign-up screen. Do not treat that as a new registration or touch its
      // existing DēGlitch profile here; ask the user to use Sign In instead.
      if (result.additionalUserInfo?.isNewUser == false) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          showAuthMessage(context, authText(context, 'emailInUse'));
        }
        return;
      }

      await AuthProfileService.instance.ensureProfile(
        user,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        acceptedTerms: true,
        country: _selectedCountry,
        countryCode: _selectedCountryCode,
        region: _regionController.text.trim(),
      );
      AuthRoleService.invalidate(user.uid);
      if (!mounted) return;
      context.go(AuthCheckerRoutes.entry);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      if (error.code == 'popup-closed-by-user' ||
          error.code == 'web-context-cancelled' ||
          error.code == 'cancelled-popup-request' ||
          error.code == 'canceled') {
        return;
      }
      showAuthMessage(context, authErrorText(context, error.code));
    } catch (error) {
      debugPrint('SOCIAL SIGN-UP ERROR: $error');
      if (mounted) {
        showAuthMessage(context, authText(context, 'genericAuthError'));
      }
    } finally {
      AuthRouterGuard.setAuthenticationInProgress(false);
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------------------------------------------------------
  // SIGN-UP SCREEN
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthBrandHeader(),

            const Gap(20),

            AuthTitle(title: authText(context, 'createAccount')),

            const Gap(21),

            // FIRST NAME
            AuthTextField(
              controller: _firstNameController,
              hint: 'First name',
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.givenName],
              validator: _validateFirstName,
            ),

            const Gap(11),

            // LAST NAME
            AuthTextField(
              controller: _lastNameController,
              hint: 'Last name',
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.familyName],
              validator: _validateLastName,
            ),

            const Gap(11),

            // EMAIL
            AuthTextField(
              controller: _emailController,
              hint: authText(context, 'email'),
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: _validateEmail,
            ),

            const Gap(11),

            // PHONE + COUNTRY. The integrated country selector keeps the
            // ISO country, calling code and E.164 phone number synchronized.
            _buildInternationalPhoneInput(),

            const Gap(11),

            // REGION (OPTIONAL)
            AuthTextField(
              controller: _regionController,
              hint: 'State / Province / Region (Optional)',
              icon: Icons.location_on_outlined,
              textInputAction: TextInputAction.next,
            ),

            const Gap(11),

            // PASSWORD
            AuthTextField(
              controller: _passwordController,
              hint: authText(context, 'password'),
              icon: Icons.lock_outline_rounded,
              obscureText: !_showPassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: _validatePassword,
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _showPassword = !_showPassword;
                  });
                },
                icon: Icon(
                  _showPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: const Color(0xFF6C8EAF),
                  size: 19,
                ),
              ),
            ),

            const Gap(11),

            // CONFIRM PASSWORD
            AuthTextField(
              controller: _confirmController,
              hint: authText(context, 'confirmPassword'),
              icon: Icons.lock_outline_rounded,
              obscureText: !_showConfirm,
              textInputAction: TextInputAction.done,
              validator: _validateConfirm,
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _showConfirm = !_showConfirm;
                  });
                },
                icon: Icon(
                  _showConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: const Color(0xFF6C8EAF),
                  size: 19,
                ),
              ),
            ),

            const Gap(10),

            // Same five-rule strength policy used by Change Password.
            _buildPasswordStrength(),

            const Gap(9),

            // TERMS AND CONDITIONS
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 32,
                  height: 35,
                  child: Checkbox(
                    value: _acceptedTerms,
                    onChanged: _loading
                        ? null
                        : (value) {
                            setState(() {
                              _acceptedTerms = value ?? false;
                            });
                          },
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
                ),

                const Gap(6),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DgText(
                      authText(context, 'agreeTerms'),
                      style: const TextStyle(
                        color: Color(0xFF6986A7),
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const Gap(9),

            const DgText(
              'Email verification is completed with a six-digit code sent to your inbox. '
              'Your phone number is saved to your profile and is not used for SMS verification.',
              style: TextStyle(
                color: Color(0xFF6986A7),
                fontSize: 11.5,
                height: 1.4,
              ),
            ),

            const Gap(8),

            // SIGN UP
            AuthPrimaryButton(
              label: authText(context, _loading ? 'creatingAccount' : 'Sign Up'),
              onPressed: _submit,
              loading: _loading,
            ),

            const Gap(21),

            AuthSocialButtons(
              onGooglePressed: _signInWithGoogle,
              onApplePressed: _signInWithApple,
              showGoogle: AuthProviderService.googleSignInEnabled,
              showApple: true,
              enabled: !_loading,
            ),

            const Gap(13),

            // SIGN IN
            AuthFooterLink(
              lead: authText(context, 'alreadyHaveAccount'),
              action: authText(context, 'signIn'),
              onTap: () => context.go('/sign-in'),
            ),
          ],
        ),
      ),
    );
  }
}
