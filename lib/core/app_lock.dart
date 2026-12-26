import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import 'local_data.dart';

/// Optional biometric / PIN lock for the app. The PIN is kept in the secure
/// enclave and verified locally; biometrics are used when the device supports
/// them.
class AppLockService {
  AppLockService._();

  static final AppLockService instance = AppLockService._();

  static const _pinKey = 'ilm_nafi_app_pin_v1';
  static const _storage = FlutterSecureStorage();

  final LocalAuthentication _auth = LocalAuthentication();

  bool get enabled => LocalData.instance.appLockEnabled;

  Future<bool> canUseBiometrics() async {
    try {
      return await _auth.isDeviceSupported() || await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({String reason = 'Unlock Ilm Nafi'}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> savePin(String pin) async {
    try {
      await _storage.write(key: _pinKey, value: pin);
    } catch (_) {}
  }

  static Future<bool> hasPin() async {
    try {
      final value = await _storage.read(key: _pinKey);
      return value != null && value.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> verifyPin(String pin) async {
    try {
      final stored = await _storage.read(key: _pinKey);
      return stored != null && stored.isNotEmpty && stored == pin;
    } catch (_) {
      return false;
    }
  }

  static Future<void> clearPin() async {
    try {
      await _storage.delete(key: _pinKey);
    } catch (_) {}
  }
}

/// Full-screen lock shown when the app is opened or resumed with the lock on.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  late bool _locked = LocalData.instance.appLockEnabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!LocalData.instance.loaded) {
      LocalData.instance.ensureLoaded().then((_) {
        if (mounted && LocalData.instance.appLockEnabled) {
          setState(() => _locked = true);
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && LocalData.instance.appLockEnabled) {
      if (mounted) setState(() => _locked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_locked) {
      return AppLockScreen(
        onUnlocked: () => setState(() => _locked = false),
      );
    }
    return widget.child;
  }
}

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _pin = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _biometric() async {
    if (_busy) return;
    final canUse = await AppLockService.instance.canUseBiometrics();
    if (!canUse || !mounted) return;
    final ok = await AppLockService.instance.authenticate();
    if (ok && mounted) widget.onUnlocked();
  }

  Future<void> _verify() async {
    setState(() => _busy = true);
    final ok = await AppLockService.verifyPin(_pin.text.trim());
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
      return;
    }
    setState(() {
      _busy = false;
      _error = 'That PIN does not match. Try again.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: Color(0xFF155C52),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_outline, color: Color(0xFFE7B967), size: 34),
                ),
                const SizedBox(height: 22),
                const Text('Ilm Nafi is locked',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Unlock with biometrics or your PIN.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF687873))),
                const SizedBox(height: 22),
                TextField(
                  controller: _pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    labelText: 'PIN',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _verify(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12)),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _verify,
                    child: _busy
                        ? const SizedBox(
                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Unlock'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(onPressed: _biometric, child: const Text('Use biometrics')),
              ]),
            ),
          ),
        ),
      );
}
