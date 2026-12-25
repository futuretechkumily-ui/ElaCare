import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../common/voice_widgets.dart';

import '../../advisory/crop_calendar.dart';
import '../../doctor/diseases.dart';
import '../../doctor/photo_diagnosis.dart';
import '../../history/crop_history.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../trust/trust.dart';
import '../common/photo_strip.dart';
import '../history/history_screens.dart';
import '../trust/trust_widgets.dart';
import 'crop_doctor_screen.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

/// AI photo check. Pops `true` when the farmer wants to ask an advisor.
class PhotoCheckScreen extends StatefulWidget {
  const PhotoCheckScreen({
    super.key,
    required this.crop,
    required this.lat,
    required this.lon,
    this.initialPhotos = const [],
    this.pickPhoto,
  });
  final Crop crop;
  final double lat;
  final double lon;
  final List<Uint8List> initialPhotos;

  /// Picks one photo for a requested view. Defaults to the phone camera or
  /// gallery; tests pass a fake.
  final Future<Uint8List?> Function(ImageSource source)? pickPhoto;

  @override
  State<PhotoCheckScreen> createState() => _PhotoCheckScreenState();
}

/// Short reference for a flagged AI answer: "ai:" and the problems it named.
String _aiRef(PhotoDiagnosis r) {
  final ids = [for (final m in r.matches) m.disease.id].join(',');
  final ref = 'ai:${ids.isEmpty ? (r.isPlant ? 'healthy' : 'not-plant') : ids}';
  return ref.length > 60 ? ref.substring(0, 60) : ref;
}

class _PhotoCheckScreenState extends State<PhotoCheckScreen> {
  late Crop _crop = widget.crop;
  PlantPart? _part;
  late List<Uint8List> _photos = List.of(widget.initialPhotos);
  bool _busy = false;
  PhotoDiagnosis? _result;

  /// Crop and photos of [_result], and whether it is in a history already.
  Crop? _resultCrop;
  List<Uint8List> _resultPhotos = const [];
  bool _inHistory = false;
  String? _error;

  /// Extra photos the AI asked for, by view.
  Map<PhotoView, Uint8List> _extra = {};

  ScanQuota? _quota;
  bool _quotaAsked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_quotaAsked) return;
    _quotaAsked = true;
    _loadQuota(AppScope.of(context));
  }

  Future<void> _loadQuota(AppState app) async {
    final q = await app.diagnosis.quota();
    if (mounted) setState(() => _quota = q);
  }

  bool get _noneLeft => _quota != null && _quota!.left <= 0;

  Future<Uint8List?> _defaultPick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    return file?.readAsBytes();
  }

  Future<void> _addExtra(PhotoView view, ImageSource source) async {
    final bytes = await (widget.pickPhoto ?? _defaultPick)(source);
    if (bytes == null || !mounted) return;
    setState(() => _extra = {..._extra, view: bytes});
  }

  /// First check with the farmer's photos, or a follow-up that adds the
  /// extra views the AI asked for.
  Future<void> _check(AppState app, {bool followUp = false}) async {
    final previous = _result;
    setState(() {
      _busy = true;
      _error = null;
      if (!followUp) {
        _result = null;
        _extra = {};
      }
    });
    try {
      final crop = _crop;
      final photos = _photos;
      final r = await app.diagnosis.diagnose(
        crop: crop,
        part: _part,
        photos: DiagnosisPhotos(photos, followUp ? _extra : const {}),
        lang: app.lang,
      );
      if (mounted) {
        setState(() {
          _result = r;
          _resultCrop = crop;
          _resultPhotos = photos;
          _inHistory = false;
        });
      }
      unawaited(_loadQuota(app));
    } on ScanLimitException {
      if (mounted) {
        setState(() {
          _quota = ScanQuota(limit: _quota?.limit ?? 1, left: 0);
          if (followUp) _result = previous;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = app.t('ai.error');
          if (followUp) _result = previous;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addToHistory(PhotoDiagnosis r) async {
    final app = AppScope.of(context);
    final top = r.matches.firstOrNull;
    final ok = await addToHistory(context, (owner, historyId) {
      final id = newUuid();
      return HistoryEntry(
        id: id,
        historyId: historyId,
        day: DateUtils.dateOnly(DateTime.now()),
        kind: top == null ? HistoryEntryKind.note : HistoryEntryKind.disease,
        title: top == null
            ? app.t('ai.healthy')
            : pickLang(top.disease.name, app.lang),
        code: top?.disease.id,
        note: [
          app.t('hist.aiNote'),
          if (top != null) app.t('conf.${top.confidence.name}'),
          if (top != null && top.reason.isNotEmpty) top.reason,
        ].join('. '),
        photos: [
          for (final (i, s) in freeSlots.indexed)
            if (i < _resultPhotos.length)
              HistoryPhoto(
                s,
                HistoryPhoto.pathFor(owner, id, s),
                bytes: _resultPhotos[i],
              ),
        ],
      );
    });
    if (ok && mounted) setState(() => _inHistory = true);
  }

  Widget _morePhotos(AppState app, PhotoDiagnosis r) {
    Widget pickButton(PhotoView v, IconData icon, ImageSource src) =>
        IconButton.filledTonal(
          key: Key('ai-view-${v.name}-${src.name}'),
          onPressed: _busy ? null : () => _addExtra(v, src),
          icon: Icon(icon),
          tooltip: app.t('ai.takePhoto'),
        );
    return Card(
      key: const Key('ai-more-photos'),
      color: context.tint(Color(0xFFFFF4E0)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.add_a_photo_outlined,
                  color: context.ink(Color(0xFFB26A00)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    app.t('ai.needMore'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(app.t('ai.needMoreHint')),
            for (final (i, req) in r.photoRequests.indexed) ...[
              const Divider(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${app.t('view.${req.view.name}')}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          app.t('view.${req.view.name}.how'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (req.why.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              req.why,
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_extra[req.view] case final bytes?)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            bytes,
                            key: Key('ai-view-${req.view.name}-photo'),
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 72,
                              height: 72,
                              color: Colors.black12,
                              child: const Icon(Icons.image),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: IconButton.filledTonal(
                            iconSize: 14,
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(
                              () => _extra = {..._extra}..remove(req.view),
                            ),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        pickButton(
                          req.view,
                          Icons.photo_camera_outlined,
                          ImageSource.camera,
                        ),
                        pickButton(
                          req.view,
                          Icons.photo_library_outlined,
                          ImageSource.gallery,
                        ),
                      ],
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('ai-recheck'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: _green,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _extra.isEmpty || _busy
                  ? null
                  : () => _check(app, followUp: true),
              icon: const Icon(Icons.auto_awesome),
              label: Text(app.t('ai.recheck')),
            ),
            if (_extra.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  app.t('ai.recheckHint'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _confColor(Confidence c) => switch (c) {
    Confidence.high => const Color(0xFFB3261E),
    Confidence.medium => const Color(0xFFE08A00),
    Confidence.low => Colors.grey,
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final r = _result;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t('ai.title')),
        actions: [
          if (r != null && r.isPlant)
            SpeakButton(
              key: const Key('speak-ai'),
              text: () => [
                app.t(r.matches.isEmpty ? 'ai.healthy' : 'ai.result'),
                for (final m in r.matches)
                  '${m.disease.name[app.lang] ?? m.disease.name[AppLang.en]!}, '
                      '${app.t('conf.${m.confidence.name}')}. ${m.reason}',
                if (r.advice.isNotEmpty) r.advice,
              ].join('.\n'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<Crop>(
            segments: [
              for (final c in Crop.values)
                ButtonSegment(value: c, label: Text(app.t('crop.${c.name}'))),
            ],
            selected: {_crop},
            onSelectionChanged: (s) => setState(() => _crop = s.first),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final p in PlantPart.values)
                ChoiceChip(
                  key: Key('ai-part-${p.name}'),
                  label: Text(app.t('part.${p.name}')),
                  selected: _part == p,
                  onSelected: (on) => setState(() => _part = on ? p : null),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(app.t('ai.hint')),
          const SizedBox(height: 8),
          PhotoStrip(
            photos: _photos,
            max: 3,
            addLabel: app.t('sell.addPhoto'),
            onChanged: (p) => setState(() => _photos = p),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('ai-check'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _green,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: _photos.isEmpty || _busy || _noneLeft
                ? null
                : () => _check(app),
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(app.t('ai.check')),
          ),
          if (_quota != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _noneLeft
                    ? app.t('ai.limit')
                    : app
                          .t('ai.left')
                          .replaceAll('{left}', '${_quota!.left}')
                          .replaceAll('{limit}', '${_quota!.limit}'),
                key: const Key('ai-quota'),
                style: TextStyle(
                  color: _noneLeft
                      ? context.ink(Colors.red.shade700)
                      : context.ink(Colors.black54),
                  fontSize: 13,
                ),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (r != null) ...[
            const SizedBox(height: 16),
            if (r.sample)
              Text(
                app.t('ai.sample'),
                key: const Key('ai-sample'),
                style: TextStyle(color: Colors.orange.shade800),
              ),
            if (!r.isPlant)
              Text(app.t('ai.notPlant'))
            else ...[
              if (r.needsMorePhotos) ...[
                _morePhotos(app, r),
                const SizedBox(height: 16),
              ],
              Text(
                app.t(
                  r.matches.isEmpty
                      ? 'ai.healthy'
                      : r.needsMorePhotos
                      ? 'ai.firstGuess'
                      : 'ai.result',
                ),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final m in r.matches)
                Card(
                  child: ListTile(
                    key: Key('ai-match-${m.disease.id}'),
                    title: Text(
                      m.disease.name[app.lang] ?? m.disease.name[AppLang.en]!,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.t('conf.${m.confidence.name}'),
                          style: TextStyle(
                            color: _confColor(m.confidence),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          m.reason,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DiseaseScreen(
                          disease: m.disease,
                          lat: widget.lat,
                          lon: widget.lon,
                        ),
                      ),
                    ),
                  ),
                ),
              if (r.advice.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(r.advice),
              ],
            ],
            const SizedBox(height: 12),
            Text(
              app.t('ai.disclaimer'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (r.isPlant && _resultCrop == Crop.cardamom) ...[
              OutlinedButton.icon(
                key: const Key('ai-history'),
                onPressed: _inHistory ? null : () => _addToHistory(r),
                icon: Icon(_inHistory ? Icons.check : Icons.timeline),
                label: Text(app.t(_inHistory ? 'hist.saved' : 'hist.addTo')),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              key: const Key('ai-ask'),
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.support_agent),
              label: Text(app.t('ai.askAdvisor')),
            ),
            // Google Play: apps with AI answers must let users flag them
            // without leaving the app. Goes to the admin's complaints list.
            if (!r.sample)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('ai-report'),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: Text(app.t('report.aiButton')),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => ReportSheet(
                      context_: TrustContext.other,
                      ref: _aiRef(r),
                      reasons: const ['quality', 'abuse', 'other'],
                      labelPrefix: 'report.ai.',
                      titleKey: 'report.aiTitle',
                      helpKey: 'report.aiHelp',
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
