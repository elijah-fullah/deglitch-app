import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/auth_checker_logic.dart';
import '../../constants/colors/colors.dart';
import '../../model/de_glitch_server.dart';
import '../../services/auth_copy.dart';
import '../../services/dg_ui_text.dart';
import '../../services/wireguard_service.dart';
import 'web_onboarding_illustrations.dart';

/// Wide-screen onboarding for browser, Windows, Linux and macOS.
/// Android and iOS continue to use MobileOnboardingScreen.
class WebOnboardingScreen extends StatefulWidget {
  const WebOnboardingScreen({super.key});

  @override
  State<WebOnboardingScreen> createState() => _WebOnboardingScreenState();
}

class _WebOnboardingScreenState extends State<WebOnboardingScreen> {
  int _page = 0;
  bool _saving = false;

  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF0878F9);
  static const _muted = Color(0xFF7189AB);
  static const _line = Color(0xFFDCE9F7);

  String get _title => authText(context, 'intro${_page + 1}Title');
  String get _body => authText(context, 'intro${_page + 1}Body');

  void _goToPage(int page) {
    if (_saving || page < 0 || page > 2) return;
    setState(() => _page = page);
  }

  Future<void> _finishOnboarding({bool askForDefaultServer = true}) async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      // Browser builds cannot start a device-level tunnel. Native desktop builds
      // retain the same optional default-server connection flow as onboarding.
      if (askForDefaultServer && !kIsWeb) {
        final shouldConnect = await _showDefaultServerDialog();
        if (!mounted) return;
        if (shouldConnect == true) await _startDefaultServer();
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
        AuthCheckerRoutes.webOnboardingPreferenceKey,
        true,
      );
      if (!mounted) return;
      context.go(AuthCheckerRoutes.webSignIn);
    } catch (error) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: DgUiText.translate(
            context,
            'Onboarding could not finish: $error',
          ),
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 3,
          backgroundColor: red,
          textColor: Colors.white,
          fontSize: 14,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool?> _showDefaultServerDialog() async {
    final server = DeGlitchServerCatalogue.byId(
      DeGlitchServerCatalogue.defaultServerId,
    );

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x990D1B35),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 24,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF0F7FF), Color(0xFFE1EFFF)],
                      ),
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(color: const Color(0xFFD7E8F8)),
                    ),
                    child: const Icon(
                      Icons.public_rounded,
                      color: _blue,
                      size: 29,
                    ),
                  ),
                ),
                const Gap(19),
                const DgText(
                  'Start your secure connection?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    letterSpacing: -0.35,
                  ),
                ),
                const Gap(10),
                DgText(
                  'DēGlitch can start ${server.name} as your default route. '
                  'This may help your device reach Firebase sign-in and account '
                  'sync services on networks where direct access is restricted.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF6885A5),
                    height: 1.6,
                    fontSize: 12,
                  ),
                ),
                const Gap(23),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F8FD),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: const Color(0xFFDCEBFA)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.dns_rounded,
                          color: _blue,
                          size: 21,
                        ),
                      ),
                      const Gap(11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const DgText(
                              'DEFAULT SERVER',
                              style: TextStyle(
                                color: Color(0xFF8AA1BD),
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const Gap(4),
                            DgText(
                              server.name,
                              style: const TextStyle(
                                color: _navy,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF16A879),
                        size: 19,
                      ),
                    ],
                  ),
                ),
                const Gap(20),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF31577F),
                      side: const BorderSide(color: Color(0xFFD7E8F8)),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const DgText(
                      'Continue without VPN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const Gap(10),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    icon: const Icon(
                      Icons.power_settings_new_rounded,
                      size: 18,
                    ),
                    label: DgText(
                      'Connect to ${server.name}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _startDefaultServer() async {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor: const Color(0x990D1B35),
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5FF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFD5E7FA)),
                    ),
                    child: const Icon(
                      Icons.dns_rounded,
                      size: 28,
                      color: _blue,
                    ),
                  ),
                  const Gap(18),
                  const DgText(
                    'Starting your default server',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Gap(9),
                  const DgText(
                    'DēGlitch is preparing your default secure connection. '
                    'Please wait while the connection is established.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                  const Gap(22),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F8FD),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFDDEBFA)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SpinKitChasingDots(color: _navy, size: 24),
                        Gap(13),
                        Expanded(
                          child: DgText(
                            'Starting your default server…',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    try {
      await WireGuardService.instance.connectToServer(
        DeGlitchServerCatalogue.defaultServerId,
      );
    } catch (error, stackTrace) {
      debugPrint('DEFAULT SERVER STARTUP FAILED: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        Fluttertoast.showToast(
          msg: DgUiText.translate(
            context,
            'The default server could not start. You can still continue, '
            'but Firebase access may depend on your current network.',
          ),
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 6,
          backgroundColor: red,
          textColor: Colors.white,
          fontSize: 14,
        );
      }
    } finally {
      if (rootNavigator.mounted && rootNavigator.canPop()) {
        rootNavigator.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FD),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1380),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 38 : 18,
                    vertical: wide ? 22 : 12,
                  ),
                  child: Column(
                    children: [
                      _buildHeader(),
                      const Gap(18),
                      Expanded(
                        child: Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(color: _line),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x10133B6B),
                                blurRadius: 30,
                                offset: Offset(0, 12),
                              ),
                            ],
                          ),
                          child: wide
                              ? _buildWideBody()
                              : _buildCompactBody(),
                        ),
                      ),
                      const Gap(16),
                      _buildFooter(wide),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: 43,
          height: 33,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 8),
        Image.asset(
          'assets/images/logo_name.png',
          width: 137,
          height: 29,
          fit: BoxFit.contain,
        ),
        const Spacer(),
        if (_page < 2)
          TextButton(
            onPressed: _saving ? null : () => _goToPage(2),
            child: DgText(
              authText(context, 'skip'),
              style: const TextStyle(
                color: _blue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWideBody() {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(54, 42, 44, 38),
            child: _buildSlideCopy(),
          ),
        ),
        Expanded(
          flex: 6,
          child: _buildIllustrationPanel(),
        ),
      ],
    );
  }

  Widget _buildCompactBody() {
    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            height: 300,
            child: _buildIllustrationPanel(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
            child: _buildSlideCopy(compact: true),
          ),
        ],
      ),
    );
  }

  Widget _buildSlideCopy({bool compact = false}) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: Column(
        key: ValueKey<int>(_page),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: compact
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF4FF),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _line),
            ),
            child: DgText(
              'GETTING STARTED  ·  0${_page + 1} / 03',
              style: const TextStyle(
                color: _blue,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const Gap(25),
          DgText(
            _title,
            style: TextStyle(
              color: _navy,
              fontSize: compact ? 29 : 39,
              height: 1.15,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.25,
            ),
          ),
          const Gap(17),
          DgText(
            _body,
            style: const TextStyle(
              color: Color(0xFF627F9F),
              fontSize: 14,
              height: 1.75,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Gap(28),
          Row(
            children: List.generate(3, (index) {
              final selected = index == _page;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                margin: const EdgeInsets.only(right: 8),
                width: selected ? 38 : 8,
                height: 7,
                decoration: BoxDecoration(
                  color: selected ? _blue : const Color(0xFFD2E0EF),
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildIllustrationPanel() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF0F8FF),
            Color(0xFFE6F2FF),
            Color(0xFFF6FAFF),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -95,
            top: -100,
            child: _illustrationGlow(310),
          ),
          Positioned(
            left: -90,
            bottom: -115,
            child: _illustrationGlow(290),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _OnboardingGridPainter()),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey<int>(_page),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 390,
                  height: 360,
                  child: _page == 0
                      ? const AnimatedGlobeIllustration()
                      : _page == 1
                          ? const SecurityIllustration()
                          : const BrainIllustration(),
                ),
              ),
            ),
          ),
          Positioned(
            right: 24,
            bottom: 22,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: const Color(0xFFD9EAF8)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A17406E),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: _blue,
                  ),
                  const SizedBox(width: 7),
                  DgText(
                    _page == 0
                        ? 'ADAPTIVE CONNECTIVITY'
                        : _page == 1
                            ? 'CONNECTED PROTECTION'
                            : 'AI-ASSISTED INSIGHTS',
                    style: const TextStyle(
                      color: Color(0xFF45688F),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.65,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _illustrationGlow(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              const Color(0xFF71C4FF).withValues(alpha: 0.20),
              Colors.transparent,
            ],
          ),
        ),
      );

  Widget _buildFooter(bool wide) {
    return Row(
      children: [
        if (_page > 0)
          TextButton.icon(
            onPressed: _saving ? null : () => _goToPage(_page - 1),
            icon: const Icon(Icons.arrow_back_rounded, size: 17),
            label: const DgText('Back'),
            style: TextButton.styleFrom(
              foregroundColor: _muted,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          )
        else
          const SizedBox(width: 74),
        const Spacer(),
        SizedBox(
          width: wide ? 205 : 175,
          height: 49,
          child: FilledButton.icon(
            onPressed: _saving
                ? null
                : () {
                    if (_page < 2) {
                      _goToPage(_page + 1);
                    } else {
                      _finishOnboarding();
                    }
                  },
            icon: _saving
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    _page == 2
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                    size: 18,
                  ),
            label: Text(
              _saving
                  ? 'Please wait…'
                  : _page == 2
                      ? authText(context, 'getStarted')
                      : authText(context, 'next'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OnboardingGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDCEAF7).withValues(alpha: 0.75)
      ..strokeWidth = 1;
    const spacing = 34.0;
    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
