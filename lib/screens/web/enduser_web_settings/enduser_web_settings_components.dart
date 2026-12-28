import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/dg_ui_text.dart';

/// Shared visual tokens used by the DēGlitch secondary settings screens.
abstract final class WebDgColors {
  static const blue = Color(0xFF0878F9);
  static const deepBlue = Color(0xFF12447F);
  static const mutedBlue = Color(0xFF7193B7);
  static const page = Color(0xFFF3F8FD);
  static const line = Color(0xFFDDEBFA);
  static const paleBlue = Color(0xFFEAF5FF);
  static const green = Color(0xFF10A879);
  static const red = Color(0xFFE64F5A);
  static const amber = Color(0xFFE9A23B);
}

class WebDgPageScaffold extends StatelessWidget {
  const WebDgPageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(28, 16, 28, 36),
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.showBackButton = true,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final EdgeInsets padding;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final contentPadding = EdgeInsets.fromLTRB(
      width < 900 ? 18 : padding.left,
      padding.top,
      width < 900 ? 18 : padding.right,
      padding.bottom,
    );
    return Scaffold(
      backgroundColor: WebDgColors.page,
      appBar: AppBar(
        backgroundColor: WebDgColors.page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 58,
        automaticallyImplyLeading: false,
        leading: showBackButton
            ? IconButton(
          tooltip: DgUiText.translate(context, 'Back'),
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
          ),
          color: WebDgColors.deepBlue,
        )
            : null,
        title: DgText(
          title,
          style: const TextStyle(
            color: WebDgColors.deepBlue,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: actions,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1480),
            child: SizedBox.expand(
              child: Padding(padding: contentPadding, child: child),
            ),
          ),
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
    );
  }
}

class WebDgSectionHeading extends StatelessWidget {
  const WebDgSectionHeading(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: DgText(
            title.toUpperCase(),
            style: const TextStyle(
              color: WebDgColors.deepBlue,
              fontSize: 12,
              letterSpacing: 0.7,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

class WebDgPanel extends StatelessWidget {
  const WebDgPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: WebDgColors.line),
      boxShadow: const [
        BoxShadow(
          color: Color(0x080F4380),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class WebDgSettingsTile extends StatelessWidget {
  const WebDgSettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: WebDgColors.paleBlue,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFCFE8FF)),
              ),
              child: Icon(icon, color: WebDgColors.blue, size: 22),
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DgText(
                    title,
                    style: const TextStyle(
                      color: WebDgColors.deepBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const Gap(3),
                    DgText(
                      subtitle!,
                      style: const TextStyle(
                        color: WebDgColors.mutedBlue,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (showChevron) ...[
              if (trailing != null) const Gap(4),
              const Icon(
                Icons.chevron_right_rounded,
                color: WebDgColors.mutedBlue,
                size: 22,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class WebDgPrimaryButton extends StatelessWidget {
  const WebDgPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 50,
    child: FilledButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? SpinKitChasingDots(
            color: background,
            size: 20,
          )
          : Icon(icon ?? Icons.check_rounded, size: 19),
      label: DgText(
        label,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: WebDgColors.blue,
        foregroundColor: Colors.white,
        disabledBackgroundColor: WebDgColors.blue.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}

class WebDgOutlineButton extends StatelessWidget {
  const WebDgOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.foregroundColor = WebDgColors.blue,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 48,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.arrow_forward_rounded, size: 18),
      label: DgText(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: foregroundColor,
        side: BorderSide(color: foregroundColor.withValues(alpha: 0.24)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
  );
}

class WebDgStatusPill extends StatelessWidget {
  const WebDgStatusPill(this.label, {super.key, this.color = WebDgColors.green});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.11),
      borderRadius: BorderRadius.circular(999),
    ),
    child: DgText(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
    ),
  );
}

class WebDgEmptyState extends StatelessWidget {
  const WebDgEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: const BoxDecoration(
              color: WebDgColors.paleBlue,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: WebDgColors.blue),
          ),
          const Gap(15),
          DgText(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: WebDgColors.deepBlue,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Gap(8),
          DgText(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: WebDgColors.mutedBlue,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          if (action != null) ...[const Gap(18), action!],
        ],
      ),
    ),
  );
}

void webDgShowMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: DgText(DgUiText.translate(context, message)),
        backgroundColor: deepBlue,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(18),
      ),
    );
}

void webDgShowMessageError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: DgText(DgUiText.translate(context, message)),
        backgroundColor: red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(18),
      ),
    );
}
