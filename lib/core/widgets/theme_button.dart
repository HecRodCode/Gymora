import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme_mode_provider.dart';

/// Switches between light and dark with one tap.
class ThemeButton extends ConsumerWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: isDark ? 'Usar modo claro' : 'Usar modo oscuro',
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () => ref
          .read(themeModeProvider.notifier)
          .choose(isDark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}

/// Also lets the phone decide.
class ThemePicker extends ConsumerWidget {
  const ThemePicker({super.key});

  static const _names = {
    ThemeMode.system: 'Como el teléfono',
    ThemeMode.light: 'Claro',
    ThemeMode.dark: 'Oscuro',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(themeModeProvider);
    return Wrap(
      spacing: 8,
      children: [
        for (final MapEntry(key: mode, value: name) in _names.entries)
          ChoiceChip(
            label: Text(name),
            selected: mode == selected,
            onSelected: (_) =>
                ref.read(themeModeProvider.notifier).choose(mode),
          ),
      ],
    );
  }
}
