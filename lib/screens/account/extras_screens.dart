import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../account/extras.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../common/brand.dart';
import '../common/future_load.dart';
import '../support/support_screens.dart';
import '../common/app_theme.dart';

/// Where the app can be downloaded (used in the refer-a-friend message).
const appDownloadUrl = websiteUrl;

/// Opens the phone's share sheet with a text. Tests replace it.
Future<void> Function(String text) shareText = (text) async {
  await SharePlus.instance.share(ShareParams(text: text));
};

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// The account screen rows added in Batch 7.
class AccountExtrasTiles extends StatelessWidget {
  const AccountExtrasTiles({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.profile!;
    void go(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    return Column(
      children: [
        if (app.canUsePlanterView)
          ListTile(
            key: const Key('account-planter-view'),
            leading: const Icon(Icons.eco_outlined),
            title: Text(app.t('pv.switch')),
            subtitle: Text(app.t('pv.switchSub')),
            trailing: Switch(
              key: const Key('planter-view-switch'),
              value: app.planterView,
              onChanged: (on) {
                app.setPlanterView(on);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
          ),
        if (needsGst(p.role))
          ListTile(
            key: const Key('account-gst'),
            leading: const Icon(Icons.verified_outlined),
            title: Text(app.t('gst.title')),
            subtitle: Text(app.t('gst.sub')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go(const GstScreen()),
          ),
        ListTile(
          key: const Key('account-notify'),
          leading: const Icon(Icons.notifications_active_outlined),
          title: Text(app.t('ns.title')),
          subtitle: Text(app.t('ns.sub')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => go(const NotifySettingsScreen()),
        ),
        if (!p.role.isStaff)
          ListTile(
            key: const Key('account-refer'),
            leading: const Icon(Icons.card_giftcard_outlined),
            title: Text(app.t('ref.title')),
            subtitle: Text(app.t('ref.sub')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go(const ReferScreen()),
          ),
        if (p.role != UserRole.admin)
          ListTile(
            key: const Key('account-support-chat'),
            leading: const Icon(Icons.chat_outlined),
            title: Text(app.t('sup.title')),
            subtitle: Text(app.t('sup.sub')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go(const SupportChatScreen()),
          ),
      ],
    );
  }
}

/// Orange strip on the planter screens while a dealer / dryer / store
/// owner uses them; one tap goes back to their business screens.
class PlanterViewFrame extends StatelessWidget {
  const PlanterViewFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Column(
      children: [
        Material(
          color: const Color(0xFF1E5B3A),
          child: SafeArea(
            bottom: false,
            child: InkWell(
              key: const Key('planter-view-back'),
              onTap: () => app.setPlanterView(false),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.eco, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        app.t('pv.banner'),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        app.t('pv.back'),
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}

/// A button on the dealer / dryer / store home that opens the planter screens.
class PlanterViewButton extends StatelessWidget {
  const PlanterViewButton({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (!app.canUsePlanterView) return const SizedBox.shrink();
    return IconButton(
      key: const Key('planter-view-open'),
      tooltip: app.t('pv.switch'),
      icon: const Icon(Icons.eco_outlined),
      onPressed: () => app.setPlanterView(true),
    );
  }
}

// ---------------------------------------------------------------------

class NotifySettingsScreen extends StatefulWidget {
  const NotifySettingsScreen({super.key});

  @override
  State<NotifySettingsScreen> createState() => _NotifySettingsScreenState();
}

class _NotifySettingsScreenState extends State<NotifySettingsScreen> {
  late Future<NotifySettings> _load;
  NotifySettings? _s;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    _load = app.extras.notifySettings(app.profile!);
  }

  Future<void> _save(NotifySettings s) async {
    final app = AppScope.read(context);
    final old = _s;
    setState(() => _s = s);
    try {
      await app.extras.saveNotifySettings(app.profile!, s);
    } catch (_) {
      if (!mounted) return;
      setState(() => _s = old);
      _toast(context, app.t('error.generic'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.profile!.role;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('ns.title'))),
      body: FutureLoad<NotifySettings>(
        future: _load,
        onRetry: () => setState(() {
          _load = app.extras.notifySettings(app.profile!);
        }),
        builder: (context, loaded) {
          final s = _s ??= loaded;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Text(
                app.t('ns.help'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (final c in notifyCategoriesFor(role))
                SwitchListTile(
                  key: Key('ns-$c'),
                  title: Text(app.t('ns.cat.$c')),
                  subtitle: Text(app.t('ns.catSub.$c')),
                  value: !s.muted.contains(c),
                  onChanged: (on) => _save(
                    s.copyWith(
                      muted: on ? ({...s.muted}..remove(c)) : {...s.muted, c},
                    ),
                  ),
                ),
              if (role == UserRole.buyer && !s.muted.contains('lots')) ...[
                const Divider(),
                ListTile(
                  title: Text(app.t('ns.lotKm')),
                  subtitle: Text(app.t('ns.lotKmSub')),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: RadiusChips(
                    keyPrefix: 'ns-km',
                    value: s.lotAlertKm,
                    choices: const [25, 50, 100],
                    onChanged: (km) => _save(s.copyWith(lotAlertKm: () => km)),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                app.t('ns.always'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Choice chips for a distance limit; null means "any distance".
class RadiusChips extends StatelessWidget {
  const RadiusChips({
    super.key,
    required this.value,
    required this.onChanged,
    this.choices = const [5, 10, 25, 50],
    this.keyPrefix = 'km',
  });
  final int? value;
  final ValueChanged<int?> onChanged;
  final List<int> choices;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final km in choices)
          ChoiceChip(
            key: Key('$keyPrefix-$km'),
            label: Text('$km km'),
            selected: value == km,
            onSelected: (_) => onChanged(km),
          ),
        ChoiceChip(
          key: Key('$keyPrefix-any'),
          label: Text(app.t('km.any')),
          selected: value == null,
          onSelected: (_) => onChanged(null),
        ),
      ],
    );
  }
}

/// The planter's own distance limit, shared by dryers, stores and dealers.
class PlanterRadiusBar extends StatelessWidget {
  const PlanterRadiusBar({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          const Icon(Icons.near_me_outlined, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: RadiusChips(
                value: app.radiusKm,
                onChanged: app.setRadiusKm,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------

class GstScreen extends StatefulWidget {
  const GstScreen({super.key});

  @override
  State<GstScreen> createState() => _GstScreenState();
}

class _GstScreenState extends State<GstScreen> {
  late Future<GstInfo> _load;
  final _gst = TextEditingController();
  final _name = TextEditingController();
  final _licence = TextEditingController();
  bool _busy = false;
  bool _edit = false;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    _load = app.extras.myGst(app.profile!);
  }

  @override
  void dispose() {
    _gst.dispose();
    _name.dispose();
    _licence.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final app = AppScope.read(context);
    final g = _gst.text.replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (!gstinValid(g)) {
      _toast(context, app.t('gst.err.gst_invalid'));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.extras.submitGst(
        app.profile!,
        g,
        _name.text,
        licence: _licence.text,
      );
      if (!mounted) return;
      _toast(context, app.t('gst.sent'));
      setState(() {
        _edit = false;
        _load = app.extras.myGst(app.profile!);
      });
    } on ExtrasException catch (e) {
      if (mounted) _toast(context, app.t('gst.err.${e.code}'));
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('gst.title'))),
      body: FutureLoad<GstInfo>(
        future: _load,
        onRetry: () => setState(() {
          _load = app.extras.myGst(app.profile!);
        }),
        builder: (context, g) {
          final showForm =
              _edit ||
              g.status == GstStatus.none ||
              g.status == GstStatus.rejected;
          final (color, icon) = switch (g.status) {
            GstStatus.verified => (Colors.green.shade700, Icons.verified),
            GstStatus.pending => (Colors.orange.shade800, Icons.hourglass_top),
            GstStatus.rejected => (Colors.red.shade700, Icons.error_outline),
            GstStatus.none => (Colors.grey.shade700, Icons.info_outline),
          };
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                key: const Key('gst-status'),
                child: ListTile(
                  leading: Icon(icon, color: context.ink(color)),
                  title: Text(
                    app.t('gst.status.${g.status.name}'),
                    style: TextStyle(
                      color: context.ink(color),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    [
                      if (g.gstin != null) g.gstin!,
                      if (g.legalName != null) g.legalName!,
                      if (g.licenceNo != null)
                        '${app.t('b2b.licence')}: ${g.licenceNo}',
                      if (g.note != null) '${app.t('gst.note')}: ${g.note}',
                    ].join('\n').ifEmpty(app.t('gst.needed')),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                app.t(
                  app.profile!.role == UserRole.b2b ? 'b2b.gstWhy' : 'gst.why',
                ),
              ),
              const SizedBox(height: 16),
              if (showForm) ...[
                TextField(
                  key: const Key('gst-number'),
                  controller: _gst,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 15,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9A-Za-z]')),
                  ],
                  decoration: InputDecoration(
                    labelText: app.t('gst.number'),
                    hintText: '32ABCDE1234F1Z5',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('gst-name'),
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: app.t('gst.legalName'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (app.profile!.role == UserRole.b2b) ...[
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('gst-licence'),
                    controller: _licence,
                    decoration: InputDecoration(
                      labelText: app.t('b2b.licence'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('gst-submit'),
                  onPressed: _busy ? null : _submit,
                  icon: const Icon(Icons.send),
                  label: Text(app.t('gst.submit')),
                ),
              ] else
                OutlinedButton.icon(
                  key: const Key('gst-change'),
                  onPressed: () => setState(() {
                    _edit = true;
                    _gst.text = g.gstin ?? '';
                    _name.text = g.legalName ?? '';
                    _licence.text = g.licenceNo ?? '';
                  }),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(app.t('gst.change')),
                ),
            ],
          );
        },
      ),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// Shown on the dealer's home until a GST number is given.
class GstBanner extends StatefulWidget {
  const GstBanner({super.key});

  @override
  State<GstBanner> createState() => _GstBannerState();
}

class _GstBannerState extends State<GstBanner> {
  Future<GstInfo>? _load;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    if (needsGst(app.profile!.role)) {
      _load ??= app.extras.myGst(app.profile!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (_load == null) return const SizedBox.shrink();
    return FutureBuilder<GstInfo>(
      future: _load,
      builder: (context, snap) {
        final g = snap.data;
        if (g == null || g.status == GstStatus.verified) {
          return const SizedBox.shrink();
        }
        final pending = g.status == GstStatus.pending;
        final b2b = app.profile!.role == UserRole.b2b;
        return Card(
          key: const Key('gst-banner'),
          color: pending
              ? context.tint(Colors.orange.shade50)
              : context.tint(Colors.red.shade50),
          child: ListTile(
            leading: Icon(
              pending ? Icons.hourglass_top : Icons.warning_amber,
              color: pending
                  ? Colors.orange.shade800
                  : context.ink(Colors.red.shade700),
            ),
            title: Text(
              app.t(
                pending
                    ? (b2b ? 'b2b.bannerPending' : 'gst.bannerPending')
                    : (b2b ? 'b2b.banner' : 'gst.banner'),
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const GstScreen()));
              if (!mounted) return;
              setState(() {
                _load = app.extras.myGst(app.profile!);
              });
            },
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------

class ReferScreen extends StatefulWidget {
  const ReferScreen({super.key});

  @override
  State<ReferScreen> createState() => _ReferScreenState();
}

class _ReferScreenState extends State<ReferScreen> {
  late Future<ReferralInfo> _load;
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    final ex = app.extras;
    if (ex is DemoExtrasRepository) ex.rememberForReferral(app.profile!);
    _load = ex.myReferrals(app.profile!);
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  String _message(AppState app, String code) => app
      .t('ref.message')
      .replaceAll('{code}', code)
      .replaceAll('{link}', appDownloadUrl);

  Future<void> _claim() async {
    final app = AppScope.read(context);
    setState(() => _busy = true);
    try {
      final name = await app.extras.claimReferral(app.profile!, _code.text);
      if (!mounted) return;
      _toast(context, app.t('ref.claimed').replaceAll('{name}', name));
      setState(() {
        _load = app.extras.myReferrals(app.profile!);
      });
    } on ExtrasException catch (e) {
      if (mounted) _toast(context, app.t('ref.err.${e.code}'));
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('ref.title'))),
      body: FutureLoad<ReferralInfo>(
        future: _load,
        onRetry: () => setState(() {
          _load = app.extras.myReferrals(app.profile!);
        }),
        builder: (context, r) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Icon(
              Icons.card_giftcard,
              size: 56,
              color: context.ink(Color(0xFF1E5B3A)),
            ),
            const SizedBox(height: 8),
            Text(app.t('ref.how'), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: Text(app.t('ref.yourCode')),
                subtitle: SelectableText(
                  r.code,
                  key: const Key('ref-code'),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                trailing: IconButton(
                  tooltip: app.t('ref.copy'),
                  icon: const Icon(Icons.copy),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: r.code));
                    if (context.mounted) _toast(context, app.t('ref.copied'));
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const Key('ref-share'),
              onPressed: () => shareText(_message(app, r.code)),
              icon: const Icon(Icons.share),
              label: Text(app.t('ref.share')),
            ),
            const SizedBox(height: 12),
            Text(
              app
                  .t('ref.stats')
                  .replaceAll('{n}', '${r.count}')
                  .replaceAll('{days}', '${r.days}'),
              key: const Key('ref-stats'),
              textAlign: TextAlign.center,
            ),
            if (!r.claimed) ...[
              const Divider(height: 32),
              Text(
                app.t('ref.haveCode'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('ref-friend-code'),
                      controller: _code,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 8,
                      decoration: InputDecoration(
                        labelText: app.t('ref.friendCode'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('ref-claim'),
                    // The theme makes filled buttons full width; in a row
                    // that would ask for infinite width and break the screen.
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(72, 52),
                    ),
                    onPressed: _busy ? null : _claim,
                    child: Text(app.t('ref.apply')),
                  ),
                ],
              ),
              Text(
                app.t('ref.within7'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------

/// Planter: cardamom dealers near the farm (names only; the phone opens
/// after a quote is accepted).
class NearbyDealersScreen extends StatefulWidget {
  const NearbyDealersScreen({super.key, this.lat, this.lon});
  final double? lat;
  final double? lon;

  @override
  State<NearbyDealersScreen> createState() => _NearbyDealersScreenState();
}

class _NearbyDealersScreenState extends State<NearbyDealersScreen> {
  Future<List<NearbyDealer>>? _load;
  int? _km;

  void _reload(AppState app) {
    _km = app.radiusKm;
    _load = app.extras.nearbyDealers(
      app.profile!,
      lat: widget.lat,
      lon: widget.lon,
      km: _km,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    if (_load == null || _km != app.radiusKm) _reload(app);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('dealers.title'))),
      body: Column(
        children: [
          const PlanterRadiusBar(),
          Expanded(
            child: FutureLoad<List<NearbyDealer>>(
              future: _load!,
              onRetry: () => setState(() => _reload(app)),
              builder: (context, list) => list.isEmpty
                  ? Center(child: Text(app.t('dealers.none')))
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        Text(
                          app.t('dealers.help'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        for (final d in list)
                          Card(
                            child: ListTile(
                              key: Key('dealer-${d.id}'),
                              leading: const Icon(Icons.sell_outlined),
                              title: Text(d.name),
                              subtitle: Text(
                                [
                                  if (d.place != null && d.place!.isNotEmpty)
                                    d.place!,
                                  if (d.km != null)
                                    '${d.km!.toStringAsFixed(1)} km',
                                ].join(' · '),
                              ),
                              trailing: d.gstVerified
                                  ? Tooltip(
                                      message: app.t('gst.status.verified'),
                                      child: const Icon(
                                        Icons.verified,
                                        color: Colors.green,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
