import 'package:de_glitch/constants/colors/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/dg_ui_text.dart';
import '../../../widgets/deglitch_brand.dart';
import '../../../services/auth_copy.dart';

/// Web-owned authentication controls. Business/authentication behaviour stays
/// in the corresponding web screen; these widgets only provide browser styling.
class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DgText(
            title,
            style: GoogleFonts.montserrat(
              color: deglitchNavy,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.65,
            ),
          ),
          if (subtitle != null) ...[
            const Gap(8),
            DgText(
              subtitle!,
              style: GoogleFonts.montserrat(
                color: const Color(0xFF6484A8),
                fontSize: 13,
                height: 1.55,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      );
}

class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.suffixIcon,
    this.validator,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        validator: validator,
        style: GoogleFonts.montserrat(
          color: deglitchNavy,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: DgUiText.translate(context, hint),
          hintStyle: GoogleFonts.montserrat(
            color: const Color(0xFF8299B4),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(icon, size: 19, color: const Color(0xFF587BA2)),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: const Color(0xFFF9FBFE),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 17,
            horizontal: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDCE8F5)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDCE8F5)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: deglitchBlue, width: 1.4),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE56A78)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE56A78), width: 1.3),
          ),
        ),
      );
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton(
          onPressed: loading ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: deglitchBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor: deglitchBlue.withValues(alpha: 0.55),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: loading
              ? SpinKitChasingDots(color: background, size: 25)
              : DgText(
                  label,
                  style: GoogleFonts.montserrat(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      );
}

class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.lead,
    required this.action,
    required this.onTap,
  });

  final String lead;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DgText(
            lead,
            style: GoogleFonts.montserrat(
              color: const Color(0xFF6986A7),
              fontSize: 11,
            ),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: deglitchBlue,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: DgText(
              action,
              style: GoogleFonts.montserrat(
                color: deglitchBlue,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      );
}

class AuthSocialButtons extends StatelessWidget {
  const AuthSocialButtons({
    super.key,
    required this.onGooglePressed,
    this.onApplePressed,
    this.showGoogle = true,
    this.showApple = true,
    this.enabled = true,
  });

  final VoidCallback onGooglePressed;
  final VoidCallback? onApplePressed;
  final bool showGoogle;
  final bool showApple;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!showGoogle && !showApple) return const SizedBox.shrink();

    final buttons = <Widget>[];
    if (showGoogle) {
      buttons.add(
        Expanded(
          child: _SocialButton(
            label: 'Google',
            onTap: enabled ? onGooglePressed : null,
            child: Image.asset(
              'assets/images/google.png',
              width: 20,
              height: 20,
            ),
          ),
        ),
      );
    }
    if (showGoogle && showApple) buttons.add(const Gap(10));
    if (showApple) {
      buttons.add(
        Expanded(
          child: _SocialButton(
            label: 'Apple',
            onTap: enabled ? onApplePressed : null,
            child: Image.asset(
              'assets/images/apple.png',
              width: 20,
              height: 20,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        DgText(
          authText(context, 'continueWith'),
          style: GoogleFonts.montserrat(
            color: const Color(0xFF7D97B3),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Gap(11),
        Row(children: buttons),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.child,
    required this.onTap,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: deglitchNavy,
            side: const BorderSide(color: Color(0xFFDCE8F5)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              child,
              const Gap(8),
              DgText(
                label,
                style: GoogleFonts.montserrat(
                  color: const Color(0xFF294B70),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
}

void showAuthMessage(BuildContext context, String message) {
  Fluttertoast.showToast(
    msg: DgUiText.translate(context, message),
    toastLength: Toast.LENGTH_LONG,
    gravity: ToastGravity.BOTTOM,
    timeInSecForIosWeb: 3,
    backgroundColor: deepBlue,
    textColor: Colors.white,
    fontSize: 14,
  );
}
