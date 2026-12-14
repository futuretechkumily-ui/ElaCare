import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../advisory/crop_calendar.dart';
import '../../doctor/diseases.dart';
import '../../doctor/photo_diagnosis.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../common/photo_strip.dart';
import 'crop_doctor_screen.dart';

const _green = Color(0xFF1E5B3A);

/// AI photo check. Pops `true` when the farmer wants to ask an advisor.
class PhotoCheckScreen extends StatefulWidget {
  const PhotoCheckScreen({
    super.key,
    required this.crop,
    required this.lat,
    required this.lon,
    this.initialPhotos = const [],
  });
  final Crop crop;
  final double lat;
  final double lon;
  final List<Uint8List> initialPhotos;

  @override
  State<PhotoCheckScreen> createState() => _PhotoCheckScreenState();
}

class _PhotoCheckScreenState extends State<PhotoCheckScreen> {
  late Crop _crop = widget.crop;
  PlantPart? _part;
  late List<Uint8List> _photos = List.of(widget.initialPhotos);
  bool _busy = false;
  PhotoDiagnosis? _result;
  String? _error;

  Future<void> _check(AppState app) async {
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final r = await app.diagnosis.diagnose(
        crop: _crop,
        part: _part,
        photos: _photos,
        lang: app.lang,
      );
      if (mounted) setState(() => _result = r);
    } catch (_) {
      if (mounted) setState(() => _error = app.t('ai.error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
      appBar: AppBar(title: Text(app.t('ai.title'))),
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
              backgroundColor: _green,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: _photos.isEmpty || _busy ? null : () => _check(app),
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(app.t('ai.check')),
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
              Text(
                app.t(r.matches.isEmpty ? 'ai.healthy' : 'ai.result'),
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
            OutlinedButton.icon(
              key: const Key('ai-ask'),
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.support_agent),
              label: Text(app.t('ai.askAdvisor')),
            ),
          ],
        ],
      ),
    );
  }
}
