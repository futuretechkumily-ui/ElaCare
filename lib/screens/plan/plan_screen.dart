import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../billing/billing.dart';
import '../../billing/play_store.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../../util/format.dart';
import '../account/account_screen.dart';
import '../auction/auction_screen.dart';
import '../common/brand.dart';
import '../common/call_buttons.dart';
import '../common/app_theme.dart';

String _day(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

String _fill(String text, Map<String, Object> v) =>
    text.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => '${v[m[1]] ?? m[0]}');

/// One line under a plan, e.g. "Free trial until 14-02-2027".
String planLine(AppState app, Subscription s) {
  final now = app.clock();
  return switch (s.accessAt(now)) {
    Access.free => app.t('plan.free'),
    Access.trial => _fill(app.t('plan.trialUntil'), {
      'date': _day(s.trialEndsAt!),
    }),
    Access.paid when s.paidUntil != null && s.paidUntil!.isAfter(now) => _fill(
      app.t('plan.paidUntil'),
      {'date': _day(s.paidUntil!)},
    ),
    Access.paid => app.t('plan.pending'),
    Access.expired => app.t('plan.trialOver'),
  };
}

/// Puts a thin "Free trial: N days left" strip above a role's home.
class TrialFrame extends StatelessWidget {
  const TrialFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.subscription;
    if (s == null || s.accessAt(app.clock()) != Access.trial) return child;
    final left = s.trialDaysLeft(app.clock());
    final urgent = left <= 7;
    return Column(
      children: [
        Material(
          color: urgent
              ? context.tint(Color(0xFFFFF1D6))
              : context.tint(Color(0xFFE6F2EA)),
          child: SafeArea(
            bottom: false,
            child: InkWell(
              key: const Key('trial-banner'),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const PlanScreen())),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.hourglass_bottom,
                      size: 18,
                      color: urgent
                          ? context.ink(Color(0xFF8A5A00))
                          : context.ink(Color(0xFF1E5B3A)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _fill(app.t('plan.trialLeft'), {'n': left}),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      app.t('plan.see'),
                      style: TextStyle(
                        color: context.ink(Color(0xFF1E5B3A)),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 18),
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

/// Home screen once the trial is over and nothing is paid:
/// the plan and how to pay, plus auction prices, which stay free.
class PlanLockedHome extends StatelessWidget {
  const PlanLockedHome({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.profile!;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: p.role.color,
        foregroundColor: Colors.white,
        title: Text(p.name),
        actions: [const AccountButton(), const LogoutButton()],
      ),
      body: ListView(
        key: const Key('plan-locked'),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            app.t('plan.trialOver'),
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(app.t('plan.trialOverBody')),
          const SizedBox(height: 12),
          const PayCard(),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              key: const Key('locked-auction'),
              leading: Icon(Icons.show_chart, color: context.ink(p.role.color)),
              title: Text(app.t('auction.title')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const AuctionScreen())),
            ),
          ),
          const PoweredBy(),
        ],
      ),
    );
  }
}

/// Plan status and payment, opened from the trial strip or the account.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.subscription;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('plan.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (s != null)
            ListTile(
              key: const Key('plan-status'),
              leading: const Icon(Icons.workspace_premium_outlined),
              title: Text(planLine(app, s)),
            ),
          if (s != null && s.price != null) ...[
            if (s.accessAt(app.clock()) == Access.paid && !s.pending)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(app.t('plan.renew')),
              ),
            const PayCard(),
          ],
        ],
      ),
    );
  }
}

/// Price, "Pay by UPI" button and the reference number box.
class PayCard extends StatefulWidget {
  const PayCard({super.key});

  @override
  State<PayCard> createState() => _PayCardState();
}

class _PayCardState extends State<PayCard> {
  final _ref = TextEditingController();
  bool _busy = false;
  bool _showQr = false;

  @override
  void dispose() {
    _ref.dispose();
    super.dispose();
  }

  Future<void> _openUpi(AppState app, int price) async {
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await openLink(upiPayUri(price, 'Ela-Care ${app.profile!.phone}'));
    } catch (_) {}
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('plan.noUpiApp'))));
    }
  }

  Future<void> _send(AppState app) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!validUpiRef(_ref.text)) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('plan.badRef'))));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.billing.submitPayment(app.profile!, _ref.text);
      _ref.clear();
      await app.refreshSubscription();
      messenger.showSnackBar(SnackBar(content: Text(app.t('plan.sent'))));
    } on PaymentException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            app.t(e.reason == 'ref' ? 'plan.badRef' : 'plan.failed'),
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('plan.failed'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.subscription;
    final price = s?.price;
    if (s == null || price == null) return const SizedBox.shrink();
    final color = s.role.color;
    final perDay = (price / 365).toStringAsFixed(price < 1000 ? 2 : 0);
    return Card(
      key: const Key('pay-card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              app.t(s.role.labelKey),
              style: TextStyle(
                color: context.ink(color),
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              _fill(app.t('plan.yearly'), {
                'price': formatInr(price).replaceAll('₹', ''),
              }),
              key: const Key('plan-price'),
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(_fill(app.t('plan.perDay'), {'d': perDay})),
            if (s.pending) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      app.t('plan.pending'),
                      key: const Key('plan-pending'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ] else if (app.play != null) ...[
              const Divider(height: 24),
              const PlayPayButton(),
            ] else ...[
              const Divider(height: 24),
              Text(app.t('plan.step1')),
              const SizedBox(height: 8),
              if (upiId.isEmpty)
                Text(
                  app.t('plan.noUpi'),
                  key: const Key('plan-no-upi'),
                  style: TextStyle(color: context.ink(Color(0xFF8A5A00))),
                )
              else ...[
                SelectableText('${app.t('plan.upiId')}: $upiId'),
                const SizedBox(height: 8),
                FilledButton.icon(
                  key: const Key('pay-upi'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: color,
                  ),
                  onPressed: () => _openUpi(app, price),
                  icon: const Icon(Icons.currency_rupee),
                  label: Text(
                    _fill(app.t('plan.payUpi'), {
                      'price': formatInr(price).replaceAll('₹', ''),
                    }),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('copy-upi'),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(const ClipboardData(text: upiId));
                    messenger.showSnackBar(
                      SnackBar(content: Text(app.t('plan.copied'))),
                    );
                  },
                  icon: const Icon(Icons.copy),
                  label: Text(app.t('plan.copyUpi')),
                ),
                TextButton.icon(
                  key: const Key('show-qr'),
                  onPressed: () => setState(() => _showQr = !_showQr),
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('QR'),
                ),
                if (_showQr) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      key: const Key('upi-qr'),
                      color: context.tint(Colors.white),
                      padding: const EdgeInsets.all(8),
                      child: QrImageView(
                        data: upiPayUri(
                          price,
                          'Ela-Care ${app.profile!.phone}',
                        ).toString(),
                        size: 180,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    app.t('plan.qrHint'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
              const SizedBox(height: 12),
              Text(app.t('plan.step2')),
              const SizedBox(height: 8),
              TextField(
                key: const Key('upi-ref'),
                controller: _ref,
                keyboardType: TextInputType.visiblePassword,
                maxLength: 40,
                decoration: InputDecoration(labelText: app.t('plan.ref')),
              ),
              FilledButton(
                key: const Key('send-ref'),
                onPressed: _busy ? null : () => _send(app),
                child: Text(app.t('plan.send')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Admin: UPI payments waiting for a check against the bank statement.
class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  Future<List<Payment>>? _list;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _list ??= AppScope.of(context).billing.pending();
  }

  Future<void> _decide(Payment p, bool approve) async {
    final app = AppScope.of(context);
    await app.billing.decide(p.id, approve: approve);
    if (!mounted) return;
    setState(() {
      _list = app.billing.pending();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: UserRole.admin.color,
        foregroundColor: Colors.white,
        title: Text(app.t('admin.payments')),
      ),
      body: FutureBuilder<List<Payment>>(
        future: _list,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return Center(child: Text(app.t('pay.empty')));
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Text(app.t('admin.paymentsSub')),
              const SizedBox(height: 8),
              for (final p in items)
                Card(
                  key: Key('payment-${p.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${formatInr(p.amount)} · ${p.name}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        Text('${app.t(p.role.labelKey)} · ${p.phone}'),
                        SelectableText('${app.t('pay.ref')} ${p.upiRef}'),
                        Text(_day(p.at)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                key: Key('reject-${p.id}'),
                                onPressed: () => _decide(p, false),
                                child: Text(app.t('pay.reject')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                key: Key('approve-${p.id}'),
                                onPressed: () => _decide(p, true),
                                child: Text(app.t('pay.approve')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Play Store builds: one button that opens Google Play's payment sheet.
/// The price comes from Google, so tax and currency are right.
class PlayPayButton extends StatefulWidget {
  const PlayPayButton({super.key});

  @override
  State<PlayPayButton> createState() => _PlayPayButtonState();
}

class _PlayPayButtonState extends State<PlayPayButton> {
  Future<PlayProduct?>? _product;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    final id = playProductId(app.profile!.role);
    _product ??= id == null
        ? Future.value(null)
        : app.play!.product(id).catchError((_) => null);
  }

  Future<void> _buy(AppState app) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await app.buyOnPlay();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('plan.playFailed'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final color = app.profile!.role.color;
    final notice = app.playNotice;
    return FutureBuilder<PlayProduct?>(
      future: _product,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final product = snap.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (product == null)
              Text(
                app.t('plan.playMissing'),
                key: const Key('play-missing'),
                style: TextStyle(color: context.ink(Color(0xFF8A5A00))),
              )
            else
              FilledButton.icon(
                key: const Key('pay-play'),
                style: FilledButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: color,
                ),
                onPressed: _busy ? null : () => _buy(app),
                icon: const Icon(Icons.shop),
                label: Text(
                  _fill(app.t('plan.payPlay'), {'price': product.price}),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              app.t('plan.playNote'),
              style: const TextStyle(fontSize: 12.5),
            ),
            if (notice != null) ...[
              const SizedBox(height: 8),
              Text(
                app.t(notice),
                key: const Key('play-notice'),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: notice == 'plan.playFailed'
                      ? context.ink(Color(0xFFB3261E))
                      : color,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
