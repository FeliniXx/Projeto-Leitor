import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../core/database/daos/focus_dao.dart';
import '../../../core/platform/focus_mode_bridge.dart';

enum FocusPhase { idle, running, paused, completed, cancelled }

/// What happened with the system Do-Not-Disturb for the current session.
enum DndState {
  /// User opted out or no session yet.
  notRequested,

  /// System DND is on.
  active,

  /// Android policy access not granted: timer runs normally, DND stays off.
  permissionDenied,

  /// Platform can't toggle DND (iOS / desktop). iOS uses a Focus Filter instead.
  unsupported,

  /// Native call failed; timer unaffected.
  error,

  /// Previous DND state was restored (pause / cancel / complete).
  restored,

  /// User changed DND by hand during focus; we did not override their choice.
  userChanged,
}

class FocusSessionState {
  const FocusSessionState({
    required this.phase,
    required this.plannedSeconds,
    required this.elapsedSeconds,
    required this.dnd,
    this.sessionId,
    this.bookId,
  });

  const FocusSessionState.idle()
      : this(
          phase: FocusPhase.idle,
          plannedSeconds: 0,
          elapsedSeconds: 0,
          dnd: DndState.notRequested,
        );

  final FocusPhase phase;
  final int plannedSeconds;
  final int elapsedSeconds;
  final DndState dnd;
  final String? sessionId;
  final String? bookId;

  int get remainingSeconds =>
      (plannedSeconds - elapsedSeconds).clamp(0, plannedSeconds);

  bool get isActive =>
      phase == FocusPhase.running || phase == FocusPhase.paused;

  FocusSessionState copyWith({
    FocusPhase? phase,
    int? elapsedSeconds,
    DndState? dnd,
  }) {
    return FocusSessionState(
      phase: phase ?? this.phase,
      plannedSeconds: plannedSeconds,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      dnd: dnd ?? this.dnd,
      sessionId: sessionId,
      bookId: bookId,
    );
  }
}

/// Pomodoro timer persisted in `focus_sessions` with DND bridge.
///
/// Elapsed time is derived from the wall clock (not tick counting), so it stays
/// correct when the OS throttles timers while the screen is off. Every DND
/// native call is wrapped: failures or a denied permission never stop the timer.
class FocusSessionController {
  FocusSessionController({
    required FocusDao dao,
    required FocusModeBridge bridge,
    DateTime Function()? now,
    this.tickInterval = const Duration(seconds: 1),
    Uuid? uuid,
  })  : _dao = dao,
        _bridge = bridge,
        _now = now ?? DateTime.now,
        _uuid = uuid ?? const Uuid();

  final FocusDao _dao;
  final FocusModeBridge _bridge;
  final DateTime Function() _now;
  final Duration tickInterval;
  final Uuid _uuid;

  final StreamController<FocusSessionState> _controller =
      StreamController<FocusSessionState>.broadcast();
  FocusSessionState _state = const FocusSessionState.idle();

  Timer? _ticker;
  DateTime? _runStart;
  int _accumulatedSeconds = 0;
  bool _useSystemDnd = true;
  bool _finishing = false;

  FocusSessionState get state => _state;

  Stream<FocusSessionState> get states async* {
    yield _state;
    yield* _controller.stream;
  }

  void _emit(FocusSessionState next) {
    _state = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  int _currentElapsed() {
    final start = _runStart;
    if (start == null) return _accumulatedSeconds;
    return _accumulatedSeconds + _now().difference(start).inSeconds;
  }

  /// If the app died mid-focus on Android, DND may still be on from us.
  Future<void> recoverPendingRestore() async {
    final status = await _bridge.getStatus();
    if (status.pendingRestore && !_state.isActive) {
      await _bridge.restore();
    }
  }

  Future<void> start({
    required int plannedMinutes,
    String? bookId,
    bool useSystemDnd = true,
  }) async {
    if (_state.isActive) return;
    _useSystemDnd = useSystemDnd;
    _finishing = false;
    _accumulatedSeconds = 0;
    _runStart = _now();

    final id = _uuid.v4();
    await _dao.insertSession(
      id: id,
      bookId: bookId,
      plannedMinutes: plannedMinutes,
      startedAt: _now().millisecondsSinceEpoch,
    );

    _state = FocusSessionState(
      phase: FocusPhase.running,
      plannedSeconds: plannedMinutes * 60,
      elapsedSeconds: 0,
      dnd: DndState.notRequested,
      sessionId: id,
      bookId: bookId,
    );
    _emit(_state);
    _startTicker();

    await _applyDnd();
  }

  Future<void> _applyDnd() async {
    if (!_useSystemDnd) {
      _emit(_state.copyWith(dnd: DndState.notRequested));
      return;
    }
    final result = await _bridge.enable();
    if (_state.phase != FocusPhase.running) {
      // Session ended/paused while the native call was in flight.
      if (result.applied) await _bridge.restore();
      return;
    }
    if (result.applied) {
      _emit(_state.copyWith(dnd: DndState.active));
      return;
    }
    _emit(
      _state.copyWith(
        dnd: switch (result.failure) {
          FocusEnableFailure.permissionDenied => DndState.permissionDenied,
          FocusEnableFailure.unsupported => DndState.unsupported,
          _ => DndState.error,
        },
      ),
    );
  }

  Future<void> _restoreDnd() async {
    if (_state.dnd != DndState.active) return;
    final result = await _bridge.restore();
    _emit(
      _state.copyWith(
        dnd: result.userChangedDuringFocus
            ? DndState.userChanged
            : (result.restored ? DndState.restored : _state.dnd),
      ),
    );
  }

  /// Call after the user grants Android policy access from the settings screen.
  Future<void> retryDnd() async {
    if (_state.phase != FocusPhase.running) return;
    if (_state.dnd == DndState.active) return;
    await _applyDnd();
  }

  Future<void> openPermissionSettings() => _bridge.openPermissionSettings();

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(tickInterval, (_) => unawaited(refresh()));
  }

  /// Recomputes elapsed time from the clock and completes the session when due.
  Future<void> refresh() async {
    if (_state.phase != FocusPhase.running) return;
    final elapsed = _currentElapsed();
    if (elapsed >= _state.plannedSeconds) {
      await _finish(FocusPhase.completed);
      return;
    }
    if (elapsed != _state.elapsedSeconds) {
      _emit(_state.copyWith(elapsedSeconds: elapsed));
    }
  }

  Future<void> pause() async {
    if (_state.phase != FocusPhase.running) return;
    _accumulatedSeconds = _currentElapsed();
    _runStart = null;
    _ticker?.cancel();
    _emit(
      _state.copyWith(
        phase: FocusPhase.paused,
        elapsedSeconds: _accumulatedSeconds,
      ),
    );
    await _restoreDnd();
  }

  Future<void> resume() async {
    if (_state.phase != FocusPhase.paused) return;
    _runStart = _now();
    _emit(_state.copyWith(phase: FocusPhase.running));
    _startTicker();
    await _applyDnd();
  }

  Future<void> cancel() async {
    if (!_state.isActive) return;
    await _finish(FocusPhase.cancelled);
  }

  Future<void> _finish(FocusPhase terminal) async {
    if (_finishing) return;
    _finishing = true;
    _ticker?.cancel();

    final elapsed = _currentElapsed().clamp(0, _state.plannedSeconds);
    _runStart = null;
    _accumulatedSeconds = elapsed;
    _emit(_state.copyWith(phase: terminal, elapsedSeconds: elapsed));

    await _restoreDnd();

    final id = _state.sessionId;
    if (id != null) {
      await _dao.finishSession(
        id: id,
        completedSeconds: elapsed,
        endedAt: _now().millisecondsSinceEpoch,
      );
    }
  }

  /// Returns to idle so a new session can start (after completed/cancelled).
  void reset() {
    if (_state.isActive) return;
    _emit(const FocusSessionState.idle());
  }

  Future<void> dispose() async {
    _ticker?.cancel();
    if (_state.isActive) await _finish(FocusPhase.cancelled);
    await _controller.close();
  }
}
