import 'package:material_ui/material_ui.dart';

import '../../advisory/places.dart';
import '../../labour/labour.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/app_theme.dart';

const labourGreen = Color(0xFF1E5B3A);
const labourPurple = Color(0xFF5A2F6E);

String labourDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

String dateRange(DateTime a, DateTime b) =>
    a == b ? labourDate(a) : '${labourDate(a)} – ${labourDate(b)}';

/// "₹550 / day"
String wageText(AppState app, int wage) =>
    '${formatInr(wage)} ${app.t('lab.perDay')}';

/// Message for a rule error, with its number filled in.
String ruleMessage(AppState app, Object e) {
  if (e is LabourRuleError) {
    return app
        .t(e.key)
        .replaceAll('{n}', e.value == null ? '' : formatInr(e.value!));
  }
  return app.t('lab.err.generic');
}

void showLabourError(BuildContext context, Object e) {
  final app = AppScope.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(ruleMessage(app, e))));
}

void showLabourDone(BuildContext context, String key) {
  final app = AppScope.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(app.t(key))));
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class WageFitChip extends StatelessWidget {
  const WageFitChip(this.fit, {super.key});
  final WageFit fit;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final (key, color) = switch (fit) {
      WageFit.fits => ('lab.fit.fits', const Color(0xFF1B7F4B)),
      WageFit.close => ('lab.fit.close', const Color(0xFF9A6A00)),
      WageFit.low => ('lab.fit.low', const Color(0xFF9B2C2C)),
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color),
      label: Text(
        app.t(key),
        style: TextStyle(color: context.ink(color), fontSize: 12),
      ),
    );
  }
}

class RatingText extends StatelessWidget {
  const RatingText(this.avg, this.count, {super.key});
  final double? avg;
  final int count;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (avg == null || count == 0) {
      return Text(
        app.t('lab.noRating'),
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star, size: 16, color: Color(0xFFE0A100)),
        Text(' ${avg!.toStringAsFixed(1)} ($count)'),
      ],
    );
  }
}

class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.verified, size: 16, color: context.ink(Color(0xFF24507F))),
        const SizedBox(width: 2),
        Text(
          app.t('lab.verified'),
          style: TextStyle(color: context.ink(Color(0xFF24507F)), fontSize: 12),
        ),
      ],
    );
  }
}

/// Work type names for a list of codes.
String skillsText(AppState app, List<WorkType> types, List<String> codes) => [
  for (final c in codes)
    types
        .firstWhere(
          (t) => t.code == c,
          orElse: () => WorkType(code: c, names: const {}, minWage: 0),
        )
        .name(app.lang),
].where((s) => s.isNotEmpty).join(', ');

/// Work name shown for a job: the planter's own words for "other work".
String jobName(AppState app, List<WorkType> types, LabourJob j) {
  final c = j.customWork?.trim() ?? '';
  if (j.workType == otherWork && c.isNotEmpty) return c;
  return typeName(app, types, j.workType);
}

String typeName(AppState app, List<WorkType> types, String code) {
  for (final t in types) {
    if (t.code == code) return t.name(app.lang);
  }
  return workTypeName(code, app.lang);
}

/// Card for a worker group (seen by a planter).
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.group,
    required this.types,
    this.fit,
    this.km,
    this.trailing,
  });
  final LabourGroup group;
  final List<WorkType> types;
  final WageFit? fit;
  final double? km;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final g = group;
    return Card(
      key: Key('group-${g.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    g.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (g.verified) const VerifiedBadge(),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${app.t('lab.state.${g.homeState}')} · ${g.size} ${app.t('lab.people')} · ${g.basePlace}${km == null ? '' : ' (${km!.round()} km)'}',
            ),
            Text(skillsText(app, types, g.skills)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${app.t('lab.asks')} ${wageText(app, g.expectedWage)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (fit != null) WageFitChip(fit!),
                RatingText(g.ratingAvg, g.ratingCount),
                if (g.needsStay) Text('· ${app.t('lab.needsStay')}'),
                if (g.needsFood) Text('· ${app.t('lab.needsFood')}'),
              ],
            ),
            if (g.availableFrom != null || g.availableTo != null)
              Text(
                '${app.t('lab.free')}: ${g.availableFrom == null ? '…' : labourDate(g.availableFrom!)} – ${g.availableTo == null ? '…' : labourDate(g.availableTo!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (trailing != null) ...[const SizedBox(height: 8), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Card for a job (seen by a leader, or by the planter in their list).
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.types,
    this.fit,
    this.km,
    this.trailing,
    this.onTap,
    this.showPlanter = true,
  });
  final LabourJob job;
  final List<WorkType> types;
  final WageFit? fit;
  final double? km;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showPlanter;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final j = job;
    final extras = [
      if (j.food) app.t('lab.food'),
      if (j.stay) app.t('lab.stay'),
      if (j.transport) app.t('lab.transport'),
    ];
    return Card(
      key: Key('job-${j.id}'),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      jobName(app, types, j),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (j.status != JobStatus.open)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(app.t('lab.job.${j.status.name}')),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${j.workersNeeded} ${app.t('lab.people')} · ${dateRange(j.startDate, j.endDate)} (${j.days} ${app.t('lab.days')})',
              ),
              Text(
                '${j.place}${km == null ? '' : ' (${km!.round()} km)'}${showPlanter ? ' · ${j.planterName}' : ''}',
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    wageText(app, j.wage),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (fit != null) WageFitChip(fit!),
                  if (showPlanter && j.planterRating != null)
                    RatingText(j.planterRating, 1),
                ],
              ),
              if (extras.isNotEmpty) Text(extras.join(' · ')),
              if (j.note != null && j.note!.isNotEmpty)
                Text(j.note!, style: Theme.of(context).textTheme.bodySmall),
              if (trailing != null) ...[const SizedBox(height: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks for a wage (and the number of workers); returns null on cancel.
Future<(int, int)?> askOffer(
  BuildContext context, {
  required String title,
  required int wage,
  required int workers,
  bool askWorkers = true,
}) {
  final app = AppScope.of(context);
  final w = TextEditingController(text: '$wage');
  final n = TextEditingController(text: '$workers');
  return showDialog<(int, int)>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('offer-wage'),
            controller: w,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: app.t('lab.wagePerDay'),
              prefixText: '₹ ',
            ),
          ),
          if (askWorkers)
            TextField(
              key: const Key('offer-workers'),
              controller: n,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: app.t('lab.workers')),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(app.t('lab.cancel')),
        ),
        FilledButton(
          key: const Key('offer-send'),
          onPressed: () {
            final ww = int.tryParse(w.text.trim());
            final nn = int.tryParse(n.text.trim());
            if (ww == null || nn == null || nn < 1) return;
            Navigator.pop(ctx, (ww, nn));
          },
          child: Text(app.t('lab.send')),
        ),
      ],
    ),
  );
}

/// One offer with its status and, when it is [planterSide]'s move, the
/// buttons to accept, decline or counter.
class OfferTile extends StatelessWidget {
  const OfferTile({
    super.key,
    required this.offer,
    required this.title,
    required this.planterSide,
    required this.onAction,
  });
  final LabourOffer offer;
  final String title;
  final bool planterSide;
  final void Function(String action) onAction;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final o = offer;
    final myMove = o.planterToAct == planterSide;
    final fromMe = o.fromPlanter == planterSide;
    final lines = [
      '${o.workers} ${app.t('lab.people')} · ${wageText(app, o.wage)}',
      if (o.counterWage != null)
        '${app.t('lab.counterWas')}: ${wageText(app, o.counterWage!)}',
      app.t(
        'lab.offer.${o.status.name}${o.status == OfferStatus.sent ? (fromMe ? '.mine' : '.theirs') : ''}',
      ),
    ];
    return Card(
      key: Key('offer-${o.id}'),
      color: myMove ? context.tint(Color(0xFFFFF6E0)) : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            for (final l in lines) Text(l),
            if (myMove)
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    key: Key('accept-${o.id}'),
                    onPressed: () => onAction('accept'),
                    child: Text(app.t('lab.accept')),
                  ),
                  OutlinedButton(
                    key: Key('decline-${o.id}'),
                    onPressed: () => onAction('decline'),
                    child: Text(app.t('lab.decline')),
                  ),
                  if (o.status == OfferStatus.sent)
                    OutlinedButton(
                      key: Key('counter-${o.id}'),
                      onPressed: () => onAction('counter'),
                      child: Text(app.t('lab.counter')),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// A place from the Idukki list, as a dropdown.
class PlacePicker extends StatelessWidget {
  const PlacePicker({
    super.key,
    required this.value,
    required this.places,
    required this.onChanged,
    required this.label,
  });
  final String value;
  final List<String> places;
  final ValueChanged<String> onChanged;
  final String label;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    isExpanded: true,
    key: const Key('place'),
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final p in places)
        DropdownMenuItem(
          value: p,
          child: Text(placeLabel(p, AppScope.of(context).lang.name)),
        ),
    ],
    onChanged: (v) => v == null ? null : onChanged(v),
  );
}
