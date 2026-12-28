import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

/// Loading placeholder for the mobile Home screen.
///
/// Plain light greys, small soft shapes and one slow highlight that moves
/// across the whole page, so the screen feels calm while the app starts.
class DgStartupShimmer extends StatefulWidget {
  const DgStartupShimmer({super.key});

  @override
  State<DgStartupShimmer> createState() => _DgStartupShimmerState();
}

class _DgStartupShimmerState extends State<DgStartupShimmer>
    with SingleTickerProviderStateMixin {
  static const Color _page = Color(0xFFFAFAFA);
  static const Color _shape = Color(0xFFEBECEE);
  static const Color _highlight = Color(0xFFF7F7F8);
  static const Color _edge = Color(0xFFF0F0F2);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: Scaffold(
        backgroundColor: _page,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const Gap(14),
                    _shimmer(_header()),
                    const Gap(26),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: Column(
                          children: [
                            _card(
                              padding: const EdgeInsets.symmetric(vertical: 26),
                              child: _connection(),
                            ),
                            const Gap(14),
                            _card(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: _statistics(),
                            ),
                            const Gap(26),
                            _shimmer(
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: _Block(width: 64, height: 8),
                              ),
                            ),
                            const Gap(12),
                            _card(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              child: _quickAccess(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _shimmer(_navigation()),
                    const Gap(14),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => const Row(
    children: [
      _Block.circle(34),
      Gap(11),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Block(width: 86, height: 8),
          Gap(7),
          _Block(width: 54, height: 6),
        ],
      ),
      Spacer(),
      _Block.circle(18),
    ],
  );

  Widget _connection() => const Center(
    child: Column(
      children: [
        _Block.circle(76),
        Gap(18),
        _Block(width: 78, height: 8),
        Gap(8),
        _Block(width: 52, height: 6),
      ],
    ),
  );

  Widget _statistics() => const Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [_Statistic(), _Statistic(), _Statistic()],
  );

  Widget _quickAccess() =>
      const Column(children: [_QuickRow(), _QuickRow(), _QuickRow()]);

  Widget _navigation() => const Row(
    mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: [
      _Block.circle(16),
      _Block.circle(16),
      _Block.circle(16),
      _Block.circle(16),
      _Block.circle(16),
    ],
  );

  Widget _card({required EdgeInsets padding, required Widget child}) =>
      Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _edge),
        ),
        child: _shimmer(child),
      );

  /// Recolours the grey blocks with a moving highlight. White cards and the
  /// page background stay still.
  Widget _shimmer(Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: _controller,
      child: child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          final shift = _controller.value * 4 - 2;
          return LinearGradient(
            begin: Alignment(shift - 1, -0.2),
            end: Alignment(shift + 1, 0.2),
            colors: const [_shape, _highlight, _shape],
          ).createShader(bounds);
        },
        child: child,
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.width, required this.height}) : radius = 5;
  const _Block.circle(double size)
    : width = size,
      height = size,
      radius = size;

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: _DgStartupShimmerState._shape,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class _Statistic extends StatelessWidget {
  const _Statistic();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      _Block(width: 38, height: 8),
      Gap(7),
      _Block(width: 28, height: 6),
    ],
  );
}

class _QuickRow extends StatelessWidget {
  const _QuickRow();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 13),
    child: Row(
      children: [
        _Block(width: 28, height: 28),
        Gap(12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Block(width: 96, height: 7),
            Gap(7),
            _Block(width: 68, height: 6),
          ],
        ),
      ],
    ),
  );
}
