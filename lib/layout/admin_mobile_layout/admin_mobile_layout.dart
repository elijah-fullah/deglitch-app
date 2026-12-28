import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons/ionicons.dart';

import '../../constants/colors/colors.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_ai_assistance/admin_mobile_ai_assistance.dart';
import '../../screens/mobile/admin_mobile/admin_mobile_ai_assistance/admin_mobile_assistant_fab.dart';
import '../../services/ai_assistant_service.dart';
import '../../services/connection_telemetry_service.dart';
import '../../services/dg_ui_text.dart';

class AdminMobileLayout extends StatefulWidget {
  final StatefulNavigationShell adminMobileNavigationShell;

  const AdminMobileLayout({
    super.key,
    required this.adminMobileNavigationShell,
  });

  @override
  State<AdminMobileLayout> createState() => _AdminMobileLayoutState();
}

class _AdminMobileLayoutState extends State<AdminMobileLayout> {
  void goToBranch(int index) {
    widget.adminMobileNavigationShell.goBranch(
      index,
      initialLocation: index == widget.adminMobileNavigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.adminMobileNavigationShell.currentIndex;

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          widget.adminMobileNavigationShell,
          Positioned(
            right: 16,
            bottom: 16,
            child: AdminMobileAssistantFab(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AdminMobileAiAssistance(
                      onSendMessage:
                          AiAssistantService.instance.sendMessage,
                      onGetConnectionContext: ConnectionTelemetryService
                          .instance
                          .getCurrentConnectionSummary,
                      onOpenDiagnostics: () {
                        Navigator.of(context).pop();
                        goToBranch(2);
                      },
                      onOpenServers: () {
                        Navigator.of(context).pop();
                        goToBranch(1);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: goToBranch,
        indicatorColor: background,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        animationDuration: const Duration(milliseconds: 300),
        height: 70,
        backgroundColor: background,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((
          states,
        ) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: deepBlue,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            );
          }
          return TextStyle(
            color: unselected,
            fontWeight: FontWeight.w400,
            fontSize: 12,
          );
        }),
        destinations: [
          NavigationDestination(
            selectedIcon: Icon(Icons.home_filled, color: deepBlue),
            icon: Icon(Icons.home_outlined, color: unselected),
            label: DgUiText.translate(context, 'Home'),
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.hub_rounded, color: deepBlue),
            icon: Icon(Icons.hub_outlined, color: unselected),
            label: DgUiText.translate(context, 'Servers'),
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.health_and_safety, color: deepBlue),
            icon: Icon(Icons.health_and_safety_outlined, color: unselected),
            label: DgUiText.translate(context, 'Diagnostics'),
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.person_rounded, color: deepBlue),
            icon: Icon(Icons.person_outline_rounded, color: unselected),
            label: DgUiText.translate(context, 'Profile'),
          ),
          NavigationDestination(
            selectedIcon: Icon(Ionicons.menu, color: deepBlue),
            icon: Icon(Ionicons.menuOutline, color: unselected),
            label: DgUiText.translate(context, 'More'),
          ),
        ],
      ),
    );
  }
}
