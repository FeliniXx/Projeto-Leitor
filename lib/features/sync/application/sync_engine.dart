import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../../core/database/daos/sync_dao.dart';
import '../domain/cloud_storage_provider.dart';
import '../domain/sync_delta_bundle.dart';

enum SyncStatus {
  idle,
  syncing,
  synced,
  offline,
  waitingForWifi,
  authRequired,
  error,
}

class SyncState {
  const SyncState({
    required this.status,
    this.providerType,
    this.lastSyncedAtMs,
    this.lastMergedCount = 0,
    this.lastPushedCount = 0,
    this.consecutiveFailures = 0,
    this.nextRetryDelay,
    this.lastError,
  });

  const SyncState.idle() : this(status: SyncStatus.idle);

  final SyncStatus status;
  final CloudProviderType? providerType;
  final int? lastSyncedAtMs;
  final int lastMergedCount;
  final int lastPushedCount;
  final int consecutiveFailures;
  final Duration? nextRetryDelay;
  final String? lastError;
}

/// Exponential backoff policy (`baseDelay * 2^(attempt - 1)`), capped at [maxDelay].
class SyncBackoffPolicy {
  const SyncBackoffPolicy({
    this.baseDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(minutes: 5),
  });

  final Duration baseDelay;
  final Duration maxDelay;

  Duration delayForAttempt(int attempt) {
    if (attempt <= 0) return Duration.zero;
    final exp = math.min(attempt - 1, 16);
    final ms = baseDelay.inMilliseconds * (1 << exp);
    return Duration(milliseconds: math.min(ms, maxDelay.inMilliseconds));
  }
}

/// Offline-first synchronization engine consuming `sync_queue` with exponential
/// backoff, deduplicated delta bundles, and lossless LWW/tombstone convergence.
class SyncEngine {
  SyncEngine({
    required SyncDao syncDao,
    String? deviceId,
    Future<String> Function()? deviceIdResolver,
    CloudStorageProvider? Function()? providerResolver,
    Future<bool> Function()? isOnline,
    Future<bool> Function()? isUnmeteredConnection,
    bool Function()? isAutoSyncEnabled,
    bool Function()? isWifiOnlyEnabled,
    SyncBackoffPolicy backoff = const SyncBackoffPolicy(),
    DateTime Function()? now,
  })  : assert(
          deviceId != null || deviceIdResolver != null,
          'Provide deviceId or deviceIdResolver',
        ),
        _syncDao = syncDao,
        _staticDeviceId = deviceId,
        _deviceIdResolver = deviceIdResolver,
        _providerResolver = providerResolver ?? (() => null),
        _isOnline = isOnline ?? (() async => true),
        _isUnmeteredConnection = isUnmeteredConnection ?? (() async => true),
        _isAutoSyncEnabled = isAutoSyncEnabled ?? (() => true),
        _isWifiOnlyEnabled = isWifiOnlyEnabled ?? (() => false),
        _backoff = backoff,
        _now = now ?? DateTime.now;

  final SyncDao _syncDao;
  final String? _staticDeviceId;
  final Future<String> Function()? _deviceIdResolver;
  final CloudStorageProvider? Function() _providerResolver;
  final Future<bool> Function() _isOnline;
  final Future<bool> Function() _isUnmeteredConnection;
  final bool Function() _isAutoSyncEnabled;
  final bool Function() _isWifiOnlyEnabled;
  final SyncBackoffPolicy _backoff;
  final DateTime Function() _now;

  Future<String> _resolveDeviceId() async {
    if (_deviceIdResolver != null) {
      return _deviceIdResolver();
    }
    return _staticDeviceId!;
  }

  final StreamController<SyncState> _controller =
      StreamController<SyncState>.broadcast();
  final Set<String> _appliedRemoteDeltas = {};
  SyncState _state = const SyncState.idle();
  bool _running = false;
  int _failures = 0;

  SyncState get state => _state;

  Stream<SyncState> get states async* {
    yield _state;
    yield* _controller.stream;
  }

  void _emit(SyncState next) {
    _state = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  /// Clears transient sync status and delta tracking (e.g., on disconnect).
  void resetToIdle() {
    _failures = 0;
    _appliedRemoteDeltas.clear();
    _emit(const SyncState.idle());
  }

  /// Runs automatic synchronization only when [isAutoSyncEnabled] allows it,
  /// honoring [isWifiOnlyEnabled] and [isUnmeteredConnection].
  Future<SyncState> runAutoSync() async {
    if (!_isAutoSyncEnabled()) {
      return _state;
    }
    return syncNow(respectWifiPolicy: true);
  }

  /// Runs one complete Push -> Pull -> Merge sync cycle.
  Future<SyncState> syncNow({bool respectWifiPolicy = false}) async {
    if (_running) return _state;
    final provider = _providerResolver();
    if (provider == null) {
      _emit(const SyncState.idle());
      return _state;
    }
    if (!await _isOnline()) {
      _emit(
        SyncState(
          status: SyncStatus.offline,
          providerType: provider.type,
          lastSyncedAtMs: _state.lastSyncedAtMs,
          consecutiveFailures: _failures,
        ),
      );
      return _state;
    }
    if (respectWifiPolicy &&
        _isWifiOnlyEnabled() &&
        !await _isUnmeteredConnection()) {
      _emit(
        SyncState(
          status: SyncStatus.waitingForWifi,
          providerType: provider.type,
          lastSyncedAtMs: _state.lastSyncedAtMs,
          consecutiveFailures: _failures,
          lastError:
              'Aguardando conexão Wi-Fi (economia de dados ativa nas Configurações).',
        ),
      );
      return _state;
    }

    _running = true;
    _emit(
      SyncState(
        status: SyncStatus.syncing,
        providerType: provider.type,
        lastSyncedAtMs: _state.lastSyncedAtMs,
        consecutiveFailures: _failures,
      ),
    );

    await _syncDao.compactQueue();
    final pending = await _syncDao.getPendingCloudEntries();
    final pendingIds = pending.map((e) => e.id).toList(growable: false);
    var pushedCount = 0;
    var mergedCount = 0;

    try {
      final activeDeviceId = await _resolveDeviceId();

      // 1. PUSH local pending queue entries as a compact delta file.
      if (pending.isNotEmpty) {
        final nowMs = _now().millisecondsSinceEpoch;
        final bundle = await _syncDao.exportDeltaBundle(
          deviceId: activeDeviceId,
          entries: pending,
          createdAtMs: nowMs,
        );
        if (!bundle.isEmpty) {
          final safeDevice = CloudPathSanitizer.sanitizeDeviceId(activeDeviceId);
          final remoteName = 'deltas/delta_${safeDevice}_$nowMs.sync.json';
          await provider.uploadFile(
            remoteName: remoteName,
            bytes: Uint8List.fromList(utf8.encode(bundle.toJsonString())),
          );
          _appliedRemoteDeltas.add(remoteName);
          pushedCount = pending.length;
        }
        await _syncDao.deleteQueueEntries(pendingIds);
      }

      // 2. PULL remote delta bundles from other devices and merge losslessly.
      final remoteFiles = await provider.listAppFiles(prefix: 'deltas/');
      remoteFiles.sort((a, b) => a.modifiedAtMs.compareTo(b.modifiedAtMs));

      for (final file in remoteFiles) {
        if (!file.name.endsWith('.sync.json')) continue;
        if (_appliedRemoteDeltas.contains(file.name)) continue;

        final rawBytes = await provider.downloadFile(file.name);
        if (rawBytes == null || rawBytes.isEmpty) continue;

        SyncDeltaBundle bundle;
        try {
          bundle = SyncDeltaBundle.fromJsonString(utf8.decode(rawBytes));
        } on FormatException {
          // Ignore incomplete/corrupt remote delta without blocking valid files.
          continue;
        }
        if (bundle.deviceId != activeDeviceId) {
          final report = await _syncDao.applyRemoteDeltaBundle(bundle);
          mergedCount += report.totalMerged;
        }
        _appliedRemoteDeltas.add(file.name);
      }

      _failures = 0;
      _emit(
        SyncState(
          status: SyncStatus.synced,
          providerType: provider.type,
          lastSyncedAtMs: _now().millisecondsSinceEpoch,
          lastPushedCount: pushedCount,
          lastMergedCount: mergedCount,
          consecutiveFailures: 0,
        ),
      );
      return _state;
    } on CloudStorageException catch (e) {
      if (e.isAuthError) {
        _emit(
          SyncState(
            status: SyncStatus.authRequired,
            providerType: provider.type,
            lastSyncedAtMs: _state.lastSyncedAtMs,
            consecutiveFailures: _failures,
            lastError: e.message,
          ),
        );
        return _state;
      }

      _failures++;
      final delay = _backoff.delayForAttempt(_failures);
      if (pendingIds.isNotEmpty) {
        await _syncDao.recordQueueFailure(pendingIds, e.message);
      }
      _emit(
        SyncState(
          status: SyncStatus.error,
          providerType: provider.type,
          lastSyncedAtMs: _state.lastSyncedAtMs,
          consecutiveFailures: _failures,
          nextRetryDelay: delay,
          lastError: e.message,
        ),
      );
      return _state;
    } catch (e) {
      _failures++;
      final delay = _backoff.delayForAttempt(_failures);
      if (pendingIds.isNotEmpty) {
        await _syncDao.recordQueueFailure(pendingIds, e.toString());
      }
      _emit(
        SyncState(
          status: SyncStatus.error,
          providerType: provider.type,
          lastSyncedAtMs: _state.lastSyncedAtMs,
          consecutiveFailures: _failures,
          nextRetryDelay: delay,
          lastError: e.toString(),
        ),
      );
      return _state;
    } finally {
      _running = false;
    }
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}
