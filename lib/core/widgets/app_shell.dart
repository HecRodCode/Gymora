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
      32 + MediaQuery.paddingOf(context).bottom;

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

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      // Fades the content so that no cut text shows below the bar.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.7],
          colors: [colors.surface.withValues(alpha: 0), colors.surface],
        ),
      ),
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Material(
          color: colors.surfaceContainer,
          elevation: 6,
          shadowColor: AppColors.ink.withValues(alpha: 0.5),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: child,
        ),
      ),
    );
  }
}
