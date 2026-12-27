import 'package:material_ui/material_ui.dart';

import '../domain/routine.dart';
import 'routine_text.dart';

/// Lets the user choose one of their routines.
abstract final class RoutinePickerSheet {
  /// Returns null when it is closed without choosing. The routine is null when
  /// they chose to rest, which needs [canRest].
  static Future<({Routine? routine})?> open(
    BuildContext context, {
    required String title,
    required List<Routine> routines,
    String? selectedId,
    bool canRest = false,
  }) => showModalBottomSheet(
    context: context,
    // Over the navigation bar.
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final theme = Theme.of(context);
      Widget option(String title, {String? subtitle, Routine? routine}) {
        final isSelected = routine?.id == selectedId;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          selected: isSelected,
          selectedColor: theme.colorScheme.onSurface,
          trailing: isSelected ? const Icon(Icons.check) : null,
          onTap: () => Navigator.of(context).pop((routine: routine)),
        );
      }

      return ListView(
        shrinkWrap: true,
        padding: EdgeInsets.only(
          bottom: 16 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(title, style: theme.textTheme.headlineSmall),
          ),
          for (final routine in routines)
            option(
              routine.name,
              subtitle: routineSummary(routine),
              routine: routine,
            ),
          if (canRest) option('Descanso'),
        ],
      );
    },
  );
}
