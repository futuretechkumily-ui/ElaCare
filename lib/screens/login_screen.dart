import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/auth_service.dart';
import '../services/sms_code.dart';
import '../state/app_state.dart';
import '../state/user_role.dart';
import 'common/brand.dart';
import 'common/app_theme.dart';

enum _Step { phone, otp, profile }

/// Screen 2: mobile OTP login, then name + role (first login only).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  _Step _step = _Step.phone;
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _name = TextEditingController();
  UserRole? _role;

  /// Advisor or admin role the admin gave this phone; skips the role grid.
  UserRole? _invited;
  String? _error;
  bool _busy = false;

  /// Seconds until "Resend OTP" is allowed.
  int _wait = 0;
  Timer? _timer;

  void _startTimer() {
    _timer?.cancel();
    setState(() => _wait = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait = _wait > 0 ? _wait - 1 : 0);
      if (_wait == 0) t.cancel();
    });
  }

  /// Fills in the code from the SMS and signs in, once the phone has read
  /// it (Android asks the user first).
  void _listenForSms(AppState app) {
    final reader = smsCodeReader;
    unawaited(() async {
      await reader.cancel();
      final code = await reader.waitForCode();
      if (!mounted || code == null || _step != _Step.otp || _busy) return;
      if (_otp.text.trim().isNotEmpty) return;
      _otp.text = code;
      await _verify(app);
    }());
  }

  void _backToPhone() {
    unawaited(smsCodeReader.cancel());
    _timer?.cancel();
    setState(() {
      _step = _Step.phone;
      _otp.clear();
      _error = null;
      _wait = 0;
    });
  }

  @override
  void dispose() {
    unawaited(smsCodeReader.cancel());
    _timer?.cancel();
    _phone.dispose();
    _otp.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AccountBlockedException {
      setState(() => _error = AppScope.of(context).t('login.blocked'));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendOtp(AppState app) => _run(() async {
    final phone = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (!AuthService.isValidPhone(phone)) {
      setState(() => _error = app.t('invalidPhone'));
      return;
    }
    await app.auth.sendOtp(phone);
    _otp.clear();
    setState(() => _step = _Step.otp);
    _startTimer();
    _listenForSms(app);
  });

  Future<void> _verify(AppState app) => _run(() async {
    final phone = _phone.text.replaceAll(RegExp(r'\D'), '');
    final ok = await app.auth.verifyOtp(phone, _otp.text.trim());
    if (!ok) {
      _otp.clear();
      setState(() => _error = app.t('invalidOtp'));
      return;
    }
    final existing = await app.auth.loadProfile();
    if (existing != null) {
      app.setProfile(existing);
    } else {
      final invited = await app.auth.invitedRole();
      setState(() {
        _invited = invited;
        _role = invited;
        _step = _Step.profile;
      });
    }
  });

  Future<void> _saveProfile(AppState app) => _run(() async {
    final p = await app.auth.saveProfile(
      name: _name.text.trim(),
      role: _role!,
      lang: app.lang.code,
    );
    app.setProfile(p);
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final children = <Widget>[
      Text(
        _step == _Step.profile ? app.t('whoAreYou') : app.t('login'),
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 20),
    ];

    switch (_step) {
      case _Step.phone:
        children.addAll([
          TextField(
            key: const Key('phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            decoration: InputDecoration(
              labelText: app.t('mobileNumber'),
              prefixText: '+91 ',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('get-otp'),
            onPressed: _busy ? null : () => _sendOtp(app),
            child: Text(app.t('getOtp')),
          ),
          const PoweredBy(),
        ]);
      case _Step.otp:
        children.addAll([
          Row(
            children: [
              Expanded(
                child: Text(
                  '+91 ${_phone.text}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton.icon(
                key: const Key('change-number'),
                onPressed: _busy ? null : _backToPhone,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(app.t('login.changeNumber')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('otp'),
            controller: _otp,
            keyboardType: TextInputType.number,
            maxLength: 6,
            // Lets the phone's keyboard/autofill offer the code from the SMS.
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: InputDecoration(labelText: app.t('enterOtp')),
          ),
          if (app.isDemo)
            Text(app.t('demoOtpHint'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('verify'),
            onPressed: _busy ? null : () => _verify(app),
            child: Text(app.t('verify')),
          ),
          const SizedBox(height: 8),
          Center(
            child: _wait > 0
                ? Text(
                    app.t('login.resendIn').replaceAll('{s}', '$_wait'),
                    key: const Key('resend-wait'),
                    style: theme.textTheme.bodySmall,
                  )
                : TextButton(
                    key: const Key('resend-otp'),
                    onPressed: _busy ? null : () => _sendOtp(app),
                    child: Text(app.t('login.resend')),
                  ),
          ),
        ]);
      case _Step.profile:
        children.addAll([
          TextField(
            key: const Key('name'),
            controller: _name,
            decoration: InputDecoration(labelText: app.t('yourName')),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          if (_invited != null)
            Card(
              key: const Key('invited-role'),
              color: _invited!.color.withValues(alpha: 0.1),
              child: ListTile(
                leading: Icon(
                  _invited!.icon,
                  color: context.ink(_invited!.color),
                ),
                title: Text(
                  tr(
                    'login.invited',
                    app.lang,
                  ).replaceAll('{role}', app.t(_invited!.labelKey)),
                ),
              ),
            )
          else
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                for (final r in UserRole.values.where((r) => r.selfSignup))
                  _RoleCard(
                    role: r,
                    selected: _role == r,
                    onTap: () => setState(() => _role = r),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('continue'),
            onPressed: _busy || _role == null || _name.text.trim().isEmpty
                ? null
                : () => _saveProfile(app),
            child: Text(app.t('continue')),
          ),
        ]);
    }

    if (_error != null) {
      children.addAll([
        const SizedBox(height: 12),
        Text(
          _error!,
          style: TextStyle(color: context.ink(theme.colorScheme.error)),
        ),
      ]);
    }

    final form = ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: children,
    );
    return PopScope(
      canPop: _step != _Step.otp,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step == _Step.otp) _backToPhone();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _step == _Step.otp
              ? IconButton(
                  key: const Key('otp-back'),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _backToPhone,
                )
              : null,
          backgroundColor: _step == _Step.phone ? Colors.transparent : null,
          foregroundColor: _step == _Step.phone ? Colors.white : null,
        ),
        extendBodyBehindAppBar: _step == _Step.phone,
        body: _step == _Step.phone
            ? PhotoWelcome(
                brand: BrandBlock(lang: app.lang, onPhoto: true),
                sheet: children,
              )
            : SafeArea(child: form),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.selected,
    required this.onTap,
  });
  final UserRole role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Material(
      color: selected
          ? role.color.withValues(alpha: 0.12)
          : context.tint(Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? role.color : const Color(0xFFD6DDD5),
          width: 1.5,
        ),
      ),
      child: InkWell(
        key: Key('role-${role.dbValue}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(role.icon, color: context.ink(role.color)),
              const Spacer(),
              Text(
                app.t(role.labelKey),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                app.t('${role.labelKey}.sub'),
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
