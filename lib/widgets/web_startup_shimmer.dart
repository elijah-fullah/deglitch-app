import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import 'web_dashboard_shimmer.dart';

/// Full wide-screen workspace skeleton shown before the desktop/web router
/// is ready. The dashboard content uses [WebDashboardShimmer]; this widget
/// adds the desktop sidebar, top bar and compact navigation around it.
class WebStartupShimmer extends StatelessWidget {
  const WebStartupShimmer({super.key});

  static const _page = Color(0xFFF3F8FD);
  static const _line = Color(0xFFDCE8F6);
  static const _muted = Color(0xFF7889A8);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final narrow = width < 700;
        final compactRail = width >= 700 && width < 1160;

        if (narrow) {
          return _buildNarrowWorkspace();
        }

        return Scaffold(
          backgroundColor: _page,
          body: Row(
            children: [
              _buildSidebar(compact: compactRail),
              Expanded(
                child: Column(
                  children: [
                    _buildTopbar(compact: compactRail),
                    const Expanded(child: WebDashboardShimmer()),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNarrowWorkspace() {
    return Scaffold(
      backgroundColor: _page,
      body: Column(
        children: [
          _buildTopbar(compact: true, narrow: true),
          const Expanded(child: WebDashboardShimmer()),
          Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: _line)),
            ),
            child: _shellShimmer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(
                  5,
                  (_) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _box(21, 21, radius: 7),
                      const SizedBox(height: 6),
                      _box(28, 5, radius: 4),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar({required bool compact}) {
    return Container(
      width: compact ? 76 : 248,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: _line)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 102,
            child: Center(
              child: _shellShimmer(
                child: compact
                    ? _box(36, 36, radius: 10)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _box(36, 34, radius: 9),
                          const SizedBox(width: 10),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _box(112, 15, radius: 5),
                              const SizedBox(height: 7),
                              _box(94, 6, radius: 4),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const Divider(height: 1, color: _line),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 14),
              child: _shellShimmer(
                child: ListView(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 22),
                  children: [
                    if (!compact) ...[
                      _box(92, 7, radius: 4, color: const Color(0xFFC7D5E6)),
                      const SizedBox(height: 15),
                    ],
                    for (int i = 0; i < 7; i++) ...[
                      _navItem(compact: compact, selected: i == 0),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 14),
                    if (!compact) ...[
                      _box(135, 7, radius: 4, color: const Color(0xFFC7D5E6)),
                      const SizedBox(height: 14),
                    ],
                    for (int i = 0; i < 3; i++) ...[
                      _navItem(compact: compact),
                      const SizedBox(height: 8),
                    ],
                    if (!compact) ...[
                      const SizedBox(height: 14),
                      _box(70, 7, radius: 4, color: const Color(0xFFC7D5E6)),
                      const SizedBox(height: 14),
                      for (int i = 0; i < 3; i++) ...[
                        _navItem(compact: false),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (!compact)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: _shellShimmer(
                child: Container(
                  height: 94,
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F7FD),
                    border: Border.all(color: _line),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _box(116, 9, radius: 5),
                      const SizedBox(height: 10),
                      _box(180, 6, radius: 4),
                      const SizedBox(height: 7),
                      _box(150, 6, radius: 4),
                      const SizedBox(height: 7),
                      _box(166, 6, radius: 4),
                    ],
                  ),
                ),
              ),
            ),
          if (!compact)
            Container(
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: _line)),
              ),
              child: _shellShimmer(
                child: Row(
                  children: [
                    _box(36, 36, radius: 18),
                    const SizedBox(width: 9),
                    Expanded(child: _box(100, 9, radius: 5)),
                    const SizedBox(width: 9),
                    _box(17, 17, radius: 5),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _navItem({required bool compact, bool selected = false}) {
    return Container(
      height: 43,
      padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 11),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFE5F2FF) : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        border: selected
            ? const Border(left: BorderSide(color: Color(0xFF48B7F2), width: 3))
            : null,
      ),
      child: Row(
        mainAxisAlignment:
            compact ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          _box(19, 19, radius: 5),
          if (!compact) ...[
            const SizedBox(width: 11),
            Expanded(child: _box(selected ? 105 : 122, 8, radius: 4)),
          ],
        ],
      ),
    );
  }

  Widget _buildTopbar({required bool compact, bool narrow = false}) {
    return Container(
      height: compact ? 62 : 74,
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 30),
      decoration: const BoxDecoration(
        color: Color(0xFFF9FBFE),
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: _shellShimmer(
        child: Row(
          children: [
            _box(70, 9, radius: 5),
            const SizedBox(width: 12),
            _box(7, 12, radius: 4),
            const SizedBox(width: 12),
            _box(72, 9, radius: 5),
            const Spacer(),
            if (!compact) ...[
              Container(
                width: 200,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _line),
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 12),
                child: _box(110, 8, radius: 4),
              ),
              const SizedBox(width: 18),
            ],
            _box(20, 20, radius: 10),
            const SizedBox(width: 18),
            Stack(
              clipBehavior: Clip.none,
              children: [
                _box(20, 20, radius: 10),
                Positioned(
                  top: -2,
                  right: -1,
                  child: _box(7, 7, radius: 4, color: const Color(0xFFE9A43A)),
                ),
              ],
            ),
            const SizedBox(width: 18),
            _box(36, 36, radius: 18),
            if (!narrow) ...[
              const SizedBox(width: 10),
              _box(74, 9, radius: 5),
            ],
          ],
        ),
      ),
    );
  }

  Widget _shellShimmer({required Widget child}) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFDDE7F2),
      highlightColor: Colors.white,
      period: const Duration(milliseconds: 1450),
      child: child,
    );
  }

  Widget _box(
    double width,
    double height, {
    double radius = 7,
    Color color = _muted,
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
}
