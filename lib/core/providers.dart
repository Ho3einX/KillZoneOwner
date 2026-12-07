import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_client.dart';
import 'api/session_events.dart';
import 'auth/token_store.dart';

/// Secure token storage. Overridden with [MemoryTokenStore] in tests.
final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

/// Session event bus shared by the HTTP layer and the auth controller.
final sessionEventsProvider = Provider<SessionEventBus>((ref) {
  final bus = SessionEventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

/// The configured API client.
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    tokenStore: ref.watch(tokenStoreProvider),
    events: ref.watch(sessionEventsProvider),
  ),
);
