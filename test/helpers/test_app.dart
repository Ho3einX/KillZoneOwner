import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:killzone_owner/core/api/api_client.dart';
import 'package:killzone_owner/core/auth/token_store.dart';
import 'package:killzone_owner/core/providers.dart';

import 'fake_adapter.dart';

/// Provider overrides wiring the app to a [MemoryTokenStore] and [adapter].
List<Override> testOverrides({
  required FakeAdapter adapter,
  required MemoryTokenStore store,
}) => [
  tokenStoreProvider.overrideWithValue(store),
  apiClientProvider.overrideWith(
    (ref) => ApiClient(
      tokenStore: store,
      events: ref.watch(sessionEventsProvider),
      baseUrl: 'https://api.test/api/v1',
      adapter: adapter,
    ),
  ),
];
