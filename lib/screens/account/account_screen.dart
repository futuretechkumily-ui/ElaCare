import '../staff/staff_self_screens.dart';

import 'package:material_ui/material_ui.dart';

import '../common/lock_screen.dart';

import '../../l10n/strings.dart';
import '../../services/auth_service.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../common/brand.dart';
import '../common/call_buttons.dart';
import '../common/location_actions.dart';
import '../help/help_screen.dart';
import '../plan/plan_screen.dart';
import '../family/family_screen.dart';
import 'extras_screens.dart';
import '../common/app_theme.dart';

/// App-bar button that opens the account screen.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return IconButton(
      key: const Key('account'),
      tooltip: app.t('account.title'),
      icon: const Icon(Icons.account_circle_outlined),
      onPressed: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const AccountScreen())),
    );
  }
}

/// Asks before signing out, because logging in again needs an OTP.
Future<void> confirmLogout(BuildContext context) async {
  final app = AppScope.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(app.t('logout.ask')),
      actions: [
        TextButton(
          key: const Key('logout-no'),
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(app.t('cancel.short')),
        ),
        FilledButton(
          key: const Key('logout-yes'),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(app.t('logout')),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final nav = Navigator.of(context);
  await app.signOut();
  nav.popUntil((r) => r.isFirst);
}

/// App-bar log-out button; asks first.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return IconButton(
      key: const Key('logout'),
      tooltip: app.t('logout'),
      icon: const Icon(Icons.logout),
      onPressed: () => confirmLogout(context),
    );
  }
}

/// Name, phone, role, support, privacy policy, log out, delete account.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _delete(BuildContext context, AppState app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteDialog(),
    );
    if (ok != true || !context.mounted) return;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await app.deleteAccount();
      nav.popUntil((r) => r.isFirst);
      messenger.showSnackBar(SnackBar(content: Text(app.t('account.deleted'))));
    } on AccountDeleteException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e.reason.contains('last_admin')
                ? app.t('account.lastAdmin')
                : app.t('account.deleteFailed'),
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(app.t('account.deleteFailed'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.profile;
    if (p == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: Text(app.t('account.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(p.name),
            subtitle: Text(
              '${app.t('account.role')}: ${app.t(p.role.labelKey)}',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.phone_outlined),
            title: Text(p.phone),
            subtitle: Text(app.t('account.phone')),
          ),
          if (!p.role.isStaff) const StaffJobsCard(),
          ListTile(
            key: const Key('account-language'),
            leading: const Icon(Icons.translate),
            title: Text(app.t('account.language')),
            subtitle: Text(app.lang.nativeName),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => pickLanguage(context),
          ),
          ListTile(
            key: const Key('help'),
            leading: const Icon(Icons.ondemand_video_outlined),
            title: Text(app.t('help.title')),
            subtitle: Text(app.t('help.sub')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const HelpScreen())),
          ),
          if (!app.acting)
            ListTile(
              key: const Key('account-tour'),
              leading: const Icon(Icons.tour_outlined),
              title: Text(app.t('walk.replay')),
              subtitle: Text(app.t('walk.replaySub')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                app.replayWalkthrough(p.role);
              },
            ),
          if (app.subscription case final s?)
            ListTile(
              key: const Key('account-plan'),
              leading: const Icon(Icons.workspace_premium_outlined),
              title: Text(app.t('plan.title')),
              subtitle: Text(planLine(app, s)),
              trailing: s.price == null
                  ? null
                  : const Icon(Icons.chevron_right),
              onTap: s.price == null
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PlanScreen()),
                    ),
            ),
          if (!p.role.isStaff)
            ListTile(
              key: const Key('account-family'),
              leading: const Icon(Icons.family_restroom),
              title: Text(app.t('fam.title')),
              subtitle: Text(app.t('fam.sub')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const FamilyScreen())),
            ),
          if (p.role == UserRole.planter)
            ListTile(
              key: const Key('account-simple-home'),
              leading: const Icon(Icons.grid_view),
              title: Text(app.t('home.simpleSetting')),
              subtitle: Text(app.t('home.simpleSettingSub')),
              trailing: Switch(
                value: app.simpleHome,
                onChanged: app.setSimpleHome,
              ),
            ),
          ListTile(
            key: const Key('account-theme'),
            leading: Icon(
              app.themeMode == ThemeMode.dark
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
            ),
            title: Text(app.t('theme.title')),
            subtitle: Text(app.t('theme.${app.themeMode.name}')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final m = await showDialog<ThemeMode>(
                context: context,
                builder: (c) => SimpleDialog(
                  title: Text(app.t('theme.title')),
                  children: [
                    for (final m in ThemeMode.values.reversed)
                      ListTile(
                        key: Key('theme-${m.name}'),
                        leading: Icon(
                          m == app.themeMode
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                        ),
                        title: Text(app.t('theme.${m.name}')),
                        onTap: () => Navigator.pop(c, m),
                      ),
                  ],
                ),
              );
              if (m != null) app.setThemeMode(m);
            },
          ),
          const AccountExtrasTiles(),
          if (p.role != UserRole.planter) const MyLocationTile(),
          const AppLockTile(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: Text(app.t('account.support')),
            subtitle: const Text(supportEmail),
            onTap: () => openLink(Uri(scheme: 'mailto', path: supportEmail)),
          ),
          ListTile(
            key: const Key('account-website'),
            leading: const Icon(Icons.language),
            title: Text(app.t('web.site')),
            subtitle: const Text('elacare.in'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => openLink(Uri.parse(websiteUrl)),
          ),
          ListTile(
            key: const Key('privacy'),
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(app.t('account.privacy')),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => openLink(Uri.parse(privacyUrl)),
          ),
          ListTile(
            key: const Key('terms'),
            leading: const Icon(Icons.gavel_outlined),
            title: Text(app.t('account.terms')),
            subtitle: Text(app.t('account.termsSub')),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => openLink(Uri.parse(termsUrl)),
          ),
          const Divider(),
          ListTile(
            key: const Key('account-logout'),
            leading: const Icon(Icons.logout),
            title: Text(app.t('logout')),
            onTap: () => confirmLogout(context),
          ),
          if (!app.acting)
            ListTile(
              key: const Key('delete-account'),
              leading: Icon(
                Icons.delete_forever_outlined,
                color: context.ink(Color(0xFFB3261E)),
              ),
              title: Text(
                app.t('account.delete'),
                style: TextStyle(color: context.ink(Color(0xFFB3261E))),
              ),
              onTap: () => _delete(context, app),
            ),
          const SizedBox(height: 16),
          const PoweredBy(),
        ],
      ),
    );
  }
}

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  bool _sure = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AlertDialog(
      title: Text(app.t('account.delete')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(app.t('account.deleteBody')),
            CheckboxListTile(
              key: const Key('delete-sure'),
              contentPadding: EdgeInsets.zero,
              value: _sure,
              onChanged: (v) => setState(() => _sure = v ?? false),
              title: Text(app.t('account.deleteCheck')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(app.t('admin.cancel')),
        ),
        FilledButton(
          key: const Key('delete-yes'),
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xFFB3261E),
            minimumSize: const Size(0, 40),
          ),
          onPressed: _sure ? () => Navigator.pop(context, true) : null,
          child: Text(app.t('account.deleteYes')),
        ),
      ],
    );
  }
}

/// Lets a signed-in user switch the app language; saved on the phone and in
/// the profile, so notifications follow it too.
Future<void> pickLanguage(BuildContext context) async {
  final app = AppScope.read(context);
  final picked = await showDialog<AppLang>(
    context: context,
    builder: (c) => SimpleDialog(
      title: Text(app.t('account.language')),
      children: [
        for (final l in AppLang.values)
          ListTile(
            key: Key('lang-${l.code}'),
            leading: Icon(
              l == app.lang
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
            ),
            title: Text(l.nativeName),
            subtitle: Text(l.englishName),
            onTap: () => Navigator.pop(c, l),
          ),
      ],
    ),
  );
  if (picked == null || picked == app.lang) return;
  app.setLanguage(picked);
  final p = app.profile;
  if (p != null) {
    app.setProfile(
      Profile(
        id: p.id,
        name: p.name,
        phone: p.phone,
        role: p.role,
        lang: picked.code,
      ),
    );
  }
  try {
    await app.auth.saveLanguage(picked.code);
  } catch (_) {}
}
