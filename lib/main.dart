import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/files/photo_files_provider.dart';
import 'core/sync/supabase_remote_files.dart';
import 'core/sync/supabase_remote_tables.dart';
import 'core/sync/sync_providers.dart';
import 'features/auth/data/supabase_auth_repository.dart';
import 'features/auth/presentation/auth_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicense();

  Env.validate();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  final storage = await getApplicationSupportDirectory();

  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          SupabaseAuthRepository(
            Supabase.instance.client.auth,
            googleWebClientId: Env.googleWebClientId,
          ),
        ),
        remoteTablesProvider.overrideWithValue(
          SupabaseRemoteTables(Supabase.instance.client),
        ),
        remoteFilesProvider.overrideWithValue(
          SupabaseRemoteFiles(Supabase.instance.client),
        ),
        storageProvider.overrideWithValue(storage),
      ],
      child: const GymoraApp(),
    ),
  );
}

void _registerFontLicense() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/BarlowCondensed-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['Barlow Condensed'], license);
  });
}
