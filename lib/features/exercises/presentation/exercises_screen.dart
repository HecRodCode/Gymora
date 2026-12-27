import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/tab_page.dart';
import '../domain/exercise_catalog.dart';
import '../domain/exercise_family.dart';
import '../domain/muscle.dart';
import 'exercise_providers.dart';
import 'exercise_tile.dart';
import 'muscle_filter.dart';

class ExercisesScreen extends ConsumerStatefulWidget {
  const ExercisesScreen({super.key});

  @override
  ConsumerState<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends ConsumerState<ExercisesScreen> {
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
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 24, 20, 20),
            sliver: SliverToBoxAdapter(child: TabHeader(title: 'Ejercicios')),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(child: _searchField()),
          ),
          SliverToBoxAdapter(
            child: MuscleFilter(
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
    final guided = found.where((f) => f.$1.hasGuide).toList();
    final others = found.where((f) => !f.$1.hasGuide).toList();
    return [
      if (guided.isNotEmpty) ..._section('Con guía en español', guided),
      if (others.isNotEmpty) ..._section('Más ejercicios, en inglés', others),
    ];
  }

  List<Widget> _section(
    String title,
    List<(ExerciseFamily, ExerciseMethod)> results,
  ) => [
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      sliver: SliverToBoxAdapter(
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
        ),
      ),
    ),
    SliverList.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final (family, method) = results[index];
        return ExerciseTile(
          family: family,
          method: method,
          onTap: () => context.go(AppRoutes.exerciseFor(method.exercise.id)),
        );
      },
    ),
  ];

  Widget _message(String title, String message) => SliverPadding(
    padding: const EdgeInsets.all(20),
    sliver: SliverToBoxAdapter(
      child: EmptyState(title: title, message: message),
    ),
  );
}
