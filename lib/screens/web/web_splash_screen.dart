import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/auth_checker_logic.dart';
import '../../services/auth_copy.dart';
import '../../widgets/animated_wave_background.dart';
import '../../services/dg_ui_text.dart';

/// First-run splash for browser and native desktop experiences.
/// Android and iOS continue to use MobileSplashScreen.
class WebSplashScreen extends StatefulWidget {
  const WebSplashScreen({super.key});

  @override
  State<WebSplashScreen> createState() => _WebSplashScreenState();
}

class _WebSplashScreenState extends State<WebSplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _splashSeenKey = 'deglitch_web_splash_seen_v1';
  static const Duration _duration = Duration(seconds: 6);

  Timer? _routeTimer;
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: _duration,
  );
  bool _routed = false;

  @override
  void initState() {
    super.initState();
    _prepareSplash();
  }

  Future<void> _prepareSplash() async {
    SharedPreferences? preferences;
    var alreadySeen = false;
    try {
      preferences = await SharedPreferences.getInstance();
      alreadySeen = preferences.getBool(_splashSeenKey) == true;
    } catch (error) {
      debugPrint('Could not read desktop splash preference: $error');
    }

    if (!mounted) return;
    if (alreadySeen) {
      await _continueToApp(preferences: preferences);
      return;
    }

    try {
      await preferences?.setBool(_splashSeenKey, true);
    } catch (error) {
      debugPrint('Could not persist desktop splash preference: $error');
    }
    if (!mounted) return;

    _progress.forward(from: 0);
    _routeTimer = Timer(_duration, () {
      _continueToApp(preferences: preferences);
    });
  }

  Future<void> _continueToApp({SharedPreferences? preferences}) async {
    if (!mounted || _routed) return;
    _routed = true;
    _routeTimer?.cancel();

    try {
      preferences ??= await SharedPreferences.getInstance();
      await preferences.setBool(_splashSeenKey, true);
    } catch (error) {
      debugPrint('Could not save desktop splash preference: $error');
    }
    if (!mounted) return;

    if (FirebaseAuth.instance.currentUser != null) {
      context.go(AuthCheckerRoutes.entry);
      return;
    }

    final onboardingComplete = preferences?.getBool(
          AuthCheckerRoutes.webOnboardingPreferenceKey,
        ) ==
        true;

    context.go(
      onboardingComplete
          ? AuthCheckerRoutes.webSignIn
          : AuthCheckerRoutes.webOnboarding,
    );
  }

  @override
  void dispose() {
    _routeTimer?.cancel();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FD),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 920 &&
              constraints.maxHeight >= 480;
          final availableHeight = (constraints.maxHeight - 60)
              .clamp(420.0, 560.0)
              .toDouble();
          return Stack(
            children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFF8FBFF),
                        Color(0xFFEAF4FF),
                        Color(0xFFF7FAFE),
                      ],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(child: AnimatedWaveBackground()),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1360),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 42 : 20,
                        vertical: wide ? 30 : 18,
                      ),
                      child: wide
                          ? _buildWideSplash(context, availableHeight)
                          : _buildCompactSplash(context),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBrandLockup({
    double mark = 58,
    double wordmark = 170,
    bool onDark = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: mark,
          height: mark * 0.78,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 10),
        Container(
          padding: onDark
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
              : EdgeInsets.zero,
          decoration: onDark
              ? BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                )
              : null,
          child: Image.asset(
            'assets/images/logo_name.png',
            width: wordmark,
            height: 36,
            fit: BoxFit.contain,
          ),
        ),
      ],
    );
  }

  Widget _buildWideSplash(BuildContext context, double availableHeight) {
    return Row(
      children: [
        Expanded(
          flex: 6,
          child: Container(
            height: availableHeight,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0B3267),
                  Color(0xFF104783),
                  Color(0xFF0D3973),
                ],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _SplashGridPainter())),
                const Positioned(
                  right: -120,
                  top: -120,
                  child: _SplashGlow(size: 360),
                ),
                const Positioned(
                  left: -140,
                  bottom: -170,
                  child: _SplashGlow(size: 410),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(48, 42, 46, 42),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBrandLockup(
                        mark: 51,
                        wordmark: 164,
                        onDark: true,
                      ),
                      const Spacer(),
                      const DgText(
                        'Your connection,\nin control.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 43,
                          height: 1.12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                        ),
                      ),
                      const SizedBox(height: 17),
                      DgText(
                        authText(context, 'tagline').replaceAll('\n', ' '),
                        style: const TextStyle(
                          color: Color(0xFFD1E3F8),
                          fontSize: 15,
                          height: 1.7,
                        ),
                      ),
                      const SizedBox(height: 40),
                      const _SplashRouteIllustration(),
                      const Spacer(),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF53E0B4),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 9),
                          const DgText(
                            'SMART CONNECTIVITY',
                            style: TextStyle(
                              color: Color(0xFFBBD2F0),
                              fontSize: 10,
                              letterSpacing: 1.7,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 34),
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildBrandLockup(mark: 66, wordmark: 205),
                const SizedBox(height: 27),
                const DgText(
                  'SMARTER CONNECTIVITY.\nSAFER TOMORROW.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF244B7D),
                    fontSize: 12,
                    height: 1.7,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 56),
                const _SplashPulseMark(),
                const SizedBox(height: 42),
                _buildProgress(),
                const SizedBox(height: 13),
                const DgText(
                  'Preparing your workspace',
                  style: TextStyle(
                    color: Color(0xFF6986A7),
                    fontSize: 12,
                    letterSpacing: 0.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactSplash(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildBrandLockup(mark: 58, wordmark: 175),
        const SizedBox(height: 30),
        const _SplashPulseMark(),
        const SizedBox(height: 34),
        _buildProgress(),
        const SizedBox(height: 13),
        const DgText(
          'Preparing your workspace',
          style: TextStyle(
            color: Color(0xFF6986A7),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildProgress() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 4,
        color: const Color(0xFFD8EAFB),
        child: AnimatedBuilder(
          animation: _progress,
          builder: (context, _) => Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: _progress.value,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF20D5FF), Color(0xFF188CFF)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashPulseMark extends StatefulWidget {
  const _SplashPulseMark();

  @override
  State<_SplashPulseMark> createState() => _SplashPulseMarkState();
}

class _SplashPulseMarkState extends State<_SplashPulseMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final scale = 1 + 0.045 * _controller.value;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 142,
            height: 142,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.85),
              border: Border.all(color: const Color(0xFFCFE6FA)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF168BFF).withValues(
                    alpha: 0.10 + 0.08 * _controller.value,
                  ),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            padding: const EdgeInsets.all(24),
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }
}

class _SplashRouteIllustration extends StatelessWidget {
  const _SplashRouteIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 106,
      child: Row(
        children: [
          _routeNode(Icons.devices_rounded),
          Expanded(child: _routeLine()),
          _routeNode(Icons.dns_rounded, center: true),
          Expanded(child: _routeLine()),
          _routeNode(Icons.public_rounded, online: true),
        ],
      ),
    );
  }

  Widget _routeNode(
    IconData icon, {
    bool center = false,
    bool online = false,
  }) {
    final color = online
        ? const Color(0xFF47DDAF)
        : const Color(0xFF57C9FF);
    return Container(
      width: center ? 66 : 54,
      height: center ? 66 : 54,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF1B477F),
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.18),
            blurRadius: 18,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(icon, color: color, size: center ? 25 : 21),
    );
  }

  Widget _routeLine() => Container(
        height: 2,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF58CFFF), Color(0xFF47DDAF)],
          ),
        ),
      );
}

class _SplashGlow extends StatelessWidget {
  const _SplashGlow({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              const Color(0xFF51C8FF).withValues(alpha: 0.20),
              Colors.transparent,
            ],
          ),
        ),
      );
}

class _SplashGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x18FFFFFF)
      ..strokeWidth = 1;
    const gap = 42.0;
    for (double x = 0; x <= size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
