import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../services/dg_ui_text.dart';

class EndUserWebMore extends StatelessWidget {
  const EndUserWebMore({super.key});

  static const _items = <_WebToolItem>[
    _WebToolItem('Help & Support', 'Get help or send a report to the support team.', Icons.support_agent_rounded, '/enduser-web/settings/help-support'),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1250 ? 3 : width >= 820 ? 2 : 1;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(width < 900 ? 16 : 28, 24, width < 900 ? 16 : 28, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1250),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DgText(
                'DĒGLITCH WORKSPACE',
                style: TextStyle(color: Color(0xFF7B91B8), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5),
              ),
              const SizedBox(height: 7),
              const DgText(
                'More tools',
                style: TextStyle(color: Color(0xFF202F68), fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -0.8),
              ),
              const SizedBox(height: 6),
              const DgText(
                'Quick access to monitoring, assistance and account tools.',
                style: TextStyle(color: Color(0xFF7889A8), fontSize: 12),
              ),
              const SizedBox(height: 22),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 124,
                ),
                itemBuilder: (context, index) => _ToolCard(item: _items[index]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.item});

  final _WebToolItem item;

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
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(color: const Color(0xFFEAF4FF), borderRadius: BorderRadius.circular(12)),
                child: Icon(item.icon, color: const Color(0xFF087CF0), size: 21),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF202F68), fontSize: 13, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    DgText(item.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF7889A8), fontSize: 10, height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF8FA1BE)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebToolItem {
  const _WebToolItem(this.title, this.description, this.icon, this.path);

  final String title;
  final String description;
  final IconData icon;
  final String path;
}
