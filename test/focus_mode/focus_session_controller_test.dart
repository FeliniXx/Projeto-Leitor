import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/features/focus_mode/domain/focus_mode_bridge.dart';
import 'package:projeto_leitor/features/focus_mode/domain/focus_session_controller.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_ports.dart';

class _FakeFocusBridge implements FocusModeBridge {
  FocusStatus status = const FocusStatus(
    platform: 'android',
    supportsSystemDnd: true,
    permissionGranted: true,
  );
  FocusEnableResult enableResult = const FocusEnableResult.applied();
  FocusRestoreResult restoreResult = const FocusRestoreResult(restored: true);

  int enableCalls = 0;
  int restoreCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<FocusStatus> getStatus() async => status;

  @override
  Future<void> openPermissionSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<FocusEnableResult> enable() async {
    enableCalls++;
    return enableResult;
  }

  @override
  Future<FocusRestoreResult> restore() async {
    restoreCalls++;
    return restoreResult;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FocusSessionController', () {
    late AppDatabase db;
    late _FakeFocusBridge bridge;
    late DateTime clock;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      bridge = _FakeFocusBridge();
      clock = DateTime(2026, 12, 4, 15, 0, 0);

      final nowMs = clock.millisecondsSinceEpoch;
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-focus',
          title: 'Foco Profundo',
          fileHash: 'hash-focus',
          spineColorHex: '#2F5249',
          pageCount: const Value(200),
          addedAt: nowMs,
          updatedAt: nowMs,
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    FocusSessionController buildController() => FocusSessionController(
          dao: db.focusDao,
          bridge: bridge,
          now: () => clock,
          tickInterval: const Duration(hours: 1), // drive manually via refresh()
        );

    test('enables DND on start, restores on completion, and persists focus_sessions',
        () async {
      final controller = buildController();

      await controller.start(plannedMinutes: 1, bookId: 'book-focus');
      expect(controller.state.phase, FocusPhase.running);
      expect(controller.state.dnd, DndState.active);
      expect(bridge.enableCalls, equals(1));
      final sessionId = controller.state.sessionId!;

      // Advance wall clock by 60s and refresh -> completes session & restores DND.
      clock = clock.add(const Duration(seconds: 60));
      await controller.refresh();

      expect(controller.state.phase, FocusPhase.completed);
      expect(controller.state.dnd, DndState.restored);
      expect(bridge.restoreCalls, equals(1));

      final row = await db.focusDao.findById(sessionId);
      expect(row, isNotNull);
      expect(row!.completedSeconds, equals(60));
      expect(row.endedAt, isNotNull);
      expect(
        await db.focusDao.totalCompletedSeconds(bookId: 'book-focus'),
        equals(60),
      );

      await controller.dispose();
    });

    test('restores DND on pause and cancel, and re-enables on resume', () async {
      final controller = buildController();
      await controller.start(plannedMinutes: 25, bookId: 'book-focus');
      expect(bridge.enableCalls, equals(1));

      clock = clock.add(const Duration(seconds: 30));
      await controller.pause();
      expect(controller.state.phase, FocusPhase.paused);
      expect(controller.state.dnd, DndState.restored);
      expect(bridge.restoreCalls, equals(1));

      await controller.resume();
      expect(controller.state.phase, FocusPhase.running);
      expect(controller.state.dnd, DndState.active);
      expect(bridge.enableCalls, equals(2));

      clock = clock.add(const Duration(seconds: 15));
      await controller.cancel();
      expect(controller.state.phase, FocusPhase.cancelled);
      expect(controller.state.dnd, DndState.restored);
      expect(bridge.restoreCalls, equals(2));

      final row = await db.focusDao.findById(controller.state.sessionId!);
      expect(row?.completedSeconds, equals(45));

      await controller.dispose();
    });

    test('permission denied keeps Pomodoro running and allows retryDnd() once granted',
        () async {
      bridge.enableResult =
          const FocusEnableResult.failed(FocusEnableFailure.permissionDenied);
      final controller = buildController();

      await controller.start(plannedMinutes: 10);
      expect(controller.state.phase, FocusPhase.running);
      expect(controller.state.dnd, DndState.permissionDenied);

      // Timer still counts normally despite denied DND permission.
      clock = clock.add(const Duration(seconds: 120));
      await controller.refresh();
      expect(controller.state.elapsedSeconds, equals(120));
      expect(controller.state.remainingSeconds, equals(480));

      // User grants permission in settings and returns: retryDnd activates DND.
      await controller.openPermissionSettings();
      expect(bridge.openSettingsCalls, equals(1));

      bridge.enableResult = const FocusEnableResult.applied();
      await controller.retryDnd();
      expect(controller.state.dnd, DndState.active);

      await controller.cancel();
      expect(bridge.restoreCalls, equals(1));
      await controller.dispose();
    });

    test('respects manual user DND change and recovers pending restore after crash',
        () async {
      bridge.restoreResult =
          const FocusRestoreResult(restored: false, userChangedDuringFocus: true);
      final controller = buildController();

      await controller.start(plannedMinutes: 5);
      await controller.cancel();
      expect(controller.state.dnd, DndState.userChanged);

      // Simulate cold start after app killed mid-focus
      bridge.status = const FocusStatus(
        platform: 'android',
        supportsSystemDnd: true,
        permissionGranted: true,
        pendingRestore: true,
      );
      final controller2 = buildController();
      await controller2.recoverPendingRestore();
      expect(bridge.restoreCalls, equals(2));

      await controller.dispose();
      await controller2.dispose();
    });
  });

  group('MethodChannel bridges', () {
    test('MethodChannelFocusBridge decodes status, permissionDenied, and userChanged',
        () async {
      const channel = MethodChannel('projeto_leitor/focus_test');
      var nextMethod = '';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        nextMethod = call.method;
        switch (call.method) {
          case 'getStatus':
            return {
              'platform': 'android',
              'supportsSystemDnd': true,
              'permissionGranted': false,
              'pendingRestore': false,
              'focusFilterActive': false,
            };
          case 'enableDnd':
            return {'applied': false, 'reason': 'permission_denied'};
          case 'restoreDnd':
            return {'restored': false, 'userChanged': true};
          default:
            return null;
        }
      });

      final bridge = MethodChannelFocusBridge(channel: channel);
      final status = await bridge.getStatus();
      expect(status.platform, 'android');
      expect(status.permissionGranted, isFalse);

      final enable = await bridge.enable();
      expect(enable.applied, isFalse);
      expect(enable.failure, FocusEnableFailure.permissionDenied);

      final restore = await bridge.restore();
      expect(restore.restored, isFalse);
      expect(restore.userChangedDuringFocus, isTrue);
      expect(nextMethod, 'restoreDnd');

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('MethodChannelTtsBridge awaits onDone callback and forwards remoteCommands',
        () async {
      const channel = MethodChannel('projeto_leitor/tts_test');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'speak') {
          final id = (call.arguments as Map)['id'] as int;
          unawaited(
            Future<void>.microtask(() async {
              await messenger.handlePlatformMessage(
                channel.name,
                const StandardMethodCodec().encodeMethodCall(
                  MethodCall('onDone', {'id': id}),
                ),
                (_) {},
              );
            }),
          );
        }
        return null;
      });

      final bridge = MethodChannelTtsBridge(channel: channel);
      final remoteFuture = bridge.remoteCommands.first;

      await bridge.speak('Olá leitor', rate: 1.1);
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('remoteCommand', {'command': 'pause'}),
        ),
        (_) {},
      );
      expect(await remoteFuture, equals('pause'));

      messenger.setMockMethodCallHandler(channel, null);
    });
  });
}
