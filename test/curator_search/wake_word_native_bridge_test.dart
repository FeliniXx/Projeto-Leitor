import 'dart:async';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/platform/platform_channels.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/library_home_view.dart';
import 'package:projeto_leitor/features/curator_search/domain/wake_word_engine.dart';
import 'package:projeto_leitor/features/settings/domain/app_settings.dart';
import 'package:projeto_leitor/features/settings/presentation/settings_screen.dart';

Future<void> _sendNativeCall(
  String method, [
  dynamic arguments,
]) async {
  const codec = StandardMethodCodec();
  final data = codec.encodeMethodCall(MethodCall(method, arguments));
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
    PlatformChannels.wakeWord,
    data,
    (_) {},
  );
}

Future<void> _teardownDriftWidget(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 25)),
  );
  await db.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(PlatformChannels.wakeWord);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  group('WakeWord MethodChannel Bridge & Permissions', () {
    testWidgets(
        'cold-start with enableWakeWord=false does not request mic or invoke capture',
        (tester) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });

      final store = InMemoryAppSettingsStore(
        const AppSettings(
          enableEntranceAnimation: false,
          enableWakeWord: false,
        ),
      );
      final db = AppDatabase.forTesting(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            appSettingsStoreProvider.overrideWithValue(store),
          ],
          child: MaterialApp(
            home: LibraryHomeView(onOpenBook: (_) {}),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      expect(calls, isEmpty);

      await _teardownDriftWidget(tester, db);
    });

    test(
        'enabling Hey Curador requests permission, routes onTranscript with cooldown, and stops immediately on disable',
        () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'startWakeWordCapture') return true;
        return null;
      });

      var now = DateTime(2026, 12, 7, 20, 0, 0);
      final source = MethodChannelSpeechFrameSource(channel: channel);
      addTearDown(source.dispose);
      final engine = OfflineKeywordWakeWordEngine(
        source: source,
        clock: () => now,
        detectionCooldown: const Duration(milliseconds: 1200),
      );
      addTearDown(engine.dispose);

      final detections = <WakeWordDetection>[];
      final sub = engine.detections.listen(detections.add);
      addTearDown(sub.cancel);

      final store = InMemoryAppSettingsStore(
        const AppSettings(enableWakeWord: false),
      );
      final container = ProviderContainer(
        overrides: [
          appSettingsStoreProvider.overrideWithValue(store),
          speechFrameSourceProvider.overrideWithValue(source),
          wakeWordEngineProvider.overrideWithValue(engine),
        ],
      );
      addTearDown(container.dispose);

      // Hydrate without triggering capture.
      container.read(appSettingsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(calls, isEmpty);

      // User turns ON "Hey, Curador!" -> requests permission on demand.
      await container
          .read(appSettingsProvider.notifier)
          .setWakeWordEnabled(true);
      expect(
        calls.where((c) => c.method == 'startWakeWordCapture'),
        hasLength(1),
      );
      expect(
        (calls.first.arguments as Map)['requestPermission'],
        isTrue,
      );
      expect(engine.isMicrophoneActive, isTrue);
      expect(engine.state, WakeWordState.listening);

      // Native transcript triggers detection.
      await _sendNativeCall(
        'onTranscript',
        'Hey, Curador! mostrar favoritos',
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(detections, hasLength(1));
      expect(detections.single.greeting, kCuratorGreeting);
      expect(detections.single.trailingCommand, 'mostrar favoritos');

      // Duplicate rapid transcript within cooldown is ignored.
      now = now.add(const Duration(milliseconds: 400));
      await _sendNativeCall(
        'onTranscript',
        'Hey, Curador! mostrar favoritos',
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(detections, hasLength(1));

      // After cooldown expires, new detection works.
      now = now.add(const Duration(milliseconds: 1300));
      await _sendNativeCall(
        'onTranscript',
        'Ei, Curador! limpar filtros',
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(detections, hasLength(2));
      expect(detections.last.trailingCommand, 'limpar filtros');

      // Disabling immediately shuts down native listener.
      await container
          .read(appSettingsProvider.notifier)
          .setWakeWordEnabled(false);
      expect(engine.isMicrophoneActive, isFalse);
      expect(engine.state, WakeWordState.stopped);
      expect(
        calls.where((c) => c.method == 'stopWakeWordCapture'),
        hasLength(1),
      );
    });

    testWidgets(
        'denied RECORD_AUDIO reverts toggle, sets permissionDenied state, and Settings offers openAppSettings',
        (tester) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'startWakeWordCapture') {
          throw PlatformException(
            code: 'permission_denied',
            message: 'Permissão RECORD_AUDIO negada pelo usuário.',
          );
        }
        if (call.method == 'openAppSettings') {
          return true;
        }
        return null;
      });

      final source = MethodChannelSpeechFrameSource(channel: channel);
      addTearDown(source.dispose);
      final engine = OfflineKeywordWakeWordEngine(source: source);
      addTearDown(engine.dispose);
      final store = InMemoryAppSettingsStore(
        const AppSettings(enableWakeWord: false),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appSettingsStoreProvider.overrideWithValue(store),
            speechFrameSourceProvider.overrideWithValue(source),
            wakeWordEngineProvider.overrideWithValue(engine),
          ],
          child: const MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      // Tap toggle -> denied by OS -> reverted to false, permissionDenied shown.
      await tester.tap(find.byKey(const ValueKey('toggle-wake-word')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      expect(engine.isMicrophoneActive, isFalse);
      expect(engine.state, WakeWordState.permissionDenied);
      expect(store.current.enableWakeWord, isFalse);
      expect(
        find.textContaining('Permissão de microfone negada'),
        findsOneWidget,
      );

      final openSettingsBtn =
          find.byKey(const ValueKey('btn-open-mic-settings'));
      expect(openSettingsBtn, findsOneWidget);

      await tester.tap(openSettingsBtn);
      await tester.pump();
      expect(
        calls.where((c) => c.method == 'openAppSettings'),
        hasLength(1),
      );
    });

    testWidgets(
        'background transitions and native onCaptureStopped immediately release mic without aborting permission prompt',
        (tester) async {
      final calls = <MethodCall>[];
      Completer<bool>? pendingPermissionPrompt;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'startWakeWordCapture') {
          final completer = pendingPermissionPrompt;
          if (completer != null) {
            return completer.future;
          }
          return true;
        }
        return null;
      });

      final source = MethodChannelSpeechFrameSource(channel: channel);
      addTearDown(source.dispose);
      final engine = OfflineKeywordWakeWordEngine(source: source);
      addTearDown(engine.dispose);
      final store = InMemoryAppSettingsStore(
        const AppSettings(
          enableEntranceAnimation: false,
          enableWakeWord: false,
        ),
      );
      final db = AppDatabase.forTesting(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            appSettingsStoreProvider.overrideWithValue(store),
            speechFrameSourceProvider.overrideWithValue(source),
            wakeWordEngineProvider.overrideWithValue(engine),
          ],
          child: MaterialApp(
            home: LibraryHomeView(onOpenBook: (_) {}),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      final element = tester.element(find.byType(LibraryHomeView));
      final container = ProviderScope.containerOf(element);

      // Simulate runtime permission dialog causing brief AppLifecycleState.inactive
      // BEFORE microphone becomes active: must NOT call stopWakeWordCapture.
      final permissionCompleter = Completer<bool>();
      pendingPermissionPrompt = permissionCompleter;
      final startFuture = container
          .read(appSettingsProvider.notifier)
          .setWakeWordEnabled(true);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(calls.where((c) => c.method == 'stopWakeWordCapture'), isEmpty);

      permissionCompleter.complete(true);
      pendingPermissionPrompt = null;
      await startFuture;
      expect(engine.isMicrophoneActive, isTrue);
      expect(engine.state, WakeWordState.listening);

      // Moving to paused/background stops listener immediately.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(engine.isMicrophoneActive, isFalse);
      expect(engine.state, WakeWordState.stopped);
      expect(
        calls.where((c) => c.method == 'stopWakeWordCapture'),
        hasLength(1),
      );

      // Returning to foreground resumes WITHOUT prompting permission again.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      final lastStart =
          calls.lastWhere((c) => c.method == 'startWakeWordCapture');
      expect((lastStart.arguments as Map)['requestPermission'], isFalse);
      expect(engine.isMicrophoneActive, isTrue);

      // Native background stop notification also stops Dart state cleanly.
      await _sendNativeCall(
        'onCaptureStopped',
        <String, Object?>{'reason': 'background'},
      );
      await tester.pump();
      expect(engine.isMicrophoneActive, isFalse);
      expect(engine.state, WakeWordState.stopped);

      await _teardownDriftWidget(tester, db);
    });

    test('stopListening during pending startCapture prevents dangling mic capture',
        () async {
      final calls = <MethodCall>[];
      final gate = Completer<bool>();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'startWakeWordCapture') {
          return gate.future;
        }
        return null;
      });

      final source = MethodChannelSpeechFrameSource(channel: channel);
      addTearDown(source.dispose);
      final engine = OfflineKeywordWakeWordEngine(source: source);
      addTearDown(engine.dispose);

      final startFuture = engine.startListening();
      await Future<void>.delayed(Duration.zero);

      // User disables or app goes background before startCapture finishes.
      await engine.stopListening();
      gate.complete(true);
      await startFuture;

      expect(engine.isMicrophoneActive, isFalse);
      expect(engine.state, WakeWordState.stopped);
      expect(
        calls.where((c) => c.method == 'stopWakeWordCapture').length,
        greaterThanOrEqualTo(2),
      );
    });
  });
}
