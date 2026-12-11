import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/theme/app_icon_font.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The icon font is embedded in code and registered before the first frame,
  // so icons never depend on asset paths or the font manifest.
  await loadAppIconFont();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  runApp(
    ProviderScope(
      // Errors are surfaced with an explicit retry button; do not let
      // Riverpod silently re-run failed requests.
      retry: (retryCount, error) => null,
      child: const OwnerApp(),
    ),
  );
}
