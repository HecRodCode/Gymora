import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/theme_button.dart';
import '../auth/presentation/auth_providers.dart';
import '../reminders/presentation/reminder_providers.dart';

/// The signed-in account and the settings of the app.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final areRemindersOn = ref.watch(
      reminderSettingsProvider.select((settings) => settings.isOn ?? false),
    );

    return TabPage(
      title: 'Tu cuenta',
      subtitle: ref.watch(currentUserProvider)?.email,
      children: [
        Text('Colores', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        const ThemePicker(),
        const SizedBox(height: 24),
        Material(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Avisos'),
            subtitle: Text(areRemindersOn ? 'Encendidos' : 'Apagados'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(AppRoutes.reminders),
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: () => ref.read(authRepositoryProvider).signOut(),
          child: const Text('Cerrar sesión'),
        ),
        const SizedBox(height: 12),
        Text(
          ref.watch(syncProvider).message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
