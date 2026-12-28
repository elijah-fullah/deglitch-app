import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:get/get.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/language_controller.dart';
import '../../../../services/push_notification_service.dart';

/// DēGlitch Profile & Settings screen.
///
/// IMPORTANT: pass [onLocaleChanged] from the app-level LocaleController.
/// That lets Flutter rebuild every screen with the selected language and saves
/// the choice across app restarts. A screen-local String change is not sufficient.
class SuperMobileProfile extends StatefulWidget {
  const SuperMobileProfile({
    super.key,
    this.onLocaleChanged,
    this.onAccountInformation,
    this.onActivityPreferences,
    this.onNetworkProfiles,
    this.onSecurityPrivacy,
    this.onHelpSupport,
    this.onAbout,
    this.onLogout,
  });

  final Future<void> Function(Locale locale)? onLocaleChanged;
  final VoidCallback? onAccountInformation;
  final VoidCallback? onActivityPreferences;
  final VoidCallback? onNetworkProfiles;
  final VoidCallback? onSecurityPrivacy;
  final VoidCallback? onHelpSupport;
  final VoidCallback? onAbout;
  final VoidCallback? onLogout;

  @override
  State<SuperMobileProfile> createState() => _SuperMobileProfileState();
}

class _SuperMobileProfileState extends State<SuperMobileProfile> {
  static const Color _blue = Color(0xFF0878F9);
  static const Color _deepBlue = Color(0xFF12447F);
  static const Color _mutedBlue = Color(0xFF7193B7);
  static const Color _page = Color(0xFFF3F8FD);
  static const Color _line = Color(0xFFDDEBFA);
  static const Color _red = Color(0xFFE64F5A);

  void _showMessage(String message) {
    Fluttertoast.showToast(
      msg: DgUiText.translate(context, message),
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 3,
      backgroundColor: red,
      textColor: Colors.white,
      fontSize: 14.0,
    );
  }

  void _navigate(VoidCallback? callback, String routeName) {
    if (callback != null) {
      callback();
    } else {
      context.goNamed(routeName);
    }
  }

  Future<void> _confirmLogout(AppLocalizations l) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: background,
        title: DgText(l.logOutQuestion),
        content: DgText(l.logoutPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: deepBlue),
            child: DgText(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: _red),
            child: DgText(l.logOut),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (widget.onLogout != null) {
      widget.onLogout!();
      return;
    }

    try {
      await PushNotificationService.instance.unregisterCurrentInstallation();
      await FirebaseAuth.instance.signOut();
      if (mounted) context.go('/auth-checker');
    } catch (_) {
      if (mounted) _showMessage(l.errorTryAgain);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final currentLanguage = LanguageController.languageLabel(
      Localizations.localeOf(context),
    );

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: DgText(
          l.profileAndSettings,
          style: const TextStyle(
            color: _deepBlue,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _buildProfileCard(),
            const Gap(12),
            _SettingsRow(
              icon: Icons.person_outline_rounded,
              title: l.accountInformation,
              onTap: () => _navigate(
                widget.onAccountInformation,
                'super-mobile-account-information',
              ),
            ),
            _SettingsRow(
              icon: Icons.lock_outline_rounded,
              title: DgUiText.translate(context, 'Change Password'),
              onTap: () => context.pushNamed('super-mobile-change-password'),
            ),
            _SettingsRow(
              icon: Icons.language_rounded,
              title: l.language,
              trailingText: currentLanguage,
              onTap: () => context.pushNamed('super-mobile-language'),
            ),
            _SettingsRow(
              icon: Icons.sports_esports_outlined,
              title: l.activityPreferences,
              onTap: () => _navigate(
                widget.onActivityPreferences,
                'super-mobile-activity-preferences',
              ),
            ),
            _SettingsRow(
              icon: Icons.settings_ethernet_rounded,
              title: l.networkProfiles,
              onTap: () => _navigate(
                widget.onNetworkProfiles,
                'super-mobile-network-profiles',
              ),
            ),
            _SettingsRow(
              icon: Icons.shield_outlined,
              title: l.securityAndPrivacy,
              onTap: () => _navigate(
                widget.onSecurityPrivacy,
                'super-mobile-security-privacy',
              ),
            ),
            _SettingsRow(
              icon: Icons.help_outline_rounded,
              title: l.helpAndSupport,
              onTap: () =>
                  _navigate(widget.onHelpSupport, 'super-mobile-help-support'),
            ),
            Obx(() {
              final role = Get.find<AuthController>().myUser.value.role;
              final normalized = (role ?? '').toLowerCase().replaceAll(
                RegExp(r'[^a-z0-9]'),
                '',
              );
              if (!{'super', 'superadmin', 'superuser'}.contains(normalized)) {
                return const SizedBox.shrink();
              }
              return _SettingsRow(
                icon: Icons.support_agent_rounded,
                title: DgUiText.translate(context, 'Support Reports'),
                onTap: () => context.pushNamed('super-mobile-support-reports'),
              );
            }),
            _SettingsRow(
              icon: Icons.info_outline_rounded,
              title: l.aboutDeGlitch,
              onTap: () =>
                  _navigate(widget.onAbout, 'super-mobile-about-deglitch'),
            ),
            const Gap(18),
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: () => _confirmLogout(l),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _red,
                  backgroundColor: const Color(0xFFFFF9FA),
                  side: const BorderSide(color: Color(0xFFFFD6DA), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: DgText(l.logOut),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Obx(() {
      final profile = Get.find<AuthController>().myUser.value;
      final fullName = '${profile.firstName ?? ''} ${profile.lastName ?? ''}'
          .trim();
      final displayName = fullName.isEmpty
          ? (profile.username ?? 'DēGlitch user')
          : fullName;
      final email = profile.email ?? '';
      final accountType = profile.accountType ?? 'free';
      final photo = profile.pic;
      final personalDetails = [
        if ((profile.country ?? '').trim().isNotEmpty) profile.country!.trim(),
        if ((profile.phone ?? '').trim().isNotEmpty) profile.phone!.trim(),
      ].join(' · ');
      return Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _line),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A2D75B7),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: deepBlue, width: 2),
                color: const Color(0xFFE0F0FF),
              ),
              child: ClipOval(
                child: photo != null && photo.startsWith('http')
                    ? Image.network(
                        photo,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _avatarFallback(displayName),
                      )
                    : _avatarFallback(displayName),
              ),
            ),
            const Gap(13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DgText(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _deepBlue,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Gap(4),
                  DgText(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _mutedBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (personalDetails.isNotEmpty) ...[
                    const Gap(3),
                    DgText(
                      personalDetails,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _mutedBlue, fontSize: 10),
                    ),
                  ],
                  const Gap(8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _blue,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                        const Gap(5),
                        DgText(
                          DgUiText.accountTypeLabel(context, accountType),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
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
      );
    });
  }

  Widget _avatarFallback(String displayName) {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final initials = parts.isEmpty
        ? 'D'
        : parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
              .toUpperCase();
    return Container(
      width: 56,
      height: 56,
      color: const Color(0xFFE0F0FF),
      alignment: Alignment.center,
      child: DgText(
        initials,
        style: const TextStyle(
          color: _blue,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
  });
  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  static const Color _deepBlue = Color(0xFF12447F);
  static const Color _mutedBlue = Color(0xFF7193B7);
  static const Color _line = Color(0xFFE0EDF9);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line.withValues(alpha: 0.75)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: _deepBlue, size: 20),
                const Gap(14),
                Expanded(
                  child: DgText(
                    title,
                    style: const TextStyle(
                      color: _deepBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  DgText(
                    trailingText!,
                    style: const TextStyle(
                      color: _mutedBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Gap(6),
                ],
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _mutedBlue,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
