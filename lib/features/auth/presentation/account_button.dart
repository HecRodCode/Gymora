import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/sync/sync_providers.dart';
import 'auth_providers.dart';

/// Opens a sheet with the signed-in account and the sign-out action.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Tu cuenta',
      icon: const Icon(Icons.account_circle_outlined),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => const _AccountSheet(),
      ),
    );
  }
}

class _AccountSheet extends ConsumerWidget {
  const _AccountSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final email = ref.watch(currentUserProvider)?.email ?? '';
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tu cuenta', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(email, style: muted),
            const SizedBox(height: 16),
            Text(ref.watch(syncProvider).message, style: muted),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                context.go(AppRoutes.reminders);
              },
              icon: const Icon(Icons.notifications_outlined),
              label: const Text('Avisos'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                final repository = ref.read(authRepositoryProvider);
                Navigator.of(context).pop();
                repository.signOut();
              },
              child: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
