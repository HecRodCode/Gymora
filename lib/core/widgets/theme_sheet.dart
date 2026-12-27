import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/theme_mode_provider.dart';

String themeModeName(ThemeMode mode) => switch (mode) {
  ThemeMode.light => 'Claro',
  ThemeMode.dark => 'Oscuro',
  ThemeMode.system => 'Automático',
};

/// Shows how the app looks in each theme, to choose one.
class ThemeSheet extends ConsumerWidget {
  const ThemeSheet._();

  static Future<void> open(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const ThemeSheet._(),
  );

  static const _modes = [ThemeMode.light, ThemeMode.dark, ThemeMode.system];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selected = ref.watch(themeModeProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tema', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 16),
            Row(
              spacing: 12,
              children: [
                for (final mode in _modes)
                  Expanded(
                    child: _Option(
                      mode,
                      isSelected: mode == selected,
                      onTap: () =>
                          ref.read(themeModeProvider.notifier).choose(mode),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Automático cambia igual que tu teléfono.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(this.mode, {required this.isSelected, required this.onTap});

  final ThemeMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? colors.onSurface : colors.outlineVariant,
                  width: 2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 0.62,
                  child: switch (mode) {
                    ThemeMode.light => _Preview(AppTheme.light),
                    ThemeMode.dark => _Preview(AppTheme.dark),
                    ThemeMode.system => Stack(
                      fit: StackFit.expand,
                      children: [
                        _Preview(AppTheme.light),
                        ClipPath(
                          clipper: const _Diagonal(),
                          child: _Preview(AppTheme.dark),
                        ),
                      ],
                    ),
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  themeModeName(mode),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The half under the diagonal.
class _Diagonal extends CustomClipper<Path> {
  const _Diagonal();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_Diagonal oldClipper) => false;
}

/// A screen of the app in small: its title, a card with a button and the bar.
class _Preview extends StatelessWidget {
  const _Preview(this.theme);

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            _bar(colors.onSurface, width: 32, height: 7),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  _bar(colors.onSurfaceVariant, width: 40, height: 4),
                  _bar(colors.secondary, width: 20, height: 4),
                  _bar(colors.primary, width: double.infinity, height: 12),
                ],
              ),
            ),
            const Spacer(),
            Center(
              child: _bar(
                colors.surfaceContainer,
                width: double.infinity,
                height: 14,
                child: Center(
                  child: _bar(colors.primary, width: 10, height: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(
    Color color, {
    required double width,
    required double height,
    Widget? child,
  }) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(height / 2),
    ),
    child: child,
  );
}
