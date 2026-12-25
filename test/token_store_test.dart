import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/core/token_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('persists and restores tokens across store instances', () async {
    final first = TokenStore();
    await first.save(const AuthTokens(
      accessToken: 'access-1',
      refreshToken: 'refresh-1',
      expiresIn: 3600,
    ));

    // A fresh instance simulates a new app launch.
    final second = TokenStore();
    final restored = await second.read();
    expect(restored, isNotNull);
    expect(restored!.accessToken, 'access-1');
    expect(restored.refreshToken, 'refresh-1');
    expect(restored.expiresIn, greaterThan(3500));
    expect(second.storageFailed, isFalse);
    expect(await second.readAccessToken(), 'access-1');
    expect(await second.readRefreshToken(), 'refresh-1');
  });

  test('migrates legacy storage keys so earlier sessions stay signed in', () async {
    final future = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 1200;
    FlutterSecureStorage.setMockInitialValues({
      'ilm_nafi_access_token': 'legacy-access',
      'ilm_nafi_refresh_token': 'legacy-refresh',
      'ilm_nafi_access_expiry': '$future',
    });

    final migrated = await TokenStore().read();
    expect(migrated, isNotNull);
    expect(migrated!.accessToken, 'legacy-access');
    expect(migrated.refreshToken, 'legacy-refresh');
    expect(migrated.expiresIn, greaterThan(1100));

    // A second launch reads the new single-key payload rather than the legacy
    // keys that were cleared during migration.
    final next = TokenStore();
    final again = await next.read();
    expect(again, isNotNull);
    expect(again!.accessToken, 'legacy-access');
    expect(again.refreshToken, 'legacy-refresh');
  });

  test('caches and restores the user profile across launches', () async {
    final first = TokenStore();
    await first.saveProfile({
      'user': {'id': 'u1', 'name': 'Amina'},
      'settings': {'timezone': 'Africa/Lagos'},
    });

    final second = TokenStore();
    final profile = await second.readProfile();
    expect(profile, isNotNull);
    expect((profile!['user'] as Map)['name'], 'Amina');
    expect((profile['settings'] as Map)['timezone'], 'Africa/Lagos');
  });

  test('clear removes the session and cached profile', () async {
    final store = TokenStore();
    await store.save(const AuthTokens(accessToken: 'a', refreshToken: 'r', expiresIn: 300));
    await store.saveProfile({'user': {'id': 'u1'}});
    await store.clear();

    final fresh = TokenStore();
    expect(await fresh.read(), isNull);
    expect(await fresh.readProfile(), isNull);
  });

  test('ignores corrupt stored payloads instead of throwing', () async {
    FlutterSecureStorage.setMockInitialValues({
      'ilm_nafi_session_v2': 'not json',
      'ilm_nafi_profile_cache_v1': jsonEncode(['not', 'a', 'map']),
    });
    final store = TokenStore();
    expect(await store.read(), isNull);
    expect(await store.readProfile(), isNull);
  });
}
