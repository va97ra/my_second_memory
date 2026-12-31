import 'dart:typed_data';
import 'dart:async';

import 'package:ez_domain/ez_domain.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ezhednevnik_v2/src/app/local_diary_operations.dart';
import 'package:ezhednevnik_v2/src/features/sync/state/sync_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/sync_controller_test_support.dart';

void main() {
  testWidgets(
      'a stalled fetch times out and its late result cannot resume sync',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final remote = _BlockingConnectedRemoteStore();
    final harness = SyncHarness(
      remote: remote,
      keyStore: _ConnectedKeyStore(),
      tombstones: _RecordingTombstoneStore(),
      data: SyncDataSources(
        readMemoryItems: () async => [],
        replaceMemoryItems: (_) async {},
      ),
      localDataAvailable: false,
    );
    final controller = harness.controller;
    await controller.load();
    harness.localDataAvailable = true;
    final run = controller.syncNow();
    await remote.firstFetchStarted.future;
    await tester.pump(const Duration(seconds: 31));
    expect(controller.state.status, SyncStatus.error);
    expect(controller.state.error, contains('TimeoutException'));
    await run;
    harness.localDataAvailable = false;
    remote.releaseFirstFetch.complete();
    await tester.pump();
    expect(controller.state.status, SyncStatus.error);
    harness.localDataAvailable = true;
    await controller.syncNow();
    expect(controller.state.status, SyncStatus.ready);
    expect(remote.fetchEntitiesCalls, 2);
    harness.dispose();
    remote.dispose();
  });

  test('Google OAuth callback advances a signed-out session to vault setup',
      () async {
    final remote = _OAuthRemoteStore();
    final harness = SyncHarness(
      remote: remote,
      keyStore: _EmptyKeyStore(),
      tombstones: SyncTombstoneStore(),
      data: SyncDataSources(
        readMemoryItems: () async => <MemoryItem>[],
        replaceMemoryItems: (_) async {},
      ),
    );
    final controller = harness.controller;
    addTearDown(() {
      harness.dispose();
      remote.dispose();
    });

    await controller.load();
    expect(controller.state.status, SyncStatus.signedOut);

    expect(await controller.signInWithGoogle(), isTrue);
    expect(controller.state.status, SyncStatus.signedOut);

    remote.completeGoogleSignIn();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.status, SyncStatus.needsVault);
    expect(controller.state.email, 'test@example.com');
    expect(controller.state.vaultExists, isFalse);
  });

  test('encrypted records wait for PIN unlock before synchronization',
      () async {
    SharedPreferences.setMockInitialValues({});
    final remote = _ConnectedRemoteStore();
    final harness = SyncHarness(
      remote: remote,
      keyStore: _ConnectedKeyStore(),
      tombstones: SyncTombstoneStore(),
      data: SyncDataSources(
        readMemoryItems: () async => <MemoryItem>[],
        replaceMemoryItems: (_) async {},
      ),
      localDataAvailable: false,
    );
    final controller = harness.controller;

    await controller.load();
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(controller.state.status, SyncStatus.ready);
    expect(remote.fetchEntitiesCalls, 0);

    harness.localDataAvailable = true;
    controller.localDataAvailabilityChanged(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(remote.fetchEntitiesCalls, 1);
    expect(controller.state.status, SyncStatus.ready);
  });

  test('immediate signInWithGoogle deduplicates concurrent auth listener',
      () async {
    final remote = _ImmediateCountingOAuthStore();
    final harness = SyncHarness(
      remote: remote,
      keyStore: _EmptyKeyStore(),
      tombstones: SyncTombstoneStore(),
      data: SyncDataSources(
        readMemoryItems: () async => <MemoryItem>[],
        replaceMemoryItems: (_) async {},
      ),
    );
    final controller = harness.controller;
    addTearDown(() {
      harness.dispose();
      remote.dispose();
    });

    await controller.load();
    final signIn = controller.signInWithGoogle();
    await remote.vaultStarted.future;
    remote.emitAuthEvent();
    await Future<void>.delayed(Duration.zero);
    remote.releaseVault.complete();
    await signIn;

    expect(remote.fetchVaultCalls, 1);
    expect(controller.state.status, SyncStatus.needsVault);
  });

  test('deletion is recorded while the sync cipher is still loading', () async {
    final remote = _ConnectedRemoteStore();
    final tombstones = _RecordingTombstoneStore();
    final harness = SyncHarness(
      remote: remote,
      keyStore: _EmptyKeyStore(),
      tombstones: tombstones,
      data: SyncDataSources(
        readMemoryItems: () async => <MemoryItem>[],
        replaceMemoryItems: (_) async {},
      ),
    );
    final controller = harness.controller;
    addTearDown(() {
      harness.dispose();
      remote.dispose();
    });

    expect(controller.state.status, SyncStatus.loading);
    await controller.recordDeletion(
      SyncEntityKind.memoryItem,
      'deleted-during-startup',
      DateTime.utc(2026, 8, 22, 12),
    );

    expect(
      (await tombstones.read('google-user'))['deleted-during-startup'],
      DateTime.utc(2026, 8, 22, 12),
    );
  });

  test('import waits for an active sync and a queued sync respects lock',
      () async {
    SharedPreferences.setMockInitialValues({});
    final remote = _BlockingConnectedRemoteStore();
    final harness = SyncHarness(
      remote: remote,
      keyStore: _ConnectedKeyStore(),
      tombstones: SyncTombstoneStore(),
      data: SyncDataSources(
        readMemoryItems: () async => <MemoryItem>[],
        replaceMemoryItems: (_) async {},
      ),
      localDataAvailable: false,
    );
    final controller = harness.controller;
    addTearDown(() {
      harness.dispose();
      remote.dispose();
    });
    await controller.load();
    harness.localDataAvailable = true;
    final first = controller.syncNow();
    await remote.firstFetchStarted.future.timeout(const Duration(seconds: 3));
    final operations =
        harness.container.read(localDiaryOperationsProvider.notifier);
    final started = Completer<void>();
    final finish = Completer<void>();
    final restore = operations.exclusive(() async {
      started.complete();
      await finish.future;
    });
    await expectLater(operations.exclusive(() async {}), throwsStateError);
    expect(started.isCompleted, isFalse);
    remote.releaseFirstFetch.complete();
    await first;
    await started.future;
    final queued = controller.syncNow();
    harness.localDataAvailable = false;
    finish.complete();
    await Future.wait([restore, queued]);
    expect(remote.fetchEntitiesCalls, 1);
    expect(harness.container.read(localDiaryOperationsProvider), isFalse);
    harness.localDataAvailable = true;
    await controller.syncNow();
    expect(remote.fetchEntitiesCalls, 2);
  });

  test('sync requested during an active run performs a second run', () async {
    SharedPreferences.setMockInitialValues({});
    final remote = _BlockingConnectedRemoteStore();
    final harness = SyncHarness(
      remote: remote,
      keyStore: _ConnectedKeyStore(),
      tombstones: SyncTombstoneStore(),
      data: SyncDataSources(
        readMemoryItems: () async => <MemoryItem>[],
        replaceMemoryItems: (_) async {},
      ),
      localDataAvailable: false,
    );
    final controller = harness.controller;
    addTearDown(() {
      harness.dispose();
      remote.dispose();
    });
    await controller.load();
    harness.localDataAvailable = true;

    final firstRun = controller.syncNow();
    await remote.firstFetchStarted.future;
    final repeatedRequest = controller.syncNow();
    remote.releaseFirstFetch.complete();

    await remote.secondFetchStarted.future.timeout(const Duration(seconds: 2));
    await Future.wait([firstRun, repeatedRequest]);
    expect(remote.fetchEntitiesCalls, 2);
  });
}

class _EmptyKeyStore extends SyncKeyStore {
  @override
  Future<AppCipher?> read(String userId) async => null;
}

class _ConnectedKeyStore extends SyncKeyStore {
  @override
  Future<AppCipher?> read(String userId) async {
    return AppCipher.fromKeyBytes(List<int>.generate(32, (index) => index));
  }
}

class _ConnectedRemoteStore extends _OAuthRemoteStore {
  _ConnectedRemoteStore() {
    completeGoogleSignIn();
  }

  int fetchEntitiesCalls = 0;

  @override
  Future<List<SyncRemoteEntity>> fetchEntities({int afterRevision = 0}) async {
    fetchEntitiesCalls++;
    return const [];
  }
}

class _BlockingConnectedRemoteStore extends _ConnectedRemoteStore {
  final firstFetchStarted = Completer<void>();
  final releaseFirstFetch = Completer<void>();
  final secondFetchStarted = Completer<void>();

  @override
  Future<List<SyncRemoteEntity>> fetchEntities({int afterRevision = 0}) async {
    fetchEntitiesCalls++;
    if (fetchEntitiesCalls == 1) {
      firstFetchStarted.complete();
      await releaseFirstFetch.future;
    } else if (fetchEntitiesCalls == 2) {
      secondFetchStarted.complete();
    }
    return const [];
  }
}

class _RecordingTombstoneStore extends SyncTombstoneStore {
  final _values = <SyncEntityKind, Map<String, DateTime>>{};

  @override
  Future<Map<String, DateTime>> read(
    String userId, {
    SyncEntityKind kind = SyncEntityKind.memoryItem,
  }) async =>
      {...?_values[kind]};

  @override
  Future<void> write(
    String userId,
    Map<String, DateTime> values, {
    SyncEntityKind kind = SyncEntityKind.memoryItem,
  }) async {
    _values[kind] = {...values};
  }

  @override
  Future<void> markDeleted(
    String userId,
    String id,
    DateTime deletedAt, {
    SyncEntityKind kind = SyncEntityKind.memoryItem,
  }) async {
    (_values[kind] ??= {})[id] = deletedAt;
  }
}

class _OAuthRemoteStore implements SyncRemoteStore {
  final _authChanges = StreamController<void>.broadcast();

  @override
  Future<Set<String>> listMediaNames() async => const {};

  @override
  Future<void> uploadMedia(String name, Uint8List bytes) async {}

  @override
  Future<Uint8List> downloadMedia(String name) async => Uint8List(0);

  @override
  Future<void> deleteMedia(Iterable<String> names) async {}
  String? _userId;
  @override
  String? get currentUserEmail => _userId == null ? null : 'test@example.com';

  @override
  String? get currentUserId => _userId;

  void completeGoogleSignIn() {
    _userId = 'google-user';
    _authChanges.add(null);
  }

  void dispose() => _authChanges.close();

  @override
  Future<bool> signInWithGoogle() async => true;

  @override
  Stream<void> watchAuthenticatedSession() => _authChanges.stream;

  @override
  Future<SyncVaultProfile?> fetchVaultProfile() async => null;

  @override
  Future<List<SyncRemoteEntity>> fetchEntities({int afterRevision = 0}) async =>
      const [];

  @override
  Future<void> applyEntities(List<SyncRemoteEntity> entities) async {}

  @override
  Future<void> createVaultProfile(SyncVaultProfile profile) async {}

  @override
  Future<void> signOut() async => _userId = null;

  @override
  Stream<SyncRemoteEntity?> watchChanges() => const Stream.empty();
}

class _ImmediateCountingOAuthStore extends _OAuthRemoteStore {
  int fetchVaultCalls = 0;
  final vaultStarted = Completer<void>();
  final releaseVault = Completer<void>();

  void emitAuthEvent() => _authChanges.add(null);

  @override
  Future<bool> signInWithGoogle() async {
    _userId = 'google-user';
    return true;
  }

  @override
  Future<SyncVaultProfile?> fetchVaultProfile() async {
    fetchVaultCalls++;
    if (!vaultStarted.isCompleted) vaultStarted.complete();
    await releaseVault.future;
    return null;
  }
}
