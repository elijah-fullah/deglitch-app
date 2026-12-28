import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../services/dg_ui_text.dart';

class EndUserWebSettings extends StatelessWidget {
  const EndUserWebSettings({super.key});

  static const _items = <_WebSettingItem>[
    _WebSettingItem(
      'Account information',
      'Manage your name, email, profile photo and personal details.',
      Icons.manage_accounts_outlined,
      '/enduser-web/settings/account-information',
    ),
    _WebSettingItem(
      'Language',
      'Choose the language used throughout DēGlitch.',
      Icons.language_rounded,
      '/enduser-web/settings/language',
    ),
    _WebSettingItem(
      'Change password',
      'Update your sign-in credentials.',
      Icons.lock_outline_rounded,
      '/enduser-web/settings/change-password',
    ),
    _WebSettingItem(
      'About DēGlitch',
      'View application information and release details.',
      Icons.info_outline_rounded,
      '/enduser-web/settings/about',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1450 ? 3 : width >= 980 ? 2 : 1;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(width < 900 ? 16 : 28, 24, width < 900 ? 16 : 28, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DgText(
                'ACCOUNT & PREFERENCES',
                style: TextStyle(
                  color: Color(0xFF7B91B8),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const Gap(7),
              const DgText(
                'Settings',
                style: TextStyle(
                  color: Color(0xFF202F68),
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const Gap(6),
              const DgText(
                'Manage your DēGlitch account, preferences and support options.',
                style: TextStyle(color: Color(0xFF7889A8), fontSize: 12),
              ),
              const Gap(22),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 118,
                ),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return _SettingCard(item: item);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({required this.item});

  final _WebSettingItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => context.go(item.path),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFDFE9F5)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A1E3B70),
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: const Color(0xFF087CF0), size: 21),
              ),
              const Gap(13),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF202F68),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Gap(5),
                    DgText(
                      item.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF7889A8),
                        fontSize: 10,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(8),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF8FA1BE)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebSettingItem {
  const _WebSettingItem(this.title, this.description, this.icon, this.path);

  final String title;
  final String description;
  final IconData icon;
  final String path;
}
