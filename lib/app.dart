import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/device.dart';
import 'core/router/app_router.dart';
import 'core/sync/sync_providers.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/system_bars.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/reminders/presentation/reminder_providers.dart';

/// Goes to the screen of each reminder that is touched.
final _openedReminderProvider = Provider<void>((ref) {
  final router = ref.watch(appRouterProvider);
  final opened = ref.watch(phoneNotificationsProvider).opened.listen(router.go);
  ref.onDispose(opened.cancel);
});

/// So that the app does not open in white when it is dark.
final _openingThemeProvider = Provider<void>((ref) {
  final mode = ref.watch(themeModeProvider);
  ref.watch(deviceProvider).openWithTheme(mode.name);
});

class GymoraApp extends ConsumerWidget {
  const GymoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps them running while the app is open.
    ref
      ..listen(syncProvider, (_, _) {})
      ..listen(reminderSchedulerProvider, (_, _) {})
      ..listen(_openedReminderProvider, (_, _) {})
      ..listen(_openingThemeProvider, (_, _) {});

    return MaterialApp.router(
      title: 'Gymora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      builder: (context, child) => SystemBars(child: child!),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
