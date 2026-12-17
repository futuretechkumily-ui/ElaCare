import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../offline/offline.dart';

/// Phone fingerprint / face / screen lock, behind an interface for tests.
abstract class DeviceAuth {
  Future<bool> available();
  Future<bool> authenticate(String reason);
}

class LocalDeviceAuth implements DeviceAuth {
  final _auth = LocalAuthentication();

  @override
  Future<bool> available() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}

class NoDeviceAuth implements DeviceAuth {
  @override
  Future<bool> available() async => false;
  @override
  Future<bool> authenticate(String reason) async => false;
}

/// Optional app lock: a 4-digit PIN, plus the phone's fingerprint or screen
/// lock when the user allows it. Asked when the app opens and when it comes
/// back after [relockAfter] in the background. Off by default.
class AppLock extends ChangeNotifier with WidgetsBindingObserver {
  AppLock({
    KeyValueStore? store,
    DeviceAuth? device,
    this.relockAfter = const Duration(minutes: 5),
    DateTime Function()? clock,
  }) : _store = store ?? MemoryStore(),
       device = device ?? NoDeviceAuth(),
       _clock = clock ?? DateTime.now;

  final KeyValueStore _store;
  final DeviceAuth device;
  final Duration relockAfter;
  final DateTime Function() _clock;

  String? _pinHash;
  String _salt = '';
  bool useDevice = false;
  bool _locked = false;
  DateTime? _pausedAt;

  bool get enabled => _pinHash != null;
  bool get locked => enabled && _locked;

  /// Reads the saved settings; locks at once when the lock is on.
  Future<void> load() async {
    final raw = await _store.read('app_lock');
    if (raw != null && raw.isNotEmpty) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        _pinHash = j['pin'] as String?;
        _salt = (j['salt'] as String?) ?? '';
        useDevice = j['device'] == true;
      } catch (_) {}
    }
    _locked = enabled;
    WidgetsBinding.instance.addObserver(this);
    notifyListeners();
  }

  Future<void> _save() => _store.write(
    'app_lock',
    enabled
        ? jsonEncode({'pin': _pinHash, 'salt': _salt, 'device': useDevice})
        : '',
  );

  String _hash(String pin) =>
      sha256.convert(utf8.encode('$_salt:$pin')).toString();

  static bool validPin(String pin) => RegExp(r'^\d{4}$').hasMatch(pin);

  Future<void> enable(String pin, {bool withDevice = false}) async {
    final r = Random.secure();
    _salt = base64Url.encode(List.generate(12, (_) => r.nextInt(256)));
    _pinHash = _hash(pin);
    useDevice = withDevice;
    _locked = false;
    await _save();
    notifyListeners();
  }

  Future<void> disable() async {
    _pinHash = null;
    useDevice = false;
    _locked = false;
    await _save();
    notifyListeners();
  }

  Future<void> setUseDevice(bool v) async {
    useDevice = v;
    await _save();
    notifyListeners();
  }

  bool unlockWithPin(String pin) {
    if (!enabled || _hash(pin) != _pinHash) return false;
    _locked = false;
    notifyListeners();
    return true;
  }

  Future<bool> unlockWithDevice(String reason) async {
    if (!useDevice) return false;
    final ok = await device.authenticate(reason);
    if (ok) {
      _locked = false;
      notifyListeners();
    }
    return ok;
  }

  /// Locks now (tests, or "lock" button).
  void lock() {
    if (!enabled) return;
    _locked = true;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _pausedAt ??= _clock();
    } else if (state == AppLifecycleState.resumed) {
      final away = _pausedAt == null
          ? Duration.zero
          : _clock().difference(_pausedAt!);
      _pausedAt = null;
      if (enabled && away >= relockAfter) lock();
    }
  }
}
