import 'package:de_glitch/constants/colors/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/dg_ui_text.dart';
import '../../../widgets/deglitch_brand.dart';
import '../../../services/auth_copy.dart';

class AuthShell extends StatelessWidget {
  const AuthShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: deglitchPale,
      body: Stack(
        children: [
          const Positioned(
            top: -115,
            right: -95,
            child: _GlowCircle(size: 285, opacity: 0.25),
          ),
          const Positioned(
            bottom: -150,
            left: -120,
            child: _GlowCircle(size: 320, opacity: 0.24),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 46,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [
          deglitchBlue.withValues(alpha: opacity),
          deglitchPale.withValues(alpha: 0),
        ],
      ),
    ),
  );
}

/// Uses the two original DēGlitch brand assets supplied for the app:
/// assets/images/logo.png and assets/images/logo_name.png.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: 80,
          height: 50,
          fit: BoxFit.fill,
        ),
        Gap(5),
        Image.asset(
          'assets/images/logo_name.png',
          width: 120,
          height: 25,
          fit: BoxFit.fill,
        ),
      ],
    ),
  );
}

class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      DgText(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: deglitchNavy,
          fontSize: 25,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.55,
        ),
      ),
      if (subtitle != null) ...[
        const Gap(7),
        DgText(
          subtitle!,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF6484A8),
            fontSize: 14,
            height: 1.45,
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
      textStyle: TextStyle(
        color: deglitchNavy,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      )
    ),
    decoration: InputDecoration(
      hintText: DgUiText.translate(context, hint),
      hintStyle: GoogleFonts.montserrat(
          textStyle: TextStyle(
            color: deglitchNavy,
            fontSize: 14,
          )
      ),
      prefixIcon: Icon(icon, size: 20, color: deglitchNavy),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.9),
      contentPadding: const EdgeInsets.symmetric(vertical: 17, horizontal: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFDCEEFF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFDCEEFF), width: 1.2),
      ),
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
    height: 52,
    width: double.infinity,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: const LinearGradient(
          colors: [Color(0xFF168BFF), Color(0xFF0866E9)],
        ),
        boxShadow: [
          BoxShadow(
            color: deglitchBlue.withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
        child: loading
            ? SpinKitChasingDots(
              color: background,
              size: 30,
            )
            : DgText(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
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
        style: const TextStyle(color: Color(0xFF6986A7), fontSize: 12),
      ),
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: DgText(
          action,
          style: const TextStyle(
            color: deglitchBlue,
            fontSize: 12,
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
              width: 22,
              height: 22,
            ),
          ),
        ),
      );
    }
    if (showGoogle && showApple) {
      buttons.add(const Gap(12));
    }
    if (showApple) {
      buttons.add(
        Expanded(
          child: _SocialButton(
            label: 'Apple',
            onTap: enabled ? onApplePressed : null,
            child: Image.asset(
              'assets/images/apple.png',
              width: 22,
              height: 22,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        DgText(
          authText(context, 'continueWith'),
          style: const TextStyle(color: Color(0xFF7D97B3), fontSize: 12),
        ),
        const Gap(12),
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
    height: 51,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.82),
        side: const BorderSide(color: Color(0xFFDCEEFF)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          child,
          const Gap(9),
          DgText(
            label,
            style: const TextStyle(
              color: Color(0xFF294B70),
              fontSize: 13,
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
    msg: DgUiText.translate(
      context,
      message,
    ),
    toastLength: Toast.LENGTH_LONG,
    gravity: ToastGravity.BOTTOM,
    timeInSecForIosWeb: 3,
    backgroundColor: deepBlue,
    textColor: Colors.white,
    fontSize: 14.0,
  );
}
