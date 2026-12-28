import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/language_controller.dart';

class _LanguageChoice {
  const _LanguageChoice(this.locale, this.flag, this.label);
  final Locale locale;
  final String flag;
  final String label;
}

class EndUserMobileLanguageSettings extends StatefulWidget {
  const EndUserMobileLanguageSettings({super.key, required this.onSave});
  final Future<void> Function(Locale locale) onSave;
  @override
  State<EndUserMobileLanguageSettings> createState() =>
      _EndUserMobileLanguageSettingsState();
}

class _EndUserMobileLanguageSettingsState
    extends State<EndUserMobileLanguageSettings> {
  static const _blue = Color(0xFF0878F9);
  static const _deep = Color(0xFF12447F);
  static const _muted = Color(0xFF7193B7);
  static const _line = Color(0xFFDCEBFA);
  static const Color _deepBlue = Color(0xFF12447F);
  static const _languages = <_LanguageChoice>[
    _LanguageChoice(Locale('en'), '🇺🇸', 'English'),
    _LanguageChoice(
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      '🇨🇳',
      '简体中文',
    ),
    _LanguageChoice(Locale('es'), '🇪🇸', 'Español'),
    _LanguageChoice(Locale('fr'), '🇫🇷', 'Français'),
    _LanguageChoice(Locale('ru'), '🇷🇺', 'Русский'),
    _LanguageChoice(Locale('kri'), '🇸🇱', 'Krio'),
  ];
  late Locale _selected = Localizations.localeOf(context);
  bool _saving = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF0F7FD),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF0F7FD),
      elevation: 0,
      iconTheme: const IconThemeData(color: _blue),
      leading: IconButton(
        tooltip: DgUiText.translate(context, 'Back'),
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        color: _deepBlue,
      ),
      title: const DgText(
        'Language Settings',
        style: TextStyle(
          color: _deep,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
        children: [
          const DgText(
            'Choose Your Language',
            style: TextStyle(
              color: _deep,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Gap(8),
          const DgText(
            'Select your preferred language. You can change this anytime.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
          ),
          const Gap(22),
          ..._languages.map((entry) {
            final locale = entry.locale;
            final selected =
                LanguageController.localeTag(_selected) ==
                LanguageController.localeTag(locale);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: selected ? const Color(0xFFE4F2FF) : Colors.white,
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: _saving
                      ? null
                      : () => setState(() => _selected = locale),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: selected ? const Color(0xFFB5DFFF) : _line,
                      ),
                    ),
                    child: Row(
                      children: [
                        DgText(
                          entry.flag,
                          style: const TextStyle(fontSize: 21),
                        ),
                        const Gap(13),
                        Expanded(
                          child: DgText(
                            entry.label,
                            style: TextStyle(
                              color: selected ? _blue : _muted,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: selected ? _blue : const Color(0xFFB8CFE5),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const Gap(22),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                shape: const StadiumBorder(),
              ),
              child: _saving
                  ? SpinKitChasingDots(
  color: background,
  size: 30,
  )
                  : const DgText(
                      'Save',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.onSave(_selected);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: DgUiText.translate(context, 'Could not save language: $error'),
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 3,
          backgroundColor: red,
          textColor: Colors.white,
          fontSize: 14.0,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
