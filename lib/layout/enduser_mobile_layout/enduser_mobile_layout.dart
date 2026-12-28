import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons/ionicons.dart';

import '../../constants/colors/colors.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_ai_assistance/enduser_mobile_ai_assistance.dart';
import '../../screens/mobile/enduser_mobile/enduser_mobile_ai_assistance/enduser_mobile_assistant_fab.dart';
import '../../services/ai_assistant_service.dart';
import '../../services/connection_telemetry_service.dart';
import '../../services/dg_ui_text.dart';

class EndUserMobileLayout extends StatefulWidget {
  final StatefulNavigationShell endUserMobileNavigationShell;

  const EndUserMobileLayout({
    super.key,
    required this.endUserMobileNavigationShell,
  });

  @override
  State<EndUserMobileLayout> createState() => _EndUserMobileLayoutState();
}

class _EndUserMobileLayoutState extends State<EndUserMobileLayout> {
  void goToBranch(int index) {
    widget.endUserMobileNavigationShell.goBranch(
      index,
      initialLocation: index == widget.endUserMobileNavigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.endUserMobileNavigationShell.currentIndex;

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          widget.endUserMobileNavigationShell,
          Positioned(
            right: 16,
            bottom: 16,
            child: EndUserMobileAssistantFab(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EndUserMobileAiAssistance(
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
