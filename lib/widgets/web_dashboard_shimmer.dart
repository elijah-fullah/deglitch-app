import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:shimmer/shimmer.dart';

class WebDashboardShimmer extends StatelessWidget {
  const WebDashboardShimmer({super.key});

  static const Color _page = Color(0xFFF3F8FD);
  static const Color _line = Color(0xFFDCE8F6);
  static const Color _muted = Color(0xFFB8C9DE);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final compact = width < 900;

        return Container(
          color: _page,
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              compact ? 18 : 38,
              compact ? 18 : 24,
              compact ? 18 : 38,
              30,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPageHeading(width),
                const Gap(22),
                _buildEncryptedRoutePanel(width),
                const Gap(18),
                _buildMetricCards(width),
                const Gap(12),
                _buildDeviceTestStrip(width),
                const Gap(18),
                _buildLowerPanels(width),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPageHeading(double width) {
    final compact = width < 900;

    final titleGroup = _lightShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _block(142, 9, radius: 5),
          const Gap(13),
          _block(width < 520 ? 230 : 355, 25, radius: 7),
          const Gap(9),
          _block(width < 520 ? 205 : 430, 12, radius: 6),
        ],
      ),
    );

    final actions = _lightShimmer(
      child: Wrap(
        spacing: 14,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _block(132, 38, radius: 10),
          _circle(8, color: const Color(0xFFD4E9E3)),
          _block(126, 10, radius: 5),
          _block(18, 18, radius: 6),
        ],
      ),
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleGroup,
          const Gap(16),
          actions,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: titleGroup),
        const Gap(20),
        actions,
      ],
    );
  }

  Widget _buildEncryptedRoutePanel(double width) {
    final compact = width < 900;
    final panelHeight = compact ? 540.0 : 418.0;

    return Container(
      height: panelHeight,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF18356F),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _HeroGridPainter(),
            ),
          ),
          if (compact)
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _buildRouteDiagram(compact: true),
                  ),
                  const Gap(12),
                  Expanded(
                    flex: 6,
                    child: _buildProtectedRouteDetails(
                      compact: true,
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(
                36, 30, 36, 28,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 44,
                    child: _buildProtectedRouteDetails(
                      compact: false,
                    ),
                  ),
                  const Gap(28),
                  Expanded(
                    flex: 56,
                    child: _buildRouteDiagram(
                      compact: false,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProtectedRouteDetails({
    required bool compact,
  }) {
    return _darkShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 112,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFF28577E),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: const Color(0xFF328F91),
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _circle(
                      7,
                      color: const Color(0xFF81EAC1),
                    ),
                    const Gap(8),
                    _block(
                      55,
                      8,
                      radius: 5,
                      color: const Color(0xFF76DDBA),
                    ),
                  ],
                ),
              ),
              if (!compact) ...[
                const Gap(13),
                _block(
                  160,
                  8,
                  radius: 5,
                  color: const Color(0xFF526F9E),
                ),
              ],
            ],
          ),
          Gap(compact ? 15 : 20),
          _block(
            compact ? 225 : 300,
            compact ? 21 : 27,
            radius: 6,
          ),
          const Gap(12),
          _block(
            compact ? 250 : 325,
            10,
            radius: 5,
            color: const Color(0xFF8199C0),
          ),
          const Gap(8),
          _block(
            compact ? 205 : 270,
            10,
            radius: 5,
            color: const Color(0xFF8199C0),
          ),
          Gap(compact ? 14 : 19),
          Wrap(
            spacing: 15,
            runSpacing: 10,
            children: [
              _metaPlaceholder(76),
              _metaPlaceholder(105),
              _metaPlaceholder(84),
            ],
          ),
          const Gap(12),
          _metaPlaceholder(compact ? 170 : 190),
          Gap(compact ? 15 : 22),
          Wrap(
            spacing: 10,
            runSpacing: 9,
            children: [
              _block(
                162,
                40,
                radius: 11,
                color: const Color(0xFFCE5A68),
              ),
              _block(
                158,
                40,
                radius: 11,
                color: const Color(0xFF385B91),
              ),
            ],
          ),
          const Gap(14),
          _block(
            compact ? 205 : 250,
            8,
            radius: 4,
            color: const Color(0xFF637FAE),
          ),
        ],
      ),
    );
  }

  Widget _metaPlaceholder(double width) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _circle(
          13,
          color: const Color(0xFF829FC8),
        ),
        const Gap(6),
        _block(
          width,
          9,
          radius: 5,
          color: const Color(0xFF8199C0),
        ),
      ],
    );
  }

  Widget _buildRouteDiagram({
    required bool compact,
  }) {
    return Column(
      children: [
        _darkShimmer(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _block(
                80, 8,
                radius: 4,
                color: const Color(0xFF718DB9),
              ),
              _block(
                110, 8,
                radius: 4,
                color: const Color(0xFF718DB9),
              ),
            ],
          ),
        ),
        const Gap(4),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RoutePathPainter(),
                    ),
                  ),
                  _positionedNode(
                    left: 0.13,
                    top: 0.43,
                    size: compact ? 38 : 58,
                  ),
                  _positionedNode(
                    left: 0.52,
                    top: 0.43,
                    size: compact ? 48 : 74,
                    central: true,
                  ),
                  _positionedNode(
                    left: 0.89,
                    top: 0.43,
                    size: compact ? 38 : 58,
                    endNode: true,
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 27,
                    child: _darkShimmer(
                      child: Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          _routeNodeLabel(
                            align: CrossAxisAlignment.start,
                          ),
                          _routeNodeLabel(
                            align: CrossAxisAlignment.center,
                          ),
                          _routeNodeLabel(
                            align: CrossAxisAlignment.end,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _darkShimmer(
                      child: Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          _block(
                            55, 7,
                            radius: 4,
                            color: const Color(0xFF647FAE),
                          ),
                          _block(
                            70, 7,
                            radius: 4,
                            color: const Color(0xFF647FAE),
                          ),
                          _block(
                            38, 7,
                            radius: 4,
                            color: const Color(0xFF647FAE),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _positionedNode({
    required double left,
    required double top,
    required double size,
    bool central = false,
    bool endNode = false,
  }) {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              Positioned(
                left: constraints.maxWidth * left - size / 2,
                top: constraints.maxHeight * top - size / 2,
                child: _routeNode(
                  size: size,
                  central: central,
                  endNode: endNode,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _routeNode({
    required double size,
    bool central = false,
    bool endNode = false,
  }) {
    final accent = endNode
        ? const Color(0xFF38D9AA)
        : const Color(0xFF59CFFF);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF1B477F),
        shape: BoxShape.circle,
        border: Border.all(
          color: accent,
          width: central ? 2.5 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.18),
            blurRadius: central ? 18 : 10,
            spreadRadius: central ? 3 : 1,
          ),
        ],
      ),
      child: Container(
        width: central ? 7 : 12,
        height: central ? 7 : 12,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _routeNodeLabel({
    required CrossAxisAlignment align,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        _block(
          align == CrossAxisAlignment.center ? 74 : 66,
          10,
          radius: 5,
        ),
        const Gap(7),
        _block(
          align == CrossAxisAlignment.center ? 90 : 76,
          8,
          radius: 4,
          color: const Color(0xFF718AB4),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Metric cards
  // ---------------------------------------------------------------------------

  Widget _buildMetricCards(double width) {
    final columns = width >= 1250
        ? 5
        : width >= 850
        ? 3
        : width >= 540
        ? 2
        : 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 14.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) /
                columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: List.generate(
            5,
                (index) => SizedBox(
              width: cardWidth,
              height: 138,
              child: _buildMetricCard(index),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetricCard(int index) {
    final iconColors = <Color>[
      const Color(0xFFDCEBFF),
      const Color(0xFFDFF5FC),
      const Color(0xFFECE7FF),
      const Color(0xFFDDF5EC),
      const Color(0xFFFFF0DB),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(17, 17, 15, 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x070D3970),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: _lightShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _block(62, 9, radius: 5),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconColors[index],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: _block(
                      14, 14,
                      radius: 5,
                      color: const Color(0xFFC4D7EA),
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            _block(
              index == 3 ? 112 : 27,
              index == 3 ? 24 : 13,
              radius: 6,
            ),
            const Gap(11),
            _block(
              index == 3 ? 132 : 120,
              8,
              radius: 4,
              color: const Color(0xFFE0E9F3),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Device test strip
  // ---------------------------------------------------------------------------

  Widget _buildDeviceTestStrip(double width) {
    final compact = width < 900;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFD3E7FC),
        ),
      ),
      child: _lightShimmer(
        child: compact
            ? Wrap(
          spacing: 14,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _block(17, 17, radius: 5),
            _block(160, 9, radius: 5),
            _block(48, 8, radius: 4),
            _block(48, 8, radius: 4),
            _block(112, 8, radius: 4),
            _block(66, 9, radius: 5),
          ],
        )
            : Row(
          children: [
            _block(17, 17, radius: 5),
            const Gap(14),
            _block(190, 9, radius: 5),
            const Gap(20),
            _block(48, 8, radius: 4),
            const Gap(18),
            _block(48, 8, radius: 4),
            const Gap(18),
            _block(116, 8, radius: 4),
            const Gap(22),
            _block(70, 9, radius: 5),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Lower dashboard panels
  // ---------------------------------------------------------------------------

  Widget _buildLowerPanels(double width) {
    final columns = width >= 900 ? 2 : 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 16.0;
        final itemWidth = columns == 2
            ? (constraints.maxWidth - gap) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
              width: itemWidth,
              height: 190,
              child: _buildLowerPanel(),
            ),
            SizedBox(
              width: itemWidth,
              height: 190,
              child: _buildLowerPanel(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLowerPanel() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: _lightShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _block(125, 11, radius: 5),
                const Spacer(),
                _block(24, 24, radius: 8),
              ],
            ),
            const Gap(22),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _chartBar(42),
                  _chartBar(76),
                  _chartBar(54),
                  _chartBar(95),
                  _chartBar(64),
                  _chartBar(82),
                  _chartBar(48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chartBar(double height) {
    return Container(
      width: 20,
      height: height,
      decoration: const BoxDecoration(
        color: Color(0xFFDCE9F7),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(5),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Shimmer and placeholder helpers
  // ---------------------------------------------------------------------------

  Widget _lightShimmer({required Widget child}) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFDDE7F2),
      highlightColor: Colors.white,
      period: const Duration(milliseconds: 1450),
      child: child,
    );
  }

  Widget _darkShimmer({required Widget child}) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF456394),
      highlightColor: const Color(0xFF8DA9D0),
      period: const Duration(milliseconds: 1450),
      child: child,
    );
  }

  Widget _block(
      double width,
      double height, {
        double radius = 8,
        Color color = const Color(0xFFDDE7F2),
      }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _circle(
      double size, {
        Color color = _muted,
      }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Background route grid
// -----------------------------------------------------------------------------

class _HeroGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0x16FFFFFF)
      ..strokeWidth = 1;

    const step = 44.0;

    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        gridPaint,
      );
    }

    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        gridPaint,
      );
    }

    final ringPaint = Paint()
      ..color = const Color(0x16A9D9FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final center = Offset(
      size.width * 0.86,
      size.height * 0.08,
    );

    for (final radius in [
      85.0,
      125.0,
      165.0,
      205.0,
    ]) {
      canvas.drawCircle(center, radius, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// Encrypted route path
// -----------------------------------------------------------------------------

class _RoutePathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(
        size.width * 0.13,
        size.height * 0.43,
      )
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.13,
        size.width * 0.34,
        size.height * 0.76,
        size.width * 0.52,
        size.height * 0.43,
      )
      ..cubicTo(
        size.width * 0.66,
        size.height * 0.20,
        size.width * 0.78,
        size.height * 0.23,
        size.width * 0.89,
        size.height * 0.43,
      );

    final glow = Paint()
      ..color = const Color(0x6655D8FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        7,
      );

    canvas.drawPath(path, glow);

    final route = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF5BCBFF),
          Color(0xFF60E4D0),
          Color(0xFF3AD4AA),
        ],
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, route);

    final nodeLine = Paint()
      ..color = const Color(0x406FC9FF)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (final x in [0.13, 0.52, 0.89]) {
      canvas.drawLine(
        Offset(size.width * x, size.height * 0.56),
        Offset(size.width * x, size.height * 0.78),
        nodeLine,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}