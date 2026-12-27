import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../domain/routine.dart';
import 'exercise_picker_screen.dart';
import 'routine_exercise_sheet.dart';
import 'routine_exercise_tile.dart';
import 'routine_providers.dart';

/// Creates a routine, or edits the one with this [id].
class RoutineEditorScreen extends ConsumerWidget {
  const RoutineEditorScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (id == null) return const _Editor(null);
    final routines = ref.watch(routinesProvider);
    final routine = routines.value?.where((r) => r.id == id).firstOrNull;
    if (routine != null) return _Editor(routine);
    return Scaffold(
      appBar: AppBar(),
      body: routines.isLoading
          ? const Center(child: CircularProgressIndicator())
          : const Padding(
              padding: EdgeInsets.all(20),
              child: EmptyState(
                title: 'Rutina no encontrada',
                message: 'Vuelve a Calendario para ver las que tienes.',
              ),
            ),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.routine);

  /// Null to create a new one.
  final Routine? routine;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  static const _defaultSets = 3;
  static const _defaultReps = 10;
  static const _defaultSeconds = 30;

  /// As it was when the screen opened, even if a sync changes it later.
  late final _original = widget.routine;
  late final _name = TextEditingController(text: _original?.name);
  late var _exercises = [...?_original?.exercises];
  bool _nameIsMissing = false;

  bool get _hasChanges =>
      _name.text.trim() != (_original?.name ?? '') ||
      !listEquals(_exercises, _original?.exercises ?? const []);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final exercise = await ExercisePickerScreen.open(context);
    if (exercise == null || !mounted) return;
    final added = RoutineExercise(
      exerciseId: exercise.id,
      sets: _defaultSets,
      reps: exercise.tracksTime ? _defaultSeconds : _defaultReps,
    );
    setState(() => _exercises.add(added));
    await _edit(added);
  }

  Future<void> _edit(RoutineExercise exercise) => RoutineExerciseSheet.open(
    context,
    family: ref
        .read(exerciseCatalogProvider)
        .value
        ?.familyOf(exercise.exerciseId),
    exercise: exercise,
    onChanged: (changed) => setState(() {
      _exercises = [
        for (final e in _exercises) e.id == changed.id ? changed : e,
      ];
    }),
    onRemoved: () => setState(
      () => _exercises = [
        for (final e in _exercises)
          if (e.id != exercise.id) e,
      ],
    ),
  );

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _nameIsMissing = true);
      return;
    }
    await ref.read(routineRepositoryProvider)?.save([
      Routine(id: _original?.id, name: _name.text, exercises: _exercises),
    ]);
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final confirmed = await _confirm(
      title: '¿Eliminar esta rutina?',
      message: 'Los ejercicios siguen en el catálogo.',
      action: 'Eliminar',
      cancel: 'Cancelar',
    );
    if (!confirmed || !mounted) return;
    final repository = ref.read(routineRepositoryProvider);
    context.go(AppRoutes.calendar);
    await repository?.delete(_original!.id);
  }

  Future<void> _confirmDiscard() async {
    final confirmed = await _confirm(
      title: '¿Salir sin guardar?',
      message: 'Se pierden los cambios que hiciste.',
      action: 'Salir',
      cancel: 'Seguir editando',
    );
    if (confirmed && mounted) context.pop();
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
    required String cancel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_original == null ? 'Nueva rutina' : 'Editar rutina'),
          actions: [
            if (_original != null)
              IconButton(
                tooltip: 'Eliminar rutina',
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: ReorderableListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 12),
          buildDefaultDragHandles: false,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: _nameField(),
          ),
          itemCount: _exercises.length,
          onReorderItem: (from, to) =>
              setState(() => _exercises.insert(to, _exercises.removeAt(from))),
          itemBuilder: (context, index) {
            final exercise = _exercises[index];
            return Material(
              key: ValueKey(exercise.id),
              type: MaterialType.transparency,
              child: RoutineExerciseTile(
                exercise: exercise,
                onTap: () => _edit(exercise),
                trailing: ReorderableDragStartListener(
                  index: index,
                  child: const SizedBox.square(
                    dimension: 48,
                    child: Icon(
                      Icons.drag_handle,
                      semanticLabel: 'Arrastra para cambiar el orden',
                    ),
                  ),
                ),
              ),
            );
          },
          footer: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: OutlinedButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Agregar ejercicio'),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FilledButton(onPressed: _save, child: const Text('Guardar')),
          ),
        ),
      ),
    );
  }

  Widget _nameField() => TextField(
    controller: _name,
    maxLength: Routine.maxNameLength,
    textCapitalization: TextCapitalization.sentences,
    textInputAction: TextInputAction.done,
    onChanged: (_) => setState(() => _nameIsMissing = false),
    decoration: InputDecoration(
      labelText: 'Nombre',
      hintText: 'Por ejemplo, Pecho y tríceps',
      counterText: '',
      errorText: _nameIsMissing ? 'Ponle un nombre a tu rutina.' : null,
    ),
  );
}
