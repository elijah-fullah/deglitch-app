import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:de_glitch/screens/web/enduser_web_settings/enduser_web_settings_components.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../services/dg_ui_text.dart';

/// About screen for product identity, version, key areas and policy destinations.
/// Platform names describe the intended product scope, not verified releases.
class EndUserWebAboutDeGlitch extends StatefulWidget {
  const EndUserWebAboutDeGlitch({
    super.key,
    this.appVersion,
    this.buildNumber,
    this.onPrivacyPolicy,
    this.onTermsOfUse,
    this.onOpenSourceLicenses,
    this.onWebsite,
  });

  /// Optional explicit override. Normally the installed web build is used.
  final String? appVersion;

  /// Optional explicit override. Normally the installed web build is used.
  final String? buildNumber;

  final VoidCallback? onPrivacyPolicy;
  final VoidCallback? onTermsOfUse;
  final VoidCallback? onOpenSourceLicenses;
  final VoidCallback? onWebsite;

  @override
  State<EndUserWebAboutDeGlitch> createState() => _EndUserWebAboutDeGlitchState();
}

class _EndUserWebAboutDeGlitchState extends State<EndUserWebAboutDeGlitch> {
  late final Future<PackageInfo> _packageInfoFuture;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _aboutConfigStream;

  @override
  void initState() {
    super.initState();

    _packageInfoFuture = PackageInfo.fromPlatform();

    _aboutConfigStream = FirebaseFirestore.instance
        .collection('app_config')
        .doc('mobile_about')
        .snapshots();
  }

  String? _nonEmptyString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }

    return null;
  }

  void _open(BuildContext context, String title, VoidCallback? callback) {
    if (callback != null) {
      callback();
    } else {
      webDgShowMessage(
        context,
        '$title is ready to connect to your information page.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: _packageInfoFuture,
      builder: (context, packageSnapshot) {
        final packageInfo = packageSnapshot.data;

        final version =
            _nonEmptyString(widget.appVersion) ??
                _nonEmptyString(packageInfo?.version) ??
                'Unavailable';

        final build =
            _nonEmptyString(widget.buildNumber) ??
                _nonEmptyString(packageInfo?.buildNumber) ??
                'Unavailable';

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _aboutConfigStream,
          builder: (context, snapshot) {
            final raw = snapshot.data?.data();

            final data = raw != null && raw['published'] == true
                ? raw
                : const <String, dynamic>{};

            // Firestore is only used for release notes.
            final releaseNotes = _nonEmptyString(data['releaseNotes']);

            return WebDgPageScaffold(
              title: DgUiText.translate(context, 'About DēGlitch'),
              child: ListView(
                children: [
                  const SizedBox(height: 8),

                  // Product header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 26, 20, 23),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFFFF), // Pure white
                          Color(0xFFF4F9FF), // Ice white
                          Color(0xFFEAF3FF), // Soft blue-white
                          Color(0xFFF5F1FF), // Very light lavender
                        ],
                        stops: [0.0, 0.35, 0.70, 1.0],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFDCE9F8),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF527EB8).withValues(alpha: 0.10),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Official DēGlitch symbol
                        SizedBox(
                          width: 88,
                          height: 78,
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),

                        const Gap(14),

                        // Official DēGlitch wordmark
                        Image.asset(
                          'assets/images/logo_name.png',
                          width: 235,
                          height: 43,
                          fit: BoxFit.contain,
                        ),

                        const Gap(12),

                        const DgText(
                          'Smarter Connectivity. Safer Tomorrow.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF263F68),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Version badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFEAF4FF),
                                Color(0xFFF8F5FF),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFFD5E5FA),
                            ),
                          ),
                          child: DgText(
                            'Version $version  ·  $build',
                            style: const TextStyle(
                              color: Color(0xFF174A91),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Purpose
                  const WebDgSectionHeading('Our purpose'),
                  const WebDgPanel(
                    child: DgText(
                      'DēGlitch is a context-aware adaptive connectivity project designed to help users understand connection quality and choose appropriate connectivity settings based on available network conditions, device constraints and activity preferences.',
                      style: TextStyle(
                        color: WebDgColors.deepBlue,
                        fontSize: 13,
                        height: 1.55,
                      ),
                    ),
                  ),

                  // Release notes
                  if (releaseNotes != null) ...[
                    const WebDgSectionHeading('Latest release notes'),
                    WebDgPanel(
                      child: DgText(
                        releaseNotes,
                        style: const TextStyle(
                          color: WebDgColors.deepBlue,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],

                  if (snapshot.hasError || packageSnapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.only(top: 7),
                      child: DgText(
                        'Some app information could not be loaded. Showing the information available from this build.',
                        style: TextStyle(
                          color: WebDgColors.mutedBlue,
                          fontSize: 10,
                        ),
                      ),
                    ),

                  // Core areas
                  const WebDgSectionHeading('Core areas'),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns =
                      constraints.maxWidth >= 940 ? 2 : 1;

                      final itemWidth =
                          (constraints.maxWidth -
                              (columns == 2 ? 14 : 0)) /
                              columns;

                      return Wrap(
                        spacing: 14,
                        runSpacing: 10,
                        children: [
                          SizedBox(
                            width: itemWidth,
                            child: _AboutFeature(
                              icon: Icons.alt_route_rounded,
                              title: DgUiText.translate(
                                context,
                                'Adaptive connectivity',
                              ),
                              subtitle:
                              'Recommendations based on available context and measurements.',
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _AboutFeature(
                              icon: Icons.monitor_heart_outlined,
                              title: DgUiText.translate(
                                context,
                                'Network health and diagnostics',
                              ),
                              subtitle: DgUiText.translate(
                                context,
                                'Connection indicators and guided troubleshooting.',
                              ),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _AboutFeature(
                              icon: Icons.person_pin_circle_outlined,
                              title: DgUiText.translate(
                                context,
                                'Activity and network profiles',
                              ),
                              subtitle:
                              'Preference presets for different activities and environments.',
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _AboutFeature(
                              icon: Icons.shield_outlined,
                              title: DgUiText.translate(
                                context,
                                'Security and privacy controls',
                              ),
                              subtitle: DgUiText.translate(
                                context,
                                'User-facing controls designed around data minimization.',
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  // Platform scope
                  const WebDgSectionHeading('Intended platform scope'),
                  WebDgPanel(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [
                        _PlatformChip(
                          icon: Icons.phone_android_rounded,
                          label: 'Android',
                        ),
                        _PlatformChip(
                          icon: Icons.phone_iphone_rounded,
                          label: 'iOS',
                        ),
                        _PlatformChip(
                          icon: Icons.laptop_mac_rounded,
                          label: 'macOS',
                        ),
                        _PlatformChip(
                          icon: Icons.window_rounded,
                          label: 'Windows',
                        ),
                        _PlatformChip(
                          icon: Icons.terminal_rounded,
                          label: 'Linux',
                        ),
                      ],
                    ),
                  ),

                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: DgText(
                      'Platform availability depends on implementation and verification for each operating system.',
                      style: TextStyle(
                        color: WebDgColors.mutedBlue,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ),

                  // Information and policies
                  const WebDgSectionHeading('Information and policies'),
                  WebDgPanel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        WebDgSettingsTile(
                          icon: Icons.privacy_tip_outlined,
                          title: DgUiText.translate(
                            context,
                            'Privacy policy',
                          ),
                          onTap: () => _open(
                            context,
                            'Privacy policy',
                            widget.onPrivacyPolicy,
                          ),
                        ),
                        const Divider(
                          height: 1,
                          color: WebDgColors.line,
                          indent: 64,
                        ),
                        WebDgSettingsTile(
                          icon: Icons.description_outlined,
                          title: DgUiText.translate(
                            context,
                            'Terms of use',
                          ),
                          onTap: () => _open(
                            context,
                            'Terms of use',
                            widget.onTermsOfUse,
                          ),
                        ),
                        const Divider(
                          height: 1,
                          color: WebDgColors.line,
                          indent: 64,
                        ),
                        WebDgSettingsTile(
                          icon: Icons.code_rounded,
                          title: DgUiText.translate(
                            context,
                            'Open-source licenses',
                          ),
                          onTap: () => _open(
                            context,
                            'Open-source licenses',
                            widget.onOpenSourceLicenses,
                          ),
                        ),
                        const Divider(
                          height: 1,
                          color: WebDgColors.line,
                          indent: 64,
                        ),
                        WebDgSettingsTile(
                          icon: Icons.public_rounded,
                          title: DgUiText.translate(
                            context,
                            'DēGlitch project',
                          ),
                          onTap: () => _open(
                            context,
                            'DēGlitch project',
                            widget.onWebsite,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Center(
                    child: DgText(
                      'Built as a software engineering project',
                      style: TextStyle(
                        color: WebDgColors.mutedBlue,
                        fontSize: 11,
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  const Center(
                    child: DgText(
                      '© DēGlitch',
                      style: TextStyle(
                        color: WebDgColors.mutedBlue,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _AboutFeature extends StatelessWidget {
  const _AboutFeature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return WebDgPanel(
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: WebDgColors.paleBlue,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: WebDgColors.blue,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(
                  title,
                  style: const TextStyle(
                    color: WebDgColors.deepBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                DgText(
                  subtitle,
                  style: const TextStyle(
                    color: WebDgColors.mutedBlue,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatformChip extends StatelessWidget {
  const _PlatformChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: WebDgColors.paleBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WebDgColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 17,
            color: WebDgColors.blue,
          ),
          const SizedBox(width: 6),
          DgText(
            label,
            style: const TextStyle(
              color: WebDgColors.deepBlue,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}