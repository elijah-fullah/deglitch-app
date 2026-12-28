import 'package:flutter/material.dart';

/// Responsive breakpoints shared by the web/tablet and phone shells.
/// These thresholds are based on the available layout width, so browser
/// resizing, split-screen and native tablet orientations work automatically.
abstract final class DgBreakpoints {
  static const double mobileMax = 599;
  static const double tabletMax = 1159;
  static const double webMin = 1160;
}

class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.mobileScaffold,
    required this.tabletScaffold,
    required this.webScaffold,
  });

  final Widget mobileScaffold;
  final Widget tabletScaffold;
  final Widget webScaffold;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 600) return mobileScaffold;
        if (width < 1160) return tabletScaffold;
        return webScaffold;
      },
    );
  }
}
