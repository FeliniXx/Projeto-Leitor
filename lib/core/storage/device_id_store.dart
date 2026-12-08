import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Provides a stable, installation-unique identifier for multi-device delta sync.
abstract class DeviceIdStore {
  Future<String> getOrCreateDeviceId();
}

/// Persists a generated `dev_<uuid>` identifier atomically inside the app
/// support directory so every device keeps a distinct identity across restarts.
class FileDeviceIdStore implements DeviceIdStore {
  FileDeviceIdStore({
    Future<Directory> Function()? directoryProvider,
    Uuid? uuid,
  })  : _directoryProvider =
            directoryProvider ?? getApplicationSupportDirectory,
        _uuid = uuid ?? const Uuid();

  final Future<Directory> Function() _directoryProvider;
  final Uuid _uuid;

  String? _cachedId;

  @override
  Future<String> getOrCreateDeviceId() async {
    final cached = _cachedId;
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    try {
      final dir = await _directoryProvider();
      final file = File(p.join(dir.path, 'device_id.txt'));
      if (await file.exists()) {
        final stored = (await file.readAsString()).trim();
        if (stored.isNotEmpty && stored != 'local-device') {
          _cachedId = stored;
          return stored;
        }
      }

      final generated = 'dev_${_uuid.v4()}';
      _cachedId = generated;
      await dir.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(generated, flush: true);
      if (await file.exists()) {
        await file.delete();
      }
      await tmp.rename(file.path);
      return generated;
    } catch (_) {
      final fallback = _cachedId ?? 'dev_${_uuid.v4()}';
      _cachedId = fallback;
      return fallback;
    }
  }
}

/// Deterministic in-memory [DeviceIdStore] for unit and widget tests.
class InMemoryDeviceIdStore implements DeviceIdStore {
  InMemoryDeviceIdStore([String? deviceId])
      : _deviceId = deviceId ?? 'dev_${const Uuid().v4()}';

  final String _deviceId;

  @override
  Future<String> getOrCreateDeviceId() async => _deviceId;
}
