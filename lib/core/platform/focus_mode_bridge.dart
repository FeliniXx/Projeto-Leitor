import 'package:flutter/services.dart';

import 'platform_channels.dart';

/// Capability / permission snapshot of the OS "Do Not Disturb" integration.
class FocusStatus {
  const FocusStatus({
    required this.platform,
    required this.supportsSystemDnd,
    required this.permissionGranted,
    this.pendingRestore = false,
    this.focusFilterActive = false,
  });

  const FocusStatus.unsupported()
      : this(
          platform: 'unsupported',
          supportsSystemDnd: false,
          permissionGranted: false,
        );

  /// `android`, `ios` or `unsupported`.
  final String platform;

  /// Android: the app can toggle system DND (after the user grants policy access).
  /// iOS: always `false` — third-party apps cannot toggle Focus.
  final bool supportsSystemDnd;

  /// Android: `NotificationManager.isNotificationPolicyAccessGranted`.
  final bool permissionGranted;

  /// Android: a previous DND state is still saved (app died mid-focus).
  final bool pendingRestore;

  /// iOS: the user's Focus is currently running our `SetFocusFilterIntent`.
  final bool focusFilterActive;
}

enum FocusEnableFailure { permissionDenied, unsupported, error }

class FocusEnableResult {
  const FocusEnableResult.applied() : this._(true, null);
  const FocusEnableResult.failed(FocusEnableFailure failure)
      : this._(false, failure);
  const FocusEnableResult._(this.applied, this.failure);

  final bool applied;
  final FocusEnableFailure? failure;
}

class FocusRestoreResult {
  const FocusRestoreResult({
    required this.restored,
    this.userChangedDuringFocus = false,
    this.reason,
  });

  final bool restored;

  /// The user changed DND manually while focusing: we left their choice alone.
  final bool userChangedDuringFocus;
  final String? reason;
}

/// Native Do-Not-Disturb / Focus integration.
abstract class FocusModeBridge {
  Future<FocusStatus> getStatus();

  /// Opens the OS screen where the user grants policy access (Android) or the
  /// app's settings page (iOS).
  Future<void> openPermissionSettings();

  /// Turns on system DND, remembering the previous interruption filter.
  Future<FocusEnableResult> enable();

  /// Restores exactly the DND state that existed before [enable].
  Future<FocusRestoreResult> restore();
}

/// [PlatformChannels.focus] MethodChannel implementation. Never throws:
/// platform errors are mapped to results so the Pomodoro timer keeps running.
class MethodChannelFocusBridge implements FocusModeBridge {
  MethodChannelFocusBridge({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.focus);

  final MethodChannel _channel;

  @override
  Future<FocusStatus> getStatus() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('getStatus');
      if (map == null) return const FocusStatus.unsupported();
      return FocusStatus(
        platform: (map['platform'] as String?) ?? 'unsupported',
        supportsSystemDnd: map['supportsSystemDnd'] == true,
        permissionGranted: map['permissionGranted'] == true,
        pendingRestore: map['pendingRestore'] == true,
        focusFilterActive: map['focusFilterActive'] == true,
      );
    } on MissingPluginException {
      return const FocusStatus.unsupported();
    } on PlatformException {
      return const FocusStatus.unsupported();
    }
  }

  @override
  Future<void> openPermissionSettings() async {
    try {
      await _channel.invokeMethod<void>('openPermissionSettings');
    } on MissingPluginException {
      // No native side.
    } on PlatformException {
      // Settings screen unavailable.
    }
  }

  @override
  Future<FocusEnableResult> enable() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('enableDnd');
      if (map?['applied'] == true) return const FocusEnableResult.applied();
      switch (map?['reason']) {
        case 'permission_denied':
          return const FocusEnableResult.failed(
            FocusEnableFailure.permissionDenied,
          );
        case 'unsupported':
          return const FocusEnableResult.failed(FocusEnableFailure.unsupported);
        default:
          return const FocusEnableResult.failed(FocusEnableFailure.error);
      }
    } on MissingPluginException {
      return const FocusEnableResult.failed(FocusEnableFailure.unsupported);
    } on PlatformException {
      return const FocusEnableResult.failed(FocusEnableFailure.error);
    }
  }

  @override
  Future<FocusRestoreResult> restore() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('restoreDnd');
      return FocusRestoreResult(
        restored: map?['restored'] == true,
        userChangedDuringFocus: map?['userChanged'] == true,
        reason: map?['reason'] as String?,
      );
    } on MissingPluginException {
      return const FocusRestoreResult(restored: false, reason: 'unsupported');
    } on PlatformException {
      return const FocusRestoreResult(restored: false, reason: 'error');
    }
  }
}
