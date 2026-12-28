import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/language_controller.dart';
import 'enduser_web_settings_components.dart';

class _WebLanguageChoice {
  const _WebLanguageChoice(this.locale, this.flag, this.label);

  final Locale locale;
  final String flag;
  final String label;
}

/// Browser-specific language settings screen. Language persistence remains
/// delegated to the same LanguageController callback used by the mobile page.
class EndUserWebLanguageSettings extends StatefulWidget {
  const EndUserWebLanguageSettings({
    super.key,
    required this.onSave,
  });

  final Future<void> Function(Locale locale) onSave;

  @override
  State<EndUserWebLanguageSettings> createState() =>
      _EndUserWebLanguageSettingsState();
}

class _EndUserWebLanguageSettingsState
    extends State<EndUserWebLanguageSettings> {
  static const _languages = <_WebLanguageChoice>[
    _WebLanguageChoice(Locale('en'), '🇺🇸', 'English'),
    _WebLanguageChoice(
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      '🇨🇳',
      '简体中文',
    ),
    _WebLanguageChoice(Locale('es'), '🇪🇸', 'Español'),
    _WebLanguageChoice(Locale('fr'), '🇫🇷', 'Français'),
    _WebLanguageChoice(Locale('ru'), '🇷🇺', 'Русский'),
    _WebLanguageChoice(Locale('kri'), '🇸🇱', 'Krio'),
  ];

  late Locale _selected = Localizations.localeOf(context);
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return WebDgPageScaffold(
      title: DgUiText.translate(context, 'Language Settings'),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WebDgPanel(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: WebDgColors.paleBlue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.translate_rounded,
                      color: WebDgColors.blue,
                      size: 25,
                    ),
                  ),
                  const Gap(14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DgText(
                          DgUiText.translate(
                            context,
                            'Choose Your Language',
                          ),
                          style: const TextStyle(
                            color: WebDgColors.deepBlue,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Gap(5),
                        DgText(
                          DgUiText.translate(
                            context,
                            'Select your preferred language. You can change this anytime.',
                          ),
                          style: const TextStyle(
                            color: WebDgColors.mutedBlue,
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  WebDgStatusPill(
                    DgUiText.translate(context, '6 languages'),
                    color: WebDgColors.blue,
                  ),
                ],
              ),
            ),
            const WebDgSectionHeading('Available languages'),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 850
                    ? 3
                    : constraints.maxWidth >= 560
                        ? 2
                        : 1;
                const spacing = 12.0;
                final itemWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) /
                        columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: _languages.map((entry) {
                    final selected =
                        LanguageController.localeTag(_selected) ==
                            LanguageController.localeTag(entry.locale);

                    return SizedBox(
                      width: itemWidth,
                      child: _LanguageOptionCard(
                        entry: entry,
                        selected: selected,
                        enabled: !_saving,
                        onTap: () {
                          setState(() => _selected = entry.locale);
                        },
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const Gap(18),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 190,
                child: WebDgPrimaryButton(
                  label: DgUiText.translate(context, 'Save language'),
                  icon: Icons.check_rounded,
                  isLoading: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ),
            ),
            const Gap(16),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    try {
      await widget.onSave(_selected);
      if (mounted) Navigator.of(context).maybePop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: DgText('Could not save language: $error'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: red,
              duration: const Duration(seconds: 3),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.entry,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final _WebLanguageChoice entry;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFEAF5FF) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? const Color(0xFF9DCCF7)
                  : WebDgColors.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: WebDgColors.line),
                ),
                child: Text(
                  entry.flag,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const Gap(12),
              Expanded(
                child: DgText(
                  entry.label,
                  style: TextStyle(
                    color: selected
                        ? WebDgColors.blue
                        : WebDgColors.deepBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected
                    ? WebDgColors.blue
                    : const Color(0xFFB8CFE5),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
