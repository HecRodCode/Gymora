import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Hosts the four main tabs and keeps the state of each one. The navigation bar
/// floats over them.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// Space that a tab leaves at its end so that the bar does not cover it.
  static double endSpaceOf(BuildContext context) =>
      12 + MediaQuery.paddingOf(context).bottom;

  void _selectTab(int index) {
    // Tapping the active tab returns it to its first screen.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Lets the content scroll behind the bar.
      extendBody: true,
      body: shell,
      bottomNavigationBar: _FloatingBar(
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.fitness_center),
              label: 'Hoy',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Calendario',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart),
              label: 'Progreso',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Ejercicios',
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingBar extends StatelessWidget {
  const _FloatingBar({required this.child});

  /// Height over the bar where the content starts to fade.
  static const _fade = 24.0;

  static const _gap = 12.0;

  /// Android reserves 48 for its buttons and about half of that for gestures.
  static const _maxGestureArea = 40.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final systemArea = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        // Hides the content behind, so that no cut text shows around the bar.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.4],
                  colors: [colors.surface.withValues(alpha: 0), colors.surface],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              _fade,
              16,
              // The area for gestures looks empty, so it is already a gap.
              systemArea > _maxGestureArea
                  ? _gap
                  : math.max(_gap - systemArea, 0),
            ),
            child: Material(
              color: colors.surfaceContainer,
              elevation: 3,
              shadowColor: AppColors.ink.withValues(alpha: 0.3),
              clipBehavior: Clip.antiAlias,
              borderRadius: BorderRadius.circular(28),
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}
