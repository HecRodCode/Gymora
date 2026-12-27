import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/theme_mode_provider.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/theme_sheet.dart';
import '../auth/presentation/auth_providers.dart';
import '../reminders/presentation/reminder_providers.dart';

/// The signed-in account and the settings of the app.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final areRemindersOn = ref.watch(
      reminderSettingsProvider.select((settings) => settings.isOn ?? false),
    );

    return TabPage(
      title: 'Tu cuenta',
      children: [
        const _Profile(),
        SettingsGroup(
          title: 'Ajustes',
          children: [
            SettingTile(
              icon: Icons.contrast,
              title: 'Tema',
              value: themeModeName(ref.watch(themeModeProvider)),
              onTap: () => ThemeSheet.open(context),
            ),
            SettingTile(
              icon: Icons.notifications_outlined,
              title: 'Avisos',
              value: areRemindersOn ? 'Encendidos' : 'Apagados',
              trailing: SettingTile.opensScreen,
              onTap: () => context.go(AppRoutes.reminders),
            ),
            SettingTile(
              icon: Icons.fitness_center,
              title: 'Entrenamiento',
              trailing: SettingTile.opensScreen,
              onTap: () => context.go(AppRoutes.trainingSettings),
            ),
          ],
        ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: () => ref.read(authRepositoryProvider).signOut(),
          child: const Text('Cerrar sesión'),
        ),
      ],
    );
  }
}

/// Who is signed in and whether everything is saved.
class _Profile extends ConsumerWidget {
  const _Profile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final email = ref.watch(currentUserProvider)?.email ?? '';
    return Row(
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: 26,
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            child: Text(
              email.isEmpty ? '' : email[0].toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.onPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                email,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                ref.watch(syncProvider).message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
