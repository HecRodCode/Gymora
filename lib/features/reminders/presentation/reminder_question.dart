import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/confirm_dialog.dart';
import 'reminder_providers.dart';

const _title = '¿Te avisamos los días que te toca gym?';
const _message =
    'Una hora antes, con tu rutina. También cuándo pesarte y tomarte las '
    'fotos.';
const _yes = 'Sí, avísame';
const _no = 'Ahora no';

/// Asks if the reminders are wanted, unless it was already answered.
Future<void> offerReminders(BuildContext context, WidgetRef ref) async {
  if (ref.read(reminderSettingsProvider).isOn != null) return;
  final answer = await ask(
    context,
    title: _title,
    message: _message,
    yes: _yes,
    no: _no,
  );
  if (answer == null || !context.mounted) return;
  await _answer(context, ref, isOn: answer);
}

Future<void> _answer(
  BuildContext context,
  WidgetRef ref, {
  required bool isOn,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final allowed = ref.read(remindersAllowedProvider.notifier);
  final settings = ref.read(reminderSettingsProvider);
  ref
      .read(reminderSettingsProvider.notifier)
      .save(settings.copyWith(isOn: isOn));
  if (!isOn || await allowed.request()) return;
  messenger.showSnackBar(
    const SnackBar(
      content: Text('Sin el permiso no llegan. Está en Tu cuenta > Avisos.'),
    ),
  );
}

/// The same question on a screen, for those who already had a plan. It goes
/// away when it is answered.
class ReminderQuestion extends ConsumerWidget {
  const ReminderQuestion({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(reminderSettingsProvider).isOn != null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: AppCard(
        children: [
          Text(_title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            _message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => _answer(context, ref, isOn: true),
            child: const Text(_yes),
          ),
          TextButton(
            onPressed: () => _answer(context, ref, isOn: false),
            child: const Text(_no),
          ),
        ],
      ),
    );
  }
}
