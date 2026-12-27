import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/exercise_catalog.dart';
import '../domain/exercise_family.dart';
import '../domain/muscle.dart';
import 'exercise_providers.dart';
import 'exercise_tile.dart';
import 'muscle_filter.dart';

/// The catalog with its search and filter.
class ExerciseBrowser extends ConsumerStatefulWidget {
  const ExerciseBrowser({super.key, this.header, required this.onSelected});

  /// Scrolls away with the list.
  final Widget? header;
  final ValueChanged<ExerciseMethod> onSelected;

  @override
  ConsumerState<ExerciseBrowser> createState() => _ExerciseBrowserState();
}

class _ExerciseBrowserState extends ConsumerState<ExerciseBrowser> {
  final _search = TextEditingController();
  MuscleGroup? _group;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(exerciseCatalogProvider);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          if (widget.header case final header?)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              sliver: SliverToBoxAdapter(child: header),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            sliver: SliverToBoxAdapter(child: _searchField()),
          ),
          SliverToBoxAdapter(
            child: MuscleFilter(
              groups: catalog.value?.muscleGroups ?? const {},
              selected: _group,
              onSelected: (group) => setState(() => _group = group),
            ),
          ),
          ...switch (catalog) {
            AsyncValue(:final value?) => _results(value),
            AsyncValue(hasError: true) => [
              _message(
                'No se pudo abrir el catálogo',
                'Cierra la app y ábrela otra vez.',
              ),
            ],
            _ => const [
              SliverPadding(
                padding: EdgeInsets.all(40),
                sliver: SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            ],
          },
          SliverPadding(
            padding: EdgeInsets.only(bottom: AppShell.endSpaceOf(context)),
          ),
        ],
      ),
    );
  }

  Widget _searchField() => TextField(
    controller: _search,
    textInputAction: TextInputAction.search,
    onChanged: (_) => setState(() {}),
    decoration: InputDecoration(
      hintText: 'Buscar ejercicio',
      prefixIcon: const Icon(Icons.search),
      suffixIcon: _search.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Borrar búsqueda',
              icon: const Icon(Icons.close),
              onPressed: () => setState(_search.clear),
            ),
    ),
  );

  List<Widget> _results(ExerciseCatalog catalog) {
    final found = [
      for (final family in catalog.families)
        if (family.find(query: _search.text, group: _group) case final method?)
          (family, method),
    ];
    if (found.isEmpty) {
      return [
        _message(
          'Sin resultados',
          'Prueba con otro nombre, en español o en inglés, o quita el filtro.',
        ),
      ];
    }
    return [
      const SliverPadding(padding: EdgeInsets.only(top: 12)),
      SliverList.builder(
        itemCount: found.length,
        itemBuilder: (context, index) {
          final (family, method) = found[index];
          return ExerciseTile(
            family: family,
            method: method,
            onTap: () => widget.onSelected(method),
          );
        },
      ),
    ];
  }

  Widget _message(String title, String message) => SliverPadding(
    padding: const EdgeInsets.all(20),
    sliver: SliverToBoxAdapter(
      child: EmptyState(title: title, message: message),
    ),
  );
}
