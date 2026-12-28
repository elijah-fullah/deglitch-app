import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../../services/dg_ui_text.dart';

/// Desktop-first authentication canvas used only by browser routes.
class WebAuthShell extends StatelessWidget {
  const WebAuthShell({super.key, required this.child});

  final Widget child;

  static const _page = Color(0xFFF3F8FD);
  static const _line = Color(0xFFDCE9F7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;

          if (width >= 1000) {
            return Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _WebAuthBrandPanel(),
                ),
                Expanded(
                  flex: 6,
                  child: Container(
                    color: _page,
                    child: SafeArea(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 570),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 34,
                              vertical: 28,
                            ),
                            child: _formCard(context, child),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF7FAFF),
                  Color(0xFFEDF5FD),
                  Color(0xFFF8FAFE),
                ],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  width < 520 ? 16 : 28,
                  24,
                  width < 520 ? 16 : 28,
                  30,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      children: [
                        const _WebAuthCompactBrand(),
                        const Gap(22),
                        _formCard(context, child),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _formCard(BuildContext context, Widget content) {
    final compact = MediaQuery.sizeOf(context).width < 520;
    return Container(
      width: double.infinity,
      padding: compact
          ? const EdgeInsets.fromLTRB(20, 24, 20, 24)
          : const EdgeInsets.fromLTRB(34, 30, 34, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10133B6B),
            blurRadius: 35,
            offset: Offset(0, 13),
          ),
        ],
      ),
      child: content,
    );
  }
}

class WebAuthBrandHeader extends StatelessWidget {
  const WebAuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/logo.png',
            width: 80,
            height: 50,
            fit: BoxFit.contain,
          ),
          const Gap(8),
          Image.asset(
            'assets/images/logo_name.png',
            width: 128,
            height: 28,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _WebAuthCompactBrand extends StatelessWidget {
  const _WebAuthCompactBrand();

  @override
  Widget build(BuildContext context) {
    return const WebAuthBrandHeader();
  }
}

class _WebAuthBrandPanel extends StatelessWidget {
  const _WebAuthBrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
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
          const Positioned(
            right: -130,
            top: -125,
            child: _AuthGlow(size: 390),
          ),
          const Positioned(
            left: -155,
            bottom: -185,
            child: _AuthGlow(size: 440),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _AuthGridPainter(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(54, 48, 48, 42),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                const DgText(
                  'Your connection, \nin control.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 42,
                    height: 1.13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.5,
                  ),
                ),
                const Gap(18),
                const DgText(
                  'A smarter way to understand, protect and manage your connection.',
                  style: TextStyle(
                    color: Color(0xFFD1E3F8),
                    fontSize: 15,
                    height: 1.7,
                  ),
                ),
                const Gap(42),
                const _AuthRouteIllustration(),
                const Spacer(),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF64E2B8),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const Gap(9),
                    const DgText(
                      'SMART CONNECTIVITY',
                      style: TextStyle(
                        color: Color(0xFFB8D0EC),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthGlow extends StatelessWidget {
  const _AuthGlow({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            const Color(0xFF4CBFFF).withValues(alpha: 0.22),
            const Color(0xFF4CBFFF).withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

class _AuthRouteIllustration extends StatelessWidget {
  const _AuthRouteIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.13),
        ),
      ),
      child: Row(
        children: [
          _node(const Color(0xFF58C7F5)),
          Expanded(
            child: Container(
              height: 2,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF57C8F7),
                    Color(0xFF54DCC6),
                  ],
                ),
              ),
            ),
          ),
          _node(const Color(0xFF62D5E7), large: true),
          Expanded(
            child: Container(
              height: 2,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF54DCC6),
                    Color(0xFF39D7A5),
                  ],
                ),
              ),
            ),
          ),
          _node(const Color(0xFF38D4A5)),
        ],
      ),
    );
  }

  Widget _node(Color color, {bool large = false}) {
    final size = large ? 58.0 : 42.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF174A83),
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.2),
            blurRadius: 18,
            spreadRadius: 2,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Container(
        width: large ? 9 : 7,
        height: large ? 9 : 7,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _AuthGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1;

    const step = 48.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
