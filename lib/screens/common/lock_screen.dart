import 'package:material_ui/material_ui.dart';

import '../../security/app_lock.dart';
import '../../state/app_state.dart';
import 'brand.dart';

/// Covers the app while it is locked: PIN, or the phone's fingerprint /
/// screen lock. "Forgot PIN" logs out (the next login needs an OTP).
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pin = TextEditingController();
  String? _error;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    final app = AppScope.of(context);
    if (app.lock.useDevice) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _device(app));
    }
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _device(AppState app) =>
      app.lock.unlockWithDevice(app.t('lock.title'));

  void _tryPin(AppState app, String v) {
    if (v.length < 4) return;
    if (!app.lock.unlockWithPin(v)) {
      _pin.clear();
      setState(() => _error = app.t('lock.wrongPin'));
    }
  }

  Future<void> _forgot(AppState app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(app.t('lock.forgotAsk')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.t('cancel.short')),
          ),
          FilledButton(
            key: const Key('lock-forgot-yes'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.t('logout')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.lock.disable();
    await app.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      key: const Key('lock-screen'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            const Center(child: ElaLogo(size: 88)),
            const SizedBox(height: 16),
            Text(
              app.t('lock.title'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 24),
            TextField(
              key: const Key('lock-pin'),
              controller: _pin,
              autofocus: !app.lock.useDevice,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, letterSpacing: 16),
              decoration: InputDecoration(
                labelText: app.t('lock.enterPin'),
                errorText: _error,
                counterText: '',
              ),
              onChanged: (v) => _tryPin(app, v),
            ),
            if (app.lock.useDevice) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('lock-device'),
                onPressed: () => _device(app),
                icon: const Icon(Icons.fingerprint),
                label: Text(app.t('lock.unlock')),
              ),
            ],
            const SizedBox(height: 24),
            TextButton(
              key: const Key('lock-forgot'),
              onPressed: () => _forgot(app),
              child: Text(app.t('lock.forgot'), textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

/// Account screen tile: turn the lock on (PIN twice, optional fingerprint)
/// or off.
class AppLockTile extends StatelessWidget {
  const AppLockTile({super.key});

  Future<void> _turnOn(BuildContext context, AppState app) async {
    final first = TextEditingController();
    final second = TextEditingController();
    final canDevice = await app.lock.device.available();
    var withDevice = canDevice;
    String? error;
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(app.t('lock.setting')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('lock-new-pin'),
                controller: first,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(labelText: app.t('lock.newPin')),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('lock-repeat-pin'),
                controller: second,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: app.t('lock.repeatPin'),
                  errorText: error,
                ),
              ),
              if (canDevice)
                CheckboxListTile(
                  key: const Key('lock-use-device'),
                  contentPadding: EdgeInsets.zero,
                  value: withDevice,
                  title: Text(app.t('lock.useDevice')),
                  onChanged: (v) => setD(() => withDevice = v ?? false),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(app.t('cancel.short')),
            ),
            FilledButton(
              key: const Key('lock-save'),
              onPressed: () async {
                if (!AppLock.validPin(first.text)) {
                  setD(() => error = app.t('lock.enterPin'));
                  return;
                }
                if (first.text != second.text) {
                  setD(() => error = app.t('lock.mismatch'));
                  return;
                }
                await app.lock.enable(first.text, withDevice: withDevice);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(app.t('lock.save')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.lock,
      builder: (context, _) => SwitchListTile(
        key: const Key('app-lock'),
        secondary: const Icon(Icons.lock_outline),
        title: Text(app.t('lock.setting')),
        subtitle: Text(app.t('lock.settingSub')),
        value: app.lock.enabled,
        onChanged: (on) => on ? _turnOn(context, app) : app.lock.disable(),
      ),
    );
  }
}
