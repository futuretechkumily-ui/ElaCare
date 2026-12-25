import '../common/voice_widgets.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../media/media.dart';
import '../media/media_widgets.dart';

import '../../advisory/crop_calendar.dart';
import '../../doctor/advisory_cases.dart';
import '../../doctor/diseases.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../common/photo_strip.dart';
import '../history/history_screens.dart';
import 'photo_check_screen.dart';
import 'ppc_widgets.dart';
import '../common/call_buttons.dart';
import '../../contact/contact.dart';
import '../guide/articles_screen.dart';
import '../guide/farm_guide_screen.dart';
import '../market/lot_widgets.dart';
import '../guide/guide_editor_screen.dart';
import '../../state/user_role.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

/// Fixes "this month" in tests.
@visibleForTesting
DateTime Function()? guideClock;
const _red = Color(0xFF9B2C2C);

String _l(Map<AppLang, String> m, AppState app) =>
    m[app.lang] ?? m[AppLang.en]!;

/// Crop doctor: symptom checker, disease guide and ask-an-advisor.
class CropDoctorScreen extends StatelessWidget {
  const CropDoctorScreen({
    super.key,
    required this.lat,
    required this.lon,
    this.defaultCrop = Crop.cardamom,
    this.initialTab = 0,
  });
  final double lat;
  final double lon;
  final Crop defaultCrop;

  /// 0 photo/symptom check, 1 guide, 2 ask an advisor.
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(app.t('doctor.title')),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(key: const Key('tab-check'), text: app.t('doctor.check')),
              Tab(key: const Key('tab-guide'), text: app.t('doctor.guide')),
              Tab(key: const Key('tab-ask'), text: app.t('doctor.ask')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _SymptomChecker(lat: lat, lon: lon, initialCrop: defaultCrop),
            _Guide(lat: lat, lon: lon),
            const _AskAdvisor(),
          ],
        ),
      ),
    );
  }
}

Widget _cropPicker(AppState app, Crop value, ValueChanged<Crop> onChanged) =>
    SegmentedButton<Crop>(
      segments: [
        for (final c in Crop.values)
          ButtonSegment(value: c, label: Text(app.t('crop.${c.name}'))),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );

class _SymptomChecker extends StatefulWidget {
  const _SymptomChecker({
    required this.lat,
    required this.lon,
    required this.initialCrop,
  });
  final double lat;
  final double lon;
  final Crop initialCrop;

  @override
  State<_SymptomChecker> createState() => _SymptomCheckerState();
}

class _SymptomCheckerState extends State<_SymptomChecker> {
  late Crop _crop = widget.initialCrop;
  PlantPart? _part;
  final Set<Symptom> _seen = {};

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final results = _seen.isEmpty
        ? <Disease>[]
        : checkSymptoms(_crop, _part, _seen);
    final title = Theme.of(context).textTheme.titleSmall;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: context.tint(Color(0xFFE8F1EA)),
          child: ListTile(
            key: const Key('ai-photo'),
            leading: Icon(
              Icons.photo_camera_outlined,
              color: context.ink(_green),
            ),
            title: Text(
              app.t('ai.title'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(app.t('ai.hint')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final tabs = DefaultTabController.of(context);
              final ask = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => PhotoCheckScreen(
                    crop: _crop,
                    lat: widget.lat,
                    lon: widget.lon,
                  ),
                ),
              );
              if (ask == true) tabs.animateTo(2);
            },
          ),
        ),
        const HistoryEntryCard(),
        const MyAdvisorCard(),
        Card(
          child: ListTile(
            key: const Key('guide-entry'),
            leading: Icon(Icons.menu_book_outlined, color: context.ink(_green)),
            title: Text(
              app.t('guide.pick'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(app.t('guide.pickHint')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    FarmGuideScreen(lat: widget.lat, lon: widget.lon),
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            key: const Key('articles-entry'),
            leading: Icon(Icons.article_outlined, color: context.ink(_green)),
            title: Text(
              app.t('articles.title'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(app.t('articles.hint')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const ArticlesScreen())),
          ),
        ),
        const SizedBox(height: 12),
        _cropPicker(app, _crop, (c) => setState(() => _crop = c)),
        const SizedBox(height: 16),
        Text(app.t('doctor.part'), style: title),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final p in PlantPart.values)
              ChoiceChip(
                key: Key('part-${p.name}'),
                label: Text(app.t('part.${p.name}')),
                selected: _part == p,
                onSelected: (on) => setState(() => _part = on ? p : null),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(app.t('doctor.symptoms'), style: title),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final s in Symptom.values)
              FilterChip(
                key: Key('symptom-${s.name}'),
                label: Text(app.t('symptom.${s.name}')),
                selected: _seen.contains(s),
                onSelected: (on) =>
                    setState(() => on ? _seen.add(s) : _seen.remove(s)),
              ),
          ],
        ),
        if (_seen.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            app.t('doctor.results'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (results.isEmpty) Text(app.t('doctor.noMatch')),
          for (final d in results.take(3))
            _DiseaseTile(disease: d, lat: widget.lat, lon: widget.lon),
        ],
      ],
    );
  }
}

class _Guide extends StatefulWidget {
  const _Guide({required this.lat, required this.lon});
  final double lat;
  final double lon;

  /// For tests.
  DateTime Function()? get clock => guideClock;

  @override
  State<_Guide> createState() => _GuideState();
}

class _GuideState extends State<_Guide> {
  Crop _crop = Crop.cardamom;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final month = (widget.clock?.call() ?? DateTime.now()).month;
    final all = diseases.where((d) => d.crop == _crop).toList();
    final seasonal = [
      for (final d in all)
        if (d.inSeason(month)) d,
    ];
    final others = [
      for (final d in all)
        if (!d.inSeason(month)) d,
    ];
    final head = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: context.tint(Color(0xFFE8F1EA)),
          child: ListTile(
            key: const Key('ppc-open'),
            leading: Icon(Icons.verified_outlined, color: context.ink(_green)),
            title: Text(
              app.t('ppc.title'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(app.t('ppc.tile')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PpcScreen(lat: widget.lat, lon: widget.lon),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _cropPicker(app, _crop, (c) => setState(() => _crop = c)),
        const SizedBox(height: 12),
        if (seasonal.isNotEmpty) ...[
          Text(app.t('ppc.thisMonth'), style: head),
          for (final d in seasonal)
            _DiseaseTile(disease: d, lat: widget.lat, lon: widget.lon),
          const SizedBox(height: 12),
          Text(app.t('ppc.allProblems'), style: head),
        ],
        for (final d in others)
          _DiseaseTile(disease: d, lat: widget.lat, lon: widget.lon),
      ],
    );
  }
}

class _DiseaseTile extends StatelessWidget {
  const _DiseaseTile({
    required this.disease,
    required this.lat,
    required this.lon,
  });
  final Disease disease;
  final double lat;
  final double lon;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Card(
      child: ListTile(
        key: Key('disease-${disease.id}'),
        leading: disease.photos > 0
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  disease.photoAssets.first,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      Icon(Icons.eco_outlined, color: context.ink(_green)),
                ),
              )
            : Icon(
                disease.urgent
                    ? Icons.warning_amber_rounded
                    : Icons.eco_outlined,
                color: context.ink(disease.urgent ? _red : _green),
              ),
        title: Text(
          _l(disease.name, app),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          _l(disease.signs, app),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DiseaseScreen(disease: disease, lat: lat, lon: lon),
          ),
        ),
      ),
    );
  }
}

/// One disease: signs, what to do, and links to medicine prices.
class DiseaseScreen extends StatelessWidget {
  const DiseaseScreen({
    super.key,
    required this.disease,
    required this.lat,
    required this.lon,
  });
  final Disease disease;
  final double lat;
  final double lon;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    // Pick up advisor corrections saved while this screen is open.
    final d = diseases.firstWhere(
      (x) => x.id == disease.id,
      orElse: () => disease,
    );
    final staff = app.profile?.role.isExpert ?? false;
    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 15, height: 1.45)),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_l(d.name, app)),
        actions: [
          SpeakButton(
            key: const Key('speak-disease'),
            text: () => [
              _l(d.name, app),
              '${app.t('doctor.signs')}: ${_l(d.signs, app)}',
              '${app.t('doctor.whatToDo')}: ${_l(d.action, app)}',
            ].join('. '),
          ),
          if (staff)
            IconButton(
              key: const Key('edit-disease'),
              tooltip: app.t('ge.edit'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DiseaseEditScreen(disease: d),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (d.photos > 0)
            DiseasePhotos(disease: d)
          else
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: context.tint(Color(0xFFDCE7DA)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                d.urgent ? Icons.warning_amber_rounded : Icons.eco_outlined,
                size: 56,
                color: context.ink(d.urgent ? _red : _green),
              ),
            ),
          MediaGallery(topic: mediaTopic(d.id), title: _l(d.name, app)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusChip(label: app.t('crop.${d.crop.name}'), color: _green),
              if (d.urgent)
                StatusChip(label: app.t('doctor.urgent'), color: _red),
              if (d.months.isNotEmpty)
                StatusChip(
                  key: const Key('disease-season'),
                  label:
                      '${app.t('ppc.season')}: ${monthsLabel(d.months, app.lang)}',
                  color: const Color(0xFF7A5B12),
                ),
            ],
          ),
          section(app.t('doctor.signs'), _l(d.signs, app)),
          section(app.t('doctor.whatToDo'), _l(d.action, app)),
          if (d.chemicals.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              app.t('doctor.medicines'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            for (final c in d.chemicals)
              PpcProductCard(name: c, lat: lat, lon: lon),
          ],
          const SizedBox(height: 12),
          Text(
            app.t('ppc.src.${d.source.name}'),
            key: const Key('disease-source'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (d.checkedAt != null)
            Text(
              app
                  .t('ppc.src.checked')
                  .replaceAll('{date}', shortDate(d.checkedAt!)),
              key: const Key('disease-checked'),
              style: TextStyle(
                color: context.ink(_green),
                fontWeight: FontWeight.w600,
              ),
            ),
          const SizedBox(height: 16),
          Text(
            app.t('doctor.draftNote'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AskAdvisor extends StatefulWidget {
  const _AskAdvisor();

  @override
  State<_AskAdvisor> createState() => _AskAdvisorState();
}

class _AskAdvisorState extends State<_AskAdvisor> {
  Crop _crop = Crop.cardamom;
  PlantPart? _part;
  List<Uint8List> _photos = [];
  final _note = TextEditingController();
  String? _error;
  bool _busy = false;
  Future<List<AdvisoryCase>>? _cases;
  Future<List<Contact>>? _advisors;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _cases ??= app.advisory.myCases(app.profile!.id);
    _advisors ??= app.contacts.advisors().catchError((_) => <Contact>[]);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send(AppState app) async {
    if (_photos.isEmpty) {
      setState(() => _error = app.t('doctor.needPhoto'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await app.advisory.submit(
        app.profile!.id,
        _crop,
        _part,
        _note.text.trim(),
        _photos,
      );
      messenger.showSnackBar(SnackBar(content: Text(app.t('doctor.sent'))));
      setState(() {
        _photos = [];
        _note.clear();
        _cases = app.advisory.myCases(app.profile!.id);
      });
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('error.generic'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// For tests: adds a photo without the camera.
  @visibleForTesting
  void addPhoto(Uint8List bytes) =>
      setState(() => _photos = [..._photos, bytes]);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FutureBuilder<List<Contact>>(
          future: _advisors,
          builder: (context, snap) {
            final list = snap.data ?? const <Contact>[];
            if (list.isEmpty) return const SizedBox.shrink();
            return Card(
              key: const Key('advisor-contacts'),
              color: context.tint(Color(0xFFE8F1EA)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.t('call.advisors'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      app.t('call.advisorsHint'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    for (final (i, c) in list.indexed) ...[
                      const SizedBox(height: 8),
                      Text(c.name),
                      CallButtons(id: 'advisor-$i', phone: c.phone),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _cropPicker(app, _crop, (c) => setState(() => _crop = c)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final p in PlantPart.values)
              ChoiceChip(
                label: Text(app.t('part.${p.name}')),
                selected: _part == p,
                onSelected: (on) => setState(() => _part = on ? p : null),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          app.t('doctor.photos'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        PhotoStrip(
          photos: _photos,
          addLabel: app.t('sell.addPhoto'),
          onChanged: (p) => setState(() => _photos = p),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('case-note'),
          controller: _note,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: app.t('doctor.note'),
            suffixIcon: MicButton(
              key: const Key('mic-case-note'),
              controller: _note,
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: TextStyle(color: context.ink(_red))),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('send-case'),
          onPressed: _busy ? null : () => _send(app),
          icon: const Icon(Icons.send_outlined),
          label: Text(app.t('doctor.send')),
        ),
        const SizedBox(height: 20),
        Text(
          app.t('doctor.myCases'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        FutureBuilder<List<AdvisoryCase>>(
          future: _cases,
          builder: (context, snap) {
            if (!snap.hasData) return const SizedBox.shrink();
            return Column(
              children: [
                for (final c in snap.data!)
                  Card(
                    child: ListTile(
                      leading: LotPhotoView(
                        photo: c.photos.isEmpty ? null : c.photos.first,
                        size: 48,
                      ),
                      title: Text(
                        [
                          app.t('crop.${c.crop.name}'),
                          if (c.part != null) app.t('part.${c.part!.name}'),
                        ].join(' · '),
                      ),
                      subtitle: Text(
                        c.reply ??
                            (c.note.isEmpty ? formatDate(c.createdAt) : c.note),
                        maxLines: 3,
                      ),
                      trailing: StatusChip(
                        label: app.t('case.status.${c.status.name}'),
                        color: c.status == CaseStatus.answered
                            ? _green
                            : const Color(0xFF24507F),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
