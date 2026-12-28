import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/colors/colors.dart';
import '../../../services/password_strength_service.dart';
import 'auth_components.dart';
import '../../../services/dg_ui_text.dart';

/// DēGlitch-owned Firebase password-reset screen.
///
/// Firebase sends `mode=resetPassword` and `oobCode` to the custom action URL.
/// This screen validates the one-time code and changes the password without
/// displaying Firebase's generic action page.
class MobilePasswordResetActionScreen extends StatefulWidget {
  const MobilePasswordResetActionScreen({
    super.key,
    required this.mode,
    required this.oobCode,
  });

  final String mode;
  final String oobCode;

  @override
  State<MobilePasswordResetActionScreen> createState() =>
      _MobilePasswordResetActionScreenState();
}

class _MobilePasswordResetActionScreenState
    extends State<MobilePasswordResetActionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  late final Future<String> _emailFuture;
  bool _loading = false;
  bool _completed = false;
  bool _showPassword = false;
  bool _showConfirm = false;
  String? _submitError;

  DgPasswordStrength get _strength =>
      DgPasswordStrength.evaluate(_passwordController.text);

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_refreshStrength);
    _confirmController.addListener(_refreshStrength);
    _emailFuture = _verifyActionCode();
  }

  Future<String> _verifyActionCode() async {
    if (widget.mode != 'resetPassword' || widget.oobCode.trim().isEmpty) {
      throw FirebaseAuthException(
        code: 'invalid-action-code',
        message: 'This password-reset link is incomplete.',
      );
    }
    return FirebaseAuth.instance.verifyPasswordResetCode(widget.oobCode);
  }

  void _refreshStrength() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _passwordController.removeListener(_refreshStrength);
    _confirmController.removeListener(_refreshStrength);
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    final strength = DgPasswordStrength.evaluate(password);
    if (password.isEmpty) return DgUiText.translate(context, 'Enter a new password.');
    if (!strength.hasMinLength) return DgUiText.translate(context, 'Use at least 12 characters.');
    if (!strength.hasUppercase) return DgUiText.translate(context, 'Include an uppercase letter.');
    if (!strength.hasLowercase) return DgUiText.translate(context, 'Include a lowercase letter.');
    if (!strength.hasNumber) return DgUiText.translate(context, 'Include a number.');
    if (!strength.hasSpecialCharacter) return DgUiText.translate(context, 'Include a special character.');
    return null;
  }

  String? _validateConfirm(String? value) {
    if (value == null || value.isEmpty) return DgUiText.translate(context, 'Confirm your new password.');
    if (value != _passwordController.text) return DgUiText.translate(context, 'Your passwords do not match.');
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_loading || !_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _submitError = null;
    });

    try {
      await FirebaseAuth.instance.confirmPasswordReset(
        code: widget.oobCode,
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _completed = true);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitError = switch (error.code) {
          'expired-action-code' => 'This reset link has expired. Request a new one.',
          'invalid-action-code' => 'This reset link is invalid or has already been used.',
          'weak-password' => 'Choose a stronger password and try again.',
          _ => 'We could not reset your password. Please request a new link.',
        };
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitError = 'We could not reset your password. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _criterion(String label, bool satisfied) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            satisfied ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 14,
            color: satisfied ? const Color(0xFF10A879) : const Color(0xFF9AB0C7),
          ),
          const Gap(5),
          DgText(
            label,
            style: TextStyle(
              color: satisfied ? const Color(0xFF267A66) : const Color(0xFF7193B7),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );

  Widget _passwordStrengthCard() {
    final score = _strength.score;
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
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Gap(5),
          DgText(
            label,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
          ),
          const Gap(8),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: score / 5,
              minHeight: 6,
              backgroundColor: grey,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF06468E),
              ),
            ),
          ),
          const Gap(10),
          Wrap(
            spacing: 12,
            runSpacing: 7,
            children: [
              _criterion('12+ characters', _strength.hasMinLength),
              _criterion('Uppercase', _strength.hasUppercase),
              _criterion('Lowercase', _strength.hasLowercase),
              _criterion('Number', _strength.hasNumber),
              _criterion('Special character', _strength.hasSpecialCharacter),
              _criterion(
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

  Widget _passwordField({
    required TextEditingController controller,
    required String hint,
    required bool visible,
    required VoidCallback toggle,
    required String? Function(String?) validator,
  }) {
    return AuthTextField(
      controller: controller,
      hint: hint,
      icon: Icons.lock_outline_rounded,
      obscureText: !visible,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.newPassword],
      validator: validator,
      suffixIcon: IconButton(
        onPressed: toggle,
        icon: Icon(
          visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: const Color(0xFF6C8EAF),
          size: 19,
        ),
      ),
    );
  }

  Widget _invalidLinkView(Object error) {
    final message = error is FirebaseAuthException &&
            error.code == 'expired-action-code'
        ? 'This password-reset link has expired.'
        : 'This password-reset link is invalid or has already been used.';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthBrandHeader(),
        const Gap(35),
        const Icon(Icons.link_off_rounded, size: 54, color: Color(0xFFE16C78)),
        const Gap(18),
        const AuthTitle(title: 'Reset link unavailable'),
        const Gap(12),
        DgText(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF6484A8), height: 1.5),
        ),
        const Gap(24),
        AuthPrimaryButton(
          label: 'Request a new reset email',
          onPressed: () => context.go('/mobile-forgot-password'),
        ),
        TextButton(
          onPressed: () => context.go('/mobile-sign-in'),
          child: const DgText('Back to sign in'),
        ),
      ],
    );
  }

  Widget _successView() => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthBrandHeader(),
          const Gap(36),
          const Center(
            child: Icon(
              Icons.mark_email_read_rounded,
              size: 70,
              color: Color(0xFF18B78B),
            ),
          ),
          const Gap(22),
          const AuthTitle(
            title: 'Password updated',
            subtitle: 'Your DēGlitch password has been changed successfully.',
          ),
          const Gap(28),
          AuthPrimaryButton(
            label: 'Return to sign in',
            onPressed: () => context.go('/mobile-sign-in'),
          ),
        ],
      );

  Widget _resetForm(String email) => Form(
        key: _formKey,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthBrandHeader(),
            const Gap(25),
            const Center(
              child: Icon(Icons.lock_reset_rounded, color: Color(0xFF0878F9), size: 52),
            ),
            const Gap(15),
            const AuthTitle(
              title: 'Create a new password',
              subtitle: 'Choose a strong password to secure your DēGlitch account.',
            ),
            const Gap(18),
            Text(
              email,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF6484A8),
                fontWeight: FontWeight.w600,
              ),
            ),
            const Gap(24),
            _passwordField(
              controller: _passwordController,
              hint: 'New password',
              visible: _showPassword,
              toggle: () => setState(() => _showPassword = !_showPassword),
              validator: _validatePassword,
            ),
            const Gap(12),
            _passwordField(
              controller: _confirmController,
              hint: 'Confirm new password',
              visible: _showConfirm,
              toggle: () => setState(() => _showConfirm = !_showConfirm),
              validator: _validateConfirm,
            ),
            const Gap(12),
            _passwordStrengthCard(),
            if (_submitError != null) ...[
              const Gap(12),
              DgText(
                _submitError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFCE5262), fontSize: 12),
              ),
            ],
            const Gap(19),
            AuthPrimaryButton(
              label: _loading ? 'Updating password...' : 'Update password',
              onPressed: _submit,
              loading: _loading,
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_completed) return AuthShell(child: _successView());

    return AuthShell(
      child: FutureBuilder<String>(
        future: _emailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: SpinKitChasingDots(
                color: deepBlue,
                size: 20,
              ),
            );
          }
          if (snapshot.hasError) return _invalidLinkView(snapshot.error!);
          return _resetForm(snapshot.data!);
        },
      ),
    );
  }
}
