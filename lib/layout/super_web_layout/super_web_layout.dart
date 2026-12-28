import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../auth/auth_checker_logic.dart';
import '../../controllers/auth_controller.dart';
import '../../services/dg_ui_text.dart';
import '../../widgets/deglitch_brand.dart';

/// Independent browser shell for the /super-web route hierarchy.
/// Feature services may be shared, but web navigation and page layouts never
/// route through the native mobile route tree.
class SuperWebLayout extends StatefulWidget {
  const SuperWebLayout({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<SuperWebLayout> createState() => _SuperWebLayoutState();
}

class _SuperWebLayoutState extends State<SuperWebLayout> {
  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF087CF0);
  static const _sky = Color(0xFF48B7F2);
  static const _paper = Color(0xFFF5F9FE);
  static const _line = Color(0xFFDFE9F5);
  static const _muted = Color(0xFF7889A8);
  static const _deep = Color(0xFF14275B);
  String? _hoveredNavKey;

  String _currentPath() {
    return GoRouter.of(context).routeInformationProvider.value.uri.path;
  }

  String _pageTitle(String path) {
    if (path.contains('/super-web/servers')) return 'Servers';
    if (path.contains('/super-web/diagnostics')) return 'Diagnostics';
    if (path.contains('/super-web/history')) return 'Connection history';
    if (path.contains('/super-web/network-profiles')) return 'Network profiles';
    if (path.contains('activity-preferences')) return 'Activity preferences';
    if (path.contains('security-privacy')) return 'Privacy & security';
    if (path.contains('help-support')) return 'Help & Support';
    if (path.contains('support-reports')) return 'Support reports';
    if (path.contains('account-information')) return 'Account information';
    if (path.contains('change-password')) return 'Change password';
    if (path.contains('/language')) return 'Language';
    if (path.contains('/about')) return 'About DēGlitch';
    if (path.contains('/super-web/notifications')) return 'Notifications';
    if (path.contains('/super-web/assistant')) return 'AI assistant';
    if (path.contains('/super-web/more')) return 'More tools';
    if (path.contains('/super-web/settings')) return 'Settings';
    return 'Overview';
  }

  bool _isPathActive(String path, String prefix) =>
      path == prefix || path.startsWith('$prefix/');

  void _goBranch(int branch) {
    widget.navigationShell.goBranch(
      branch,
      initialLocation: branch == widget.navigationShell.currentIndex,
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 26, 26, 20),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFEAF5FF),
                            Color(0xFFDCEBFF),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFD5E7FA),
                        ),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        size: 27,
                        color: Color(0xFF0878F9),
                      ),
                    ),

                    const SizedBox(height: 18),

                    DgText(
                      'Sign out of DēGlitch?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        color: const Color(0xFF12447F),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),

                    const SizedBox(height: 9),

                    DgText(
                      'Are you sure you want to sign out? '
                          'You will need to sign in again to access '
                          'your connectivity workspace.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        color: const Color(0xFF7185A4),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.65,
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(
                height: 1,
                color: Color(0xFFDDEBFA),
              ),

              // Footer actions
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop(false);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF7185A4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: DgText(
                        'Cancel',
                        style: GoogleFonts.montserrat(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(dialogContext).pop(true);
                      },
                      icon: const Icon(
                        Icons.logout_rounded,
                        size: 16,
                      ),
                      label: DgText(
                        'Sign out',
                        style: GoogleFonts.montserrat(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFD9515B),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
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
    );

    if (confirmed != true || !mounted) return;

    try {
      // Browser sessions do not register native push installations.
      await FirebaseAuth.instance.signOut();

      if (mounted) {
        context.go(AuthCheckerRoutes.entry);
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFD9515B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: DgText(
            'Could not sign out: $error',
            style: GoogleFonts.montserrat(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
  }

  void _onItemTap(_WebNavItem item) {
    if (item.planned) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DgText(DgUiText.translate(context, 'Subscription management is planned and is not available in this release.')),
            backgroundColor: _deep,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(18),
          ),
        );
      return;
    }
    if (item.branch != null) {
      _goBranch(item.branch!);
      return;
    }
    final path = item.path;
    if (path != null) context.go(path);
  }

  Widget _sidebar({required bool compact, required String currentPath}) {
    final width = compact ? 76.0 : 248.0;
    final workspace = <_WebNavItem>[
      _WebNavItem('Overview', Icons.space_dashboard_rounded, branch: 0),
      _WebNavItem('Servers', Icons.public_rounded, branch: 1),
      _WebNavItem('Diagnostics', Icons.monitor_heart_rounded, branch: 2),
      _WebNavItem(
        'Network profiles',
        Icons.tune_rounded,
        path: '/super-web/network-profiles',
      ),
      _WebNavItem(
        'AI assistant',
        Icons.auto_awesome_rounded,
        path: '/super-web/assistant',
      ),
      _WebNavItem(
        'Activity preferences',
        Icons.sports_esports_rounded,
        path: '/super-web/activity-preferences',
      ),
      _WebNavItem(
        'Connection history',
        Icons.history_rounded,
        path: '/super-web/history',
      ),
    ];
    final account = <_WebNavItem>[
      _WebNavItem(
        'Privacy & security',
        Icons.shield_outlined,
        path: '/super-web/settings/security-privacy',
      ),
      _WebNavItem('Subscription', Icons.workspace_premium_outlined, planned: true),
      _WebNavItem('Settings', Icons.settings_outlined, branch: 3),
    ];
    final support = <_WebNavItem>[
      _WebNavItem(
        'Notifications',
        Icons.notifications_none_rounded,
        path: '/super-web/notifications',
      ),
      _WebNavItem(
        'Help & Support',
        Icons.support_agent_rounded,
        path: '/super-web/settings/help-support',
      ),
      _WebNavItem(
        'Support reports',
        Icons.assignment_outlined,
        path: '/super-web/settings/support-reports',
      ),
    ];

    return Container(
      width: width,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFF5F9FF), Color(0xFFEFF6FF)],
        ),
        border: Border(right: BorderSide(color: _line)),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(compact ? 10 : 19, 18, compact ? 10 : 16, 18),
            child: Row(
              mainAxisAlignment: compact
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                if (!compact) ...[
                  const Gap(11),
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Official DēGlitch symbol
                            Image.asset(
                              'assets/images/logo.png',
                              width: 35,
                              height: 25,
                              fit: BoxFit.contain,
                            ),

                            const Gap(9),

                            // Official DēGlitch wordmark
                            Flexible(
                              child: Image.asset(
                                'assets/images/logo_name.png',
                                width: 120,
                                height: 25,
                                fit: BoxFit.contain,
                                alignment: Alignment.centerLeft,
                              ),
                            ),
                          ],
                        ),
                        Gap(5),
                        DgText(
                          'SMART CONNECTIVITY',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF7F94B7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(compact ? 9 : 14, 8, compact ? 9 : 14, 16),
              children: [
                _navLabel('WORKSPACE', compact),
                for (final item in workspace)
                  _navButton(item, compact, currentPath),
                _navLabel('ACCOUNT & SECURITY', compact),
                for (final item in account)
                  _navButton(item, compact, currentPath),
                _navLabel('SUPPORT', compact),
                for (final item in support)
                  _navButton(item, compact, currentPath),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(compact ? 8 : 14, 0, compact ? 8 : 14, 12),
            child: compact
                ? Tooltip(
                    message: DgUiText.translate(context, kIsWeb
                        ? 'Browser workspace · device VPN is controlled by a supported native client'
                        : 'DēGlitch desktop workspace ready'),
                    child: const SizedBox(
                      width: 32,
                      height: 32,
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xFF18A66A),
                            shape: BoxShape.circle,
                          ),
                          child: Gap(7),
                        ),
                      ),
                    ),
                  )
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F8FE),
                      border: Border.all(color: _line),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.cloud_done_rounded, color: Color(0xFF18A66A), size: 15),
                            Gap(7),
                            DgText(
                              'WORKSPACE READY',
                              style: TextStyle(fontSize: 10, color: _navy, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                        Gap(7),
                        DgText(
                          kIsWeb
                              ? 'Live account data and published gateway health. Device-level VPN controls are available on supported native clients.'
                              : 'Your desktop workspace is ready. Native connection controls depend on the current operating system.',
                          style: TextStyle(fontSize: 10, height: 1.45, color: _muted),
                        ),
                      ],
                    ),
                  ),
          ),
          if (!compact) _profileMini(),
        ],
      ),
    );
  }

  Widget _navLabel(String label, bool compact) {
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 0 : 12, 18, 0, 8),
      child: compact
          ? const Divider(height: 8, color: _line)
          : DgText(
              DgUiText.translate(context, label),
              style: const TextStyle(
                color: Color(0xFF93A4C0),
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
    );
  }

  Widget _navButton(_WebNavItem item, bool compact, String currentPath) {
    final selected = item.branch != null
        ? widget.navigationShell.currentIndex == item.branch
        : item.path != null &&
        _isPathActive(currentPath, item.path!);
    final tooltip = item.planned ? '${item.label} · Planned' : item.label;
    final itemKey = item.path ?? 'branch-${item.branch ?? item.label}';
    final hovered = _hoveredNavKey == itemKey;
    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      curve: Curves.easeOutCubic,
      height: 43,
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 11),
      decoration: BoxDecoration(
        color: selected
            ? const Color(0xFFE3F1FF)
            : hovered
                ? const Color(0xFFEAF3FD)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        border: selected
            ? const Border(left: BorderSide(color: _sky, width: 3))
            : null,
      ),
      child: Row(
        mainAxisAlignment: compact
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          Icon(
            item.icon,
            size: 19,
            color: selected ? const Color(0xFF126DCA) : const Color(0xFF7184A4),
          ),
          if (!compact) ...[
            const Gap(11),
            Expanded(
              child: DgText(
                DgUiText.translate(context, item.label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? const Color(0xFF126DCA) : const Color(0xFF617493),
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            if (item.count != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.count!,
                  style: const TextStyle(fontSize: 9, color: _blue, fontWeight: FontWeight.w700),
                ),
              ),
            if (item.planned)
              const DgText('SOON', style: TextStyle(fontSize: 8, color: _muted, fontWeight: FontWeight.w800)),
          ],
        ],
      ),
    );
    return Tooltip(
      message: DgUiText.translate(context, compact ? tooltip : ''),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onHover: (isHovered) {
            if (!mounted) return;
            setState(() {
              _hoveredNavKey = isHovered ? itemKey : null;
            });
          },
          onTap: () => _onItemTap(item),
          child: content,
        ),
      ),
    );
  }

  Widget _profileMini() {
    if (!Get.isRegistered<AuthController>()) return const SizedBox.shrink();
    return Obx(() {
      final profile = Get.find<AuthController>().myUser.value;
      final name = _displayName(profile.firstName, profile.lastName, profile.username);
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: _line))),
        child: Row(
          children: [
            _avatar(profile.pic, profile.firstName, profile.lastName, profile.username, 35),
            const Gap(9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: _navy, fontWeight: FontWeight.w800)),
                  DgText((profile.accountType ?? 'free').toUpperCase(), style: const TextStyle(fontSize: 9, color: _muted)),
                ],
              ),
            ),
            IconButton(
              tooltip: DgUiText.translate(context, 'Sign out'),
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded, size: 18, color: Color(0xFFD9515B)),
            ),
          ],
        ),
      );
    });
  }

  Widget _avatar(String? photo, String? first, String? last, String? username, double size) {
    final url = photo?.trim() ?? '';
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: url.startsWith('http')
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _initials(first, last, username, size),
              )
            : _initials(first, last, username, size),
      ),
    );
  }

  Widget _initials(String? first, String? last, String? username, double size) {
    final f = (first ?? '').trim();
    final l = (last ?? '').trim();
    final initials = (f.isNotEmpty || l.isNotEmpty)
        ? '${f.isNotEmpty ? f[0] : ''}${l.isNotEmpty ? l[0] : ''}'.toUpperCase()
        : ((username ?? 'D').trim().isNotEmpty ? (username ?? 'D').trim()[0].toUpperCase() : 'D');
    return Container(
      alignment: Alignment.center,
      color: const Color(0xFFE4F2FF),
      child: Text(initials, style: TextStyle(fontSize: size * .34, color: _blue, fontWeight: FontWeight.w800)),
    );
  }

  String _displayName(String? first, String? last, String? username) {
    final fullName = '${first ?? ''} ${last ?? ''}'.trim();
    if (fullName.isNotEmpty) return fullName;
    final name = username?.trim() ?? '';
    return name.isEmpty ? 'DēGlitch user' : name;
  }

  Widget _topbar(String currentPath, bool compact) {
    final title = _pageTitle(currentPath);
    return Container(
      height: compact ? 62 : 74,
      padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 30),
      decoration: const BoxDecoration(
        color: Color(0xFFF9FBFE),
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                const DgText('Workspace', style: TextStyle(fontSize: 12, color: _muted)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.chevron_right_rounded, size: 16, color: _muted),
                ),
                Flexible(
                  child: DgText(
                    DgUiText.translate(context, title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _navy, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          if (!compact) ...[
            SizedBox(
              width: 200,
              height: 36,
              child: TextField(
                readOnly: true,
                onTap: () => _goBranch(1),
                decoration: InputDecoration(
                  hintText: DgUiText.translate(context, 'Search gateways…'),
                  hintStyle: GoogleFonts.montserrat(
                      textStyle: TextStyle(
                        color: deglitchNavy,
                        fontSize: 12,
                      )
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: deglitchNavy,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.9),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _blue, width: 1.4)),
                ),
              ),
            ),
            const Gap(10),
          ],
          IconButton(
            tooltip: DgUiText.translate(context, 'Help and AI assistant'),
            onPressed: () => context.go('/super-web/assistant'),
            icon: const Icon(Icons.help_outline_rounded, color: Color(0xFF52658E)),
          ),
          IconButton(
            tooltip: DgUiText.translate(context, 'Notifications'),
            onPressed: () => context.go('/super-web/notifications'),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.notifications_none_rounded, color: Color(0xFF52658E)),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE9A43A),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (Get.isRegistered<AuthController>())
            Obx(() {
              final profile = Get.find<AuthController>().myUser.value;
              return InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => _goBranch(3),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                  child: Row(
                    children: [
                      _avatar(profile.pic, profile.firstName, profile.lastName, profile.username, 32),
                      if (!compact) ...[
                        const Gap(8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Text(
                            _displayName(profile.firstName, profile.lastName, profile.username),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: _navy, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _bottomNavigation() {
    final destinations = <(String, IconData)>[
      ('Overview', Icons.space_dashboard_rounded),
      ('Servers', Icons.public_rounded),
      ('Diagnostics', Icons.monitor_heart_rounded),
      ('Settings', Icons.settings_outlined),
      ('More', Icons.grid_view_rounded),
    ];
    final currentBranch = widget.navigationShell.currentIndex;
    final branch = currentBranch > 4 ? 4 : currentBranch;
    return NavigationBar(
      height: 68,
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFEAF4FF),
      selectedIndex: branch,
      onDestinationSelected: _goBranch,
      destinations: [
        for (final item in destinations)
          NavigationDestination(
            icon: Icon(item.$2),
            label: DgUiText.translate(context, item.$1),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // The layout follows the actual available width. No device toggle or
        // manual tablet-preview state is shown in the top bar.
        final compactRail = width >= 600 && width < 1160;
        final narrowWeb = width < 600;
        final currentPath = _currentPath();

        final scaffold = Scaffold(
          backgroundColor: _paper,
          body: narrowWeb
              ? Column(
                  children: [
                    _topbar(currentPath, true),
                    Expanded(
                      child: ColoredBox(
                        color: _paper,
                        child: widget.navigationShell,
                      ),
                    ),
                    _bottomNavigation(),
                  ],
                )
              : Row(
                  children: [
                    _sidebar(compact: compactRail, currentPath: currentPath),
                    Expanded(
                      child: Column(
                        children: [
                          _topbar(currentPath, compactRail),
                          Expanded(
                            child: ColoredBox(
                              color: _paper,
                              child: ClipRect(
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 1600,
                                    ),
                                    child: widget.navigationShell,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );

        final themedScaffold = Theme(
          data: Theme.of(context).copyWith(
            textTheme: Theme.of(context).textTheme.apply(
              fontFamily: 'Segoe UI',
            ),
          ),
          child: scaffold,
        );

        if (!compactRail) return themedScaffold;

        // A restrained tablet frame appears automatically at tablet widths;
        // resizing the window is the only way to switch responsive layouts.
        return ColoredBox(
          color: const Color(0xFFDCE7F3),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1080,
                  maxHeight: double.infinity,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFD7E3F0)),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2411274F),
                          blurRadius: 28,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: themedScaffold,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

}

class _WebNavItem {
  const _WebNavItem(
    this.label,
    this.icon, {
    this.branch,
    this.path,
    this.count,
    this.planned = false,
  });

  final String label;
  final IconData icon;
  final int? branch;
  final String? path;
  final String? count;
  final bool planned;
}
