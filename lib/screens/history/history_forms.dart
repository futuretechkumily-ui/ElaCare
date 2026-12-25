part of 'history_screens.dart';

/// Date row that opens a date picker.
class _DateTile extends StatelessWidget {
  const _DateTile({
    super.key,
    required this.label,
    required this.day,
    required this.today,
    required this.onChanged,
    this.hint,
    this.onClear,
  });
  final String label;
  final DateTime? day;
  final DateTime today;
  final String? hint;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.event),
      title: Text(day == null ? label : '$label: ${historyDate(app, day!)}'),
      subtitle: hint == null ? null : Text(hint!),
      trailing: day != null && onClear != null
          ? IconButton(onPressed: onClear, icon: const Icon(Icons.close))
          : null,
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: day ?? today,
          firstDate: DateTime(today.year - 30),
          lastDate: today,
        );
        if (d != null) onChanged(dayOnly(d));
      },
    );
  }
}

/// New history, or a new name and planting day for [initial]. Saves, then
/// pops the history.
class HistoryFormScreen extends StatefulWidget {
  const HistoryFormScreen({super.key, this.initial, this.today});
  final CropHistory? initial;
  final DateTime? today;

  @override
  State<HistoryFormScreen> createState() => _HistoryFormScreenState();
}

class _HistoryFormScreenState extends State<HistoryFormScreen> {
  late final DateTime _today = dayOnly(widget.today ?? DateTime.now());
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late HistoryKind _kind = widget.initial?.kind ?? HistoryKind.existing;
  late DateTime? _planted = widget.initial?.plantedOn;
  bool _busy = false;
  String? _error;

  /// The planter's farms; the picker shows only when there are any.
  List<FarmProfile> _farms = const [];
  late String? _farmId = widget.initial?.farmId;
  bool _farmsAsked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_farmsAsked) return;
    _farmsAsked = true;
    _loadFarms();
  }

  Future<void> _loadFarms() async {
    final app = AppScope.of(context);
    try {
      final farms = await app.farms.list(app.profile!.id);
      if (!mounted) return;
      setState(() {
        _farms = farms;
        // With several farms the planter must say which one.
        if (widget.initial == null && farms.length == 1) {
          _farmId = farms.single.id;
        }
      });
    } catch (_) {
      // Without signal the farm can be added later.
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final me = app.profile!.id;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final old = widget.initial;
      if (old != null) {
        final h = old.copyWith(
          name: _name.text.trim(),
          plantedOn: _planted,
          farmId: _farmId,
        );
        await app.history.update(me, h);
        if (mounted) nav.pop(h);
        return;
      }
      var h = CropHistory(
        id: newUuid(),
        name: _name.text.trim(),
        kind: _kind,
        startedOn: _today,
        plantedOn: _planted,
        farmId: _farmId,
      );
      h = h.copyWith(nextPhotoOn: nextPhotoDay(h, const []));
      await app.history.add(me, h);
      if (mounted) nav.pop(h);
      return;
    } on HistoryLimitException {
      var n = 1;
      try {
        n = await app.history.limit(me);
      } catch (_) {}
      error = [
        app.t('hist.limit').replaceAll('{n}', '$n'),
        if (n < 5) app.t('hist.limitFree'),
      ].join(' ');
    } catch (e) {
      error = app.t(_failKey(e));
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final isNew = widget.initial == null;
    return Scaffold(
      appBar: AppBar(title: Text(app.t(isNew ? 'hist.new' : 'hist.edit'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isNew)
            for (final k in HistoryKind.values)
              Card(
                color: _kind == k ? context.tint(Color(0xFFE8F1EA)) : null,
                child: ListTile(
                  key: Key('hist-kind-${k.name}'),
                  selected: _kind == k,
                  leading: Icon(
                    _kind == k
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: context.ink(_green),
                  ),
                  title: Text(
                    app.t('hist.kind.${k.name}'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(app.t('hist.kind.${k.name}.how')),
                  onTap: () => setState(() => _kind = k),
                ),
              ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('hist-name'),
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(labelText: app.t('hist.name')),
            onChanged: (_) => setState(() {}),
          ),
          if (_farms.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              key: const Key('hist-farm'),
              isExpanded: true,
              initialValue: _farms.any((f) => f.id == _farmId) ? _farmId : null,
              hint: Text(app.t('hist.farmNone')),
              decoration: InputDecoration(labelText: app.t('hist.farm')),
              items: [
                for (final f in _farms)
                  DropdownMenuItem(
                    value: f.id,
                    child: Text(f.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _farmId = v),
            ),
            const SizedBox(height: 8),
          ],
          _DateTile(
            key: const Key('hist-planted'),
            label: app.t('hist.plantedOn'),
            day: _planted,
            today: _today,
            hint: app.t(
              _kind == HistoryKind.planting
                  ? 'hist.plantedYet'
                  : 'hist.plantedUnknown',
            ),
            onChanged: (d) => setState(() => _planted = d),
            onClear: isNew ? () => setState(() => _planted = null) : null,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                _error!,
                key: const Key('hist-form-error'),
                style: const TextStyle(color: Colors.red),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('hist-save'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _green,
            ),
            onPressed: _busy || _name.text.trim().isEmpty ? null : _save,
            child: Text(app.t(isNew ? 'hist.start' : 'hist.save')),
          ),
        ],
      ),
    );
  }
}

/// Camera and gallery buttons, or the picked photo.
class _PhotoSlotPicker extends StatelessWidget {
  const _PhotoSlotPicker({
    required this.slot,
    required this.bytes,
    required this.onChanged,
    this.sideBySide = false,
  });

  /// Buttons beside each other instead of one above the other.
  final bool sideBySide;
  final PhotoSlot slot;
  final Uint8List? bytes;
  final ValueChanged<Uint8List?> onChanged;

  Future<void> _pick(ImageSource s) async {
    final b = await pickHistoryPhoto(s);
    if (b != null) onChanged(b);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (bytes != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          _Photo(photo: HistoryPhoto(slot, '', bytes: bytes)),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton.filledTonal(
              key: Key('hist-remove-${slot.name}'),
              visualDensity: VisualDensity.compact,
              onPressed: () => onChanged(null),
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      );
    }
    Widget button(ImageSource s, IconData icon, String label) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: OutlinedButton(
          key: Key('hist-${s.name}-${slot.name}'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.all(4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () => _pick(s),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(icon), Text(app.t(label))],
            ),
          ),
        ),
      ),
    );
    return Flex(
      direction: sideBySide ? Axis.horizontal : Axis.vertical,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        button(ImageSource.camera, Icons.photo_camera, 'hist.camera'),
        button(
          ImageSource.gallery,
          Icons.photo_library_outlined,
          'hist.gallery',
        ),
      ],
    );
  }
}

/// One photo set. Pops the entry to save.
class AddPhotosScreen extends StatefulWidget {
  const AddPhotosScreen({
    super.key,
    required this.history,
    required this.entries,
    required this.today,
    this.stage,
  });
  final CropHistory history;
  final List<HistoryEntry> entries;
  final DateTime today;

  /// First step still open before planting; null once planted.
  final SetupStage? stage;

  @override
  State<AddPhotosScreen> createState() => _AddPhotosScreenState();
}

class _AddPhotosScreenState extends State<AddPhotosScreen> {
  late SetupStage? _stage = widget.stage;
  late DateTime _day = widget.today;
  final Map<PhotoSlot, Uint8List> _photos = {};
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final id = newUuid();
    final owner = AppScope.of(context).profile!.id;
    Navigator.of(context).pop(
      HistoryEntry(
        id: id,
        historyId: widget.history.id,
        day: _day,
        kind: HistoryEntryKind.photo,
        stage: _stage,
        note: _note.text.trim(),
        photos: [
          for (final s in PhotoSlot.values)
            if (_photos[s] != null)
              HistoryPhoto(
                s,
                HistoryPhoto.pathFor(owner, id, s),
                bytes: _photos[s],
              ),
        ],
      ),
    );
  }

  /// The newest earlier photo of the same place in the set. Land photos are
  /// compared with land photos, growth with growth.
  HistoryPhoto? _last(PhotoSlot s) {
    for (final e in photoSets(widget.entries).reversed) {
      if ((e.stage == null) != (_stage == null)) continue;
      final p = e.photo(s);
      if (p != null) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final slots = _stage == null ? growthSlots : freeSlots;
    // Pits and suckers are not taken from one fixed spot.
    final showLast = _stage == null || _stage == SetupStage.afterPrep;
    final any = showLast && slots.any((s) => _last(s) != null);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('hist.addPhotos'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.stage != null) ...[
            Text(
              app.t('hist.stageQ'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in SetupStage.values.skip(widget.stage!.index))
                  ChoiceChip(
                    key: Key('hist-stage-${s.name}'),
                    label: Text(app.t('hist.stage.${s.name}')),
                    selected: _stage == s,
                    onSelected: (_) => setState(() => _stage = s),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(app.t('hist.tip.${_stage!.name}')),
          ],
          _DateTile(
            key: const Key('hist-photo-day'),
            label: app.t('hist.day'),
            day: _day,
            today: widget.today,
            onChanged: (d) => setState(() => _day = d),
          ),
          if (any)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(app.t('hist.sameSpot')),
            ),
          for (final (i, s) in slots.indexed)
            _slot(app, s, i, showLast ? _last(s) : null),
          const SizedBox(height: 12),
          _noteField(app, _note),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('hist-photos-save'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _green,
            ),
            onPressed: _photos.isEmpty ? null : _save,
            child: Text(app.t('hist.save')),
          ),
          if (_photos.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                app.t('hist.needPhoto'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget _slot(AppState app, PhotoSlot s, int i, HistoryPhoto? last) {
    final guided = growthSlots.contains(s);
    final small = Theme.of(context).textTheme.bodySmall;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              guided
                  ? app.t('view.${s.name}')
                  : app.t('hist.photoN').replaceAll('{n}', '${i + 1}'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (guided) Text(app.t('view.${s.name}.how'), style: small),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (last != null) ...[
                  Expanded(
                    child: Column(
                      children: [
                        AspectRatio(aspectRatio: 1, child: _Photo(photo: last)),
                        Text(app.t('hist.last'), style: small),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: AspectRatio(
                    aspectRatio: last != null
                        ? 1
                        : _photos[s] != null
                        ? 1.5
                        : 4,
                    child: _PhotoSlotPicker(
                      slot: s,
                      sideBySide: last == null,
                      bytes: _photos[s],
                      onChanged: (b) => setState(
                        () => b == null ? _photos.remove(s) : _photos[s] = b,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _noteField(AppState app, TextEditingController c) => TextField(
  key: const Key('hist-note'),
  controller: c,
  minLines: 1,
  maxLines: 4,
  maxLength: 1000,
  decoration: InputDecoration(
    labelText: app.t('hist.note'),
    counterText: '',
    suffixIcon: MicButton(key: const Key('mic-hist-note'), controller: c),
  ),
);

/// A spray, fertiliser, irrigation, disease or note. Pops the entry to save.
class AddRecordScreen extends StatefulWidget {
  const AddRecordScreen({
    super.key,
    required this.history,
    required this.today,
    this.initial,
  });
  final CropHistory history;
  final DateTime today;

  /// Filled in already, from an advisor's suggestion; its id is kept.
  final HistoryEntry? initial;

  @override
  State<AddRecordScreen> createState() => _AddRecordScreenState();
}

class _AddRecordScreenState extends State<AddRecordScreen> {
  static const _kinds = [
    HistoryEntryKind.spray,
    HistoryEntryKind.fertilizer,
    HistoryEntryKind.water,
    HistoryEntryKind.disease,
    HistoryEntryKind.note,
  ];
  late HistoryEntryKind _kind = widget.initial?.kind ?? HistoryEntryKind.spray;
  late DateTime _day = widget.initial?.day ?? widget.today;
  late final _title = TextEditingController(text: widget.initial?.title ?? '');
  late final _note = TextEditingController(text: widget.initial?.note ?? '');
  late final _input = TreatmentInput(
    quantity: widget.initial?.quantity ?? '',
    waterL: widget.initial?.waterL,
    plants: widget.initial?.plants,
    hours: widget.initial?.hours,
    method: widget.initial?.method,
    names: treatedNames(widget.initial?.title ?? ''),
  );
  Uint8List? _photo;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _input.dispose();
    super.dispose();
  }

  bool get _isWater => _kind == HistoryEntryKind.water;
  bool get _isTreatment =>
      _isWater ||
      _kind == HistoryEntryKind.spray ||
      _kind == HistoryEntryKind.fertilizer;

  /// Irrigation needs an amount; everything else a name.
  bool get _ready => _isWater
      ? _input.waterL != null || _input.hoursValue != null
      : _title.text.trim().isNotEmpty;

  void _save() {
    final id = widget.initial?.id ?? newUuid();
    final owner = AppScope.of(context).profile!.id;
    Navigator.of(context).pop(
      HistoryEntry(
        id: id,
        historyId: widget.history.id,
        day: _day,
        kind: _kind,
        title: _title.text.trim(),
        quantity: _isTreatment && !_isWater
            ? _input.quantity(treatedNames(_title.text))
            : '',
        waterL: _isTreatment ? _input.waterL : null,
        plants: _isTreatment ? _input.plantCount : null,
        hours: _isWater ? _input.hoursValue : null,
        method: _kind == HistoryEntryKind.fertilizer
            ? _input.method ?? GiveMethod.soil
            : null,
        note: _note.text.trim(),
        photos: [
          if (_photo != null)
            HistoryPhoto(
              PhotoSlot.p1,
              HistoryPhoto.pathFor(owner, id, PhotoSlot.p1),
              bytes: _photo,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('hist.addRecord'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.initial == null)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final k in _kinds)
                  ChoiceChip(
                    key: Key('hist-record-${k.name}'),
                    avatar: Icon(_entryIcon(k), size: 18),
                    label: Text(app.t('hist.entry.${k.name}')),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            )
          else
            Text(
              '${widget.history.name} · ${app.t('hist.entry.${_kind.name}')}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          _DateTile(
            key: const Key('hist-record-day'),
            label: app.t('hist.day'),
            day: _day,
            today: widget.today,
            onChanged: (d) => setState(() => _day = d),
          ),
          if (!_isWater) ...[
            TextField(
              key: const Key('hist-record-title'),
              controller: _title,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: app.t('hist.title.${_kind.name}'),
                helperText: _isTreatment ? app.t('hist.namesHint') : null,
                helperMaxLines: 2,
                counterText: '',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
          ],
          if (_isTreatment) ...[
            TreatmentFields(
              input: _input,
              kind: _kind,
              names: treatedNames(_title.text),
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 12),
          ],
          _noteField(app, _note),
          const SizedBox(height: 12),
          SizedBox(
            height: _photo == null ? 80 : 200,
            child: _PhotoSlotPicker(
              slot: PhotoSlot.p1,
              sideBySide: true,
              bytes: _photo,
              onChanged: (b) => setState(() => _photo = b),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('hist-record-save'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _green,
            ),
            onPressed: _ready ? _save : null,
            child: Text(app.t('hist.save')),
          ),
        ],
      ),
    );
  }
}

/// Asks which history to add to; a new one can be started here.
Future<CropHistory?> pickHistory(BuildContext context) async {
  final app = AppScope.of(context);
  final List<CropHistory> all;
  try {
    all = await app.history.list(app.profile!.id);
  } catch (e) {
    if (context.mounted) _tell(context, _failKey(e));
    return null;
  }
  if (!context.mounted) return null;
  if (all.isEmpty) return startHistory(context);
  final picked = await showModalBottomSheet<Object>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              app.t('hist.pick'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final h in all)
              ListTile(
                key: Key('hist-pick-${h.name}'),
                leading: Icon(Icons.spa_outlined, color: context.ink(_green)),
                title: Text(h.name),
                onTap: () => Navigator.of(c).pop(h),
              ),
            ListTile(
              key: const Key('hist-pick-new'),
              leading: const Icon(Icons.add),
              title: Text(app.t('hist.new')),
              onTap: () => Navigator.of(c).pop('new'),
            ),
          ],
        ),
      ),
    ),
  );
  if (picked is CropHistory) return picked;
  return picked == 'new' && context.mounted ? startHistory(context) : null;
}

/// Adds [build]'s entry to a history the user picks; tells how it went.
/// True when saved.
Future<bool> addToHistory(
  BuildContext context,
  HistoryEntry Function(String ownerId, String historyId) build,
) async {
  final app = AppScope.of(context);
  final h = await pickHistory(context);
  if (h == null) return false;
  final me = app.profile!.id;
  try {
    await app.history.saveEntry(me, build(me, h.id));
    if (context.mounted) _tell(context, 'hist.saved');
    return true;
  } catch (e) {
    if (context.mounted) _tell(context, _failKey(e));
    return false;
  }
}
