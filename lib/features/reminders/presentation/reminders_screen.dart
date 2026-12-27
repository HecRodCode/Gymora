import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_card.dart';
import '../../calendar/presentation/day_text.dart';
import '../domain/plan_reminders.dart';
import '../domain/reminder.dart';
import '../domain/reminder_settings.dart';
import 'reminder_providers.dart';

/// Chooses what to be reminded of and when.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(reminderSettingsProvider);
    final isOn = settings.isOn ?? false;
    final isAllowed = ref.watch(remindersAllowedProvider).value ?? true;
    void save(ReminderSettings settings) =>
        ref.read(reminderSettingsProvider.notifier).save(settings);

    Widget reminder(ReminderKind kind, String title, String subtitle) =>
        SwitchListTile(
          title: Text(title),
          subtitle: Text(subtitle),
          value: !settings.off.contains(kind),
          onChanged: (isOn) => ref
              .read(reminderSettingsProvider.notifier)
              .turn(kind, isOn: isOn),
        );
    String time(int minute) => _timeText(context, minute);

    return Scaffold(
      appBar: AppBar(title: const Text('Avisos')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _Group(
            children: [
              SwitchListTile(
                title: const Text('Recibir avisos'),
                value: isOn,
                onChanged: (isOn) {
                  save(settings.copyWith(isOn: isOn));
                  if (isOn) {
                    ref.read(remindersAllowedProvider.notifier).request();
                  }
                },
              ),
            ],
          ),
          if (isOn && !isAllowed) ...[
            const SizedBox(height: 16),
            const _Blocked(),
          ],
          if (isOn) ...[
            _Group(
              title: 'Gym',
              children: [
                _TimeTile(
                  title: 'Hora a la que vas',
                  minute: settings.gymMinute,
                  onChanged: (minute) =>
                      save(settings.copyWith(gymMinute: minute)),
                ),
                reminder(
                  ReminderKind.gym,
                  'Qué te toca hoy',
                  'A las ${time(settings.gymMinute - beforeGym)}, los días que '
                      'planeaste.',
                ),
                reminder(
                  ReminderKind.unrecorded,
                  'Si se te olvida marcarlo',
                  'A las ${time(settings.gymMinute + afterGym)}, si no has '
                      'marcado nada.',
                ),
              ],
            ),
            _Group(
              title: 'Peso',
              children: [
                reminder(ReminderKind.weight, 'Pesarte', 'Una vez por semana.'),
                _WeekdayTile(
                  weekday: settings.weightWeekday,
                  onChanged: (weekday) =>
                      save(settings.copyWith(weightWeekday: weekday)),
                ),
                _TimeTile(
                  title: 'Hora',
                  minute: settings.weightMinute,
                  onChanged: (minute) =>
                      save(settings.copyWith(weightMinute: minute)),
                ),
              ],
            ),
            _Group(
              title: 'Fotos',
              children: [
                reminder(
                  ReminderKind.photos,
                  'Fotos del mes',
                  'El mismo día de cada mes.',
                ),
                reminder(
                  ReminderKind.missingPhotos,
                  'Si te faltan',
                  '3 días después, una sola vez.',
                ),
                _TimeTile(
                  title: 'Hora',
                  minute: settings.photosMinute,
                  automatic: 'La de las anteriores',
                  onChanged: (minute) =>
                      save(settings.copyWith(photosMinute: () => minute)),
                  onReset: () =>
                      save(settings.copyWith(photosMinute: () => null)),
                ),
              ],
            ),
            _Group(
              title: 'Semana',
              children: [
                reminder(
                  ReminderKind.emptyWeek,
                  'Semana sin planear',
                  'El domingo.',
                ),
                _TimeTile(
                  title: 'Hora',
                  minute: settings.weekMinute,
                  onChanged: (minute) =>
                      save(settings.copyWith(weekMinute: minute)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

TimeOfDay _timeOf(int minute) {
  final ofDay = minute % Duration.minutesPerDay;
  return TimeOfDay(
    hour: ofDay ~/ Duration.minutesPerHour,
    minute: ofDay % Duration.minutesPerHour,
  );
}

/// Such as "7:00".
String _timeText(BuildContext context, int minute) =>
    MaterialLocalizations.of(context).formatTimeOfDay(_timeOf(minute));

/// Android does not let the reminders appear.
class _Blocked extends ConsumerWidget {
  const _Blocked();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return AppCard(
      children: [
        Text('Falta el permiso', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Tu teléfono no deja que Gymora te avise.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () async {
            final notifications = ref.read(phoneNotificationsProvider);
            final allowed = ref.read(remindersAllowedProvider.notifier);
            if (!await allowed.request()) await notifications.openSettings();
          },
          child: const Text('Dar permiso'),
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?)
          Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 12),
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.headlineSmall),
            ),
          ),
        Material(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.title,
    required this.minute,
    this.automatic = '',
    required this.onChanged,
    this.onReset,
  });

  final String title;

  /// Null when the app chooses it, which [automatic] explains.
  final int? minute;
  final String automatic;
  final ValueChanged<int> onChanged;
  final VoidCallback? onReset;

  Future<void> _choose(BuildContext context) async {
    final time = await showTimePicker(
      context: context,
      initialTime: _timeOf(minute ?? const ReminderSettings().gymMinute),
      helpText: title,
      confirmText: 'Aceptar',
    );
    if (time != null) {
      onChanged(time.hour * Duration.minutesPerHour + time.minute);
    }
  }

  @override
  Widget build(BuildContext context) => _ValueTile(
    title: title,
    value: switch (minute) {
      final minute? => _timeText(context, minute),
      null => automatic,
    },
    onTap: () => _choose(context),
    action: minute == null || onReset == null
        ? null
        : IconButton(
            tooltip: 'Usar la hora de las anteriores',
            onPressed: onReset,
            icon: const Icon(Icons.close),
          ),
  );
}

class _WeekdayTile extends StatelessWidget {
  const _WeekdayTile({required this.weekday, required this.onChanged});

  final int weekday;
  final ValueChanged<int> onChanged;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Día'),
        children: [
          for (var day = 1; day <= DateTime.daysPerWeek; day++)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(weekdayTitle(day)),
              selected: day == weekday,
              trailing: day == weekday ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(context).pop(day),
            ),
        ],
      ),
    );
    if (chosen != null) onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) => _ValueTile(
    title: 'Día',
    value: weekdayTitle(weekday),
    onTap: () => _choose(context),
  );
}

/// Something with a value that can be changed by touching it.
class _ValueTile extends StatelessWidget {
  const _ValueTile({
    required this.title,
    required this.value,
    required this.onTap,
    this.action,
  });

  final String title;
  final String value;
  final VoidCallback onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        children: [
          Text(title),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      trailing: action ?? const Icon(Icons.expand_more),
    );
  }
}
