import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
