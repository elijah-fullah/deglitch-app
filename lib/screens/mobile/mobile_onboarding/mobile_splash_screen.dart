import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/dg_ui_text.dart';
import '../../../auth/auth_checker_logic.dart';
import '../../../widgets/animated_wave_background.dart';
import '../../../widgets/deglitch_brand.dart';
import '../../../services/auth_copy.dart';

class MobileSplashScreen extends StatefulWidget {
  const MobileSplashScreen({super.key});

  @override
  State<MobileSplashScreen> createState() => _MobileSplashScreenState();
}

class _MobileSplashScreenState extends State<MobileSplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _splashSeenKey = 'deglitch_splash_seen_v1';

  Timer? _routeTimer;
  late final AnimationController _progress;
  bool _ready = false;
  bool _routed = false;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    _prepareSplash();
  }

  Future<void> _prepareSplash() async {
    SharedPreferences? preferences;
    var alreadySeen = false;
    try {
      preferences = await SharedPreferences.getInstance();
      alreadySeen = preferences.getBool(_splashSeenKey) == true;
    } catch (error) {
      debugPrint('Could not read splash preference: $error');
    }

    if (!mounted) return;
    if (alreadySeen) {
      await _continueToApp(preferences: preferences);
      return;
    }

    // Persist the first-run splash immediately. If the OS kills the process
    // during the 15-second animation, the splash will not replay next launch.
    try {
      await preferences?.setBool(_splashSeenKey, true);
    } catch (error) {
      debugPrint('Could not persist splash preference: $error');
    }
    if (!mounted) return;

    setState(() => _ready = true);
    _progress.forward(from: 0);
    _routeTimer = Timer(
      const Duration(seconds: 8),
      () => _continueToApp(preferences: preferences),
    );
  }

  Future<void> _continueToApp({SharedPreferences? preferences}) async {
    if (!mounted || _routed) return;
    _routed = true;
    _routeTimer?.cancel();

    try {
      preferences ??= await SharedPreferences.getInstance();
      await preferences.setBool(_splashSeenKey, true);
    } catch (error) {
      debugPrint('Could not save splash preference: $error');
    }

    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      context.go(AuthCheckerRoutes.entry);
      return;
    }

    final onboardingComplete =
        preferences?.getBool('deglitch_onboarding_complete') == true;
    context.go(
      onboardingComplete
          ? AuthCheckerRoutes.signIn
          : AuthCheckerRoutes.onboarding,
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
    if (!_ready) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5FAFF),
        body: SizedBox.expand(),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF4FAFF), Color(0xFFFFFFFF), Color(0xFFEAF6FF)],
              stops: [0, 0.57, 1],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: MediaQuery.sizeOf(context).height * 0.20,
                left: -80,
                right: -80,
                child: Container(
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        deglitchBlue.withValues(alpha: 0.10),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(child: AnimatedWaveBackground()),
              SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 4),
                    GlitchBrand(
                      iconSize: 106,
                      showWordmark: false,
                      darkBackground: false,
                      animated: false,
                      markAsset: 'assets/images/logo.png',
                    ),
                    const Gap(8),
                    Image.asset(
                      'assets/images/logo_name.png',
                      width: 170,
                      height: 31,
                      fit: BoxFit.contain,
                    ),
                    const Gap(11),
                    DgText(
                      authText(context, 'tagline'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF24548C),
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(flex: 5),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(52, 0, 52, 28),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 3,
                              color: const Color(0xFFD7EAFB),
                              child: AnimatedBuilder(
                                animation: _progress,
                                builder: (context, _) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: _progress.value,
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Color(0xFF20D5FF),
                                            Color(0xFF188CFF),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Gap(12),
                          DgText(
                            authText(context, 'loading'),
                            style: const TextStyle(
                              color: Color(0xFF315F91),
                              fontSize: 12,
                              letterSpacing: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
