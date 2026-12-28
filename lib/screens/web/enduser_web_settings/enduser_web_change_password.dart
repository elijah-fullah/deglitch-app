import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/dg_ui_text.dart';
import 'package:de_glitch/screens/web/enduser_web_settings/enduser_web_settings_components.dart';

class EndUserWebChangePassword extends StatefulWidget {
  const EndUserWebChangePassword({super.key});
  @override
  State<EndUserWebChangePassword> createState() =>
      _EndUserWebChangePasswordState();
}

class _EndUserWebChangePasswordState extends State<EndUserWebChangePassword> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _showCurrent = false,
      _showNext = false,
      _showConfirm = false,
      _busy = false;

  bool get _hasMinLength => _next.text.length >= 12;
  bool get _hasUpper => RegExp(r'[A-Z]').hasMatch(_next.text);
  bool get _hasLower => RegExp(r'[a-z]').hasMatch(_next.text);
  bool get _hasNumber => RegExp(r'\d').hasMatch(_next.text);
  bool get _hasSpecial => RegExp(r'[^A-Za-z0-9]').hasMatch(_next.text);
  static const Color _deepBlue = Color(0xFF12447F);
  int get _strengthScore => [
    _hasMinLength,
    _hasUpper,
    _hasLower,
    _hasNumber,
    _hasSpecial,
  ].where((value) => value).length;

  @override
  void initState() {
    super.initState();
    _next.addListener(_onPasswordChanged);
    _confirm.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _next.removeListener(_onPasswordChanged);
    _confirm.removeListener(_onPasswordChanged);
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validateNew(String? value) {
    final password = value ?? '';
    if (password.length < 12) return DgUiText.translate(context, 'Use at least 12 characters.');
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return DgUiText.translate(context, 'Include at least one uppercase letter.');
    }
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return DgUiText.translate(context, 'Include at least one lowercase letter.');
    }
    if (!RegExp(r'\d').hasMatch(password)) {
      return DgUiText.translate(context, 'Include at least one number.');
    }
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      return DgUiText.translate(context, 'Include at least one special character.');
    }
    if (password == _current.text) {
      return DgUiText.translate(context, 'Choose a password different from your current one.');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F8FD),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF3F8FD),
      elevation: 0,
      leading: IconButton(
        tooltip: DgUiText.translate(context, 'Back'),
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        color: _deepBlue,
      ),
      title: const DgText(
        'Change Password',
        style: TextStyle(color: Color(0xFF12447F), fontWeight: FontWeight.w800),
      ),
      iconTheme: const IconThemeData(color: Color(0xFF12447F)),
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWebWorkspace = true;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isWebWorkspace ? MediaQuery.of(context).size.width / 1.02 : double.infinity,
              ),
              child: SizedBox.expand(
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      isWebWorkspace ? 28 : 20,
                      20,
                      isWebWorkspace ? 28 : 20,
                      28,
                    ),
          children: [
            const DgText(
              'Protect your account',
              style: TextStyle(
                color: Color(0xFF12447F),
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Gap(7),
            const DgText(
              'Confirm your current password before choosing a new one. Passwords are case-sensitive.',
              style: TextStyle(
                color: Color(0xFF7193B7),
                height: 1.45,
                fontSize: 12,
              ),
            ),
            const Gap(22),
            _passwordField(
              'Current password',
              _current,
              _showCurrent,
              () => setState(() => _showCurrent = !_showCurrent),
              validator: (v) => (v == null || v.isEmpty)
                  ? DgUiText.translate(context, 'Enter your current password.')
                  : null,
            ),
            const Gap(13),
            _passwordField(
              'New password',
              _next,
              _showNext,
              () => setState(() => _showNext = !_showNext),
              validator: _validateNew,
            ),
            const Gap(13),
            _passwordField(
              'Confirm new password',
              _confirm,
              _showConfirm,
              () => setState(() => _showConfirm = !_showConfirm),
              validator: (v) => v != _next.text
                  ? DgUiText.translate(context, 'The passwords do not match.')
                  : null,
            ),
            const Gap(10),
            _buildPasswordStrength(),
            const Gap(22),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0878F9),
                  shape: const StadiumBorder(),
                ),
                child: _busy
                    ? SpinKitChasingDots(
                      color: background,
                      size: 30,
                    )
                    : const DgText(
                        'Update password',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _buildPasswordStrength() {
    final score = _strengthScore;
    final label = _next.text.isEmpty
        ? 'Start typing to check password strength'
        : score <= 2
        ? 'Weak password'
        : score <= 4
        ? 'Getting stronger'
        : 'Strong password';
    final barColor = score <= 2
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
          Column(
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: barColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const Gap(8),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: score / 5,
              minHeight: 6,
              backgroundColor: const Color(0xFFE9F1F9),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const Gap(10),
          Wrap(
            spacing: 12,
            runSpacing: 7,
            children: [
              _criterion('12+ characters', _hasMinLength),
              _criterion('Uppercase', _hasUpper),
              _criterion('Lowercase', _hasLower),
              _criterion('Number', _hasNumber),
              _criterion('Special character', _hasSpecial),
              _criterion(
                'Different from current',
                _next.text.isNotEmpty && _next.text != _current.text,
              ),
              _criterion(
                'Passwords match',
                _confirm.text.isNotEmpty && _confirm.text == _next.text,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _criterion(String label, bool satisfied) => Row(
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

  Widget _passwordField(
    String label,
    TextEditingController controller,
    bool visible,
    VoidCallback toggle, {
    String? Function(String?)? validator,
  }) => SizedBox(
    width: MediaQuery.of(context).size.width / 1.02,
    child: TextFormField(
      controller: controller,
      obscureText: !visible,
      validator: validator,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: DgUiText.translate(context, label),
        filled: true,
        labelStyle: GoogleFonts.openSans(
          textStyle: TextStyle(
            color: deepBlue,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        fillColor: Colors.white,
        hintStyle: GoogleFonts.openSans(
          textStyle: TextStyle(color: deepBlue, fontWeight: FontWeight.bold),
        ),
        focusColor: deepBlue,
        helperStyle: GoogleFonts.openSans(
          textStyle: TextStyle(color: deepBlue, fontWeight: FontWeight.bold),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: WebDgColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: WebDgColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: WebDgColors.blue, width: 1.5),
        ),
        suffixIcon: IconButton(
          onPressed: toggle,
          icon: Icon(
            visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: deepBlue,
          ),
        ),
      ),
    ),
  );

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || _busy) return;
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DgText('Password changes are not available for this sign-in method.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: deepBlue,
            duration: const Duration(seconds: 3),
          ),
        );
      return;
    }
    setState(() => _busy = true);
    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: _current.text,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(_next.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DgText('Your password has been updated successfully.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: deepBlue,
            duration: const Duration(seconds: 3),
          ),
        );
      Navigator.of(context).pop();
    } on FirebaseAuthException catch (error) {
      final message = switch (error.code) {
        'wrong-password' ||
        'invalid-credential' => 'Your current password is incorrect.',
        'weak-password' => 'Choose a stronger password.',
        'requires-recent-login' =>
          'Please sign in again, then retry changing your password.',
        'network-request-failed' =>
          'Check your internet connection and try again.',
        _ => error.message ?? 'Could not update your password.',
      };
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: DgText(message),
              behavior: SnackBarBehavior.floating,
              backgroundColor: deepBlue,
              duration: const Duration(seconds: 3),
            ),
          );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: DgText('Could not update your password: $error'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: red,
              duration: const Duration(seconds: 3),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
