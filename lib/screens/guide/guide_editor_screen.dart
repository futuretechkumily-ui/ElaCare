import 'package:material_ui/material_ui.dart';

import '../../doctor/diseases.dart';
import '../../doctor/guide_overrides.dart';
import '../../doctor/plant_protection_code.dart';
import '../../guide/farm_guide.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

/// Advisor / admin: list of guide entries to correct.
class GuideEditorScreen extends StatefulWidget {
  const GuideEditorScreen({super.key});

  @override
  State<GuideEditorScreen> createState() => _GuideEditorScreenState();
}

class _GuideEditorScreenState extends State<GuideEditorScreen> {
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final head = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('ge.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(app.t('ge.tile')),
          const SizedBox(height: 12),
          Text(app.t('ppc.products'), style: head),
          for (final p in ppcProducts)
            if (!p.bannedInKerala && p.kind != PpcKind.bio)
              Card(
                child: ListTile(
                  key: Key('ge-product-${p.id}'),
                  title: Text(p.name),
                  subtitle: Text(
                    [
                      if (p.dose != null) p.dose!.label,
                      if (p.waitDays != null)
                        tr(
                          'ppc.wait',
                          app.lang,
                        ).replaceAll('{n}', '${p.waitDays}'),
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () async {
                    await showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => ProductEditSheet(product: p),
                    );
                    setState(() {});
                  },
                ),
              ),
          const SizedBox(height: 12),
          Text(app.t('ge.problems'), style: head),
          for (final d in diseases)
            Card(
              child: ListTile(
                key: Key('ge-disease-${d.id}'),
                leading: Icon(
                  d.checkedAt != null
                      ? Icons.verified
                      : Icons.radio_button_unchecked,
                  color: d.checkedAt != null
                      ? context.ink(_green)
                      : Colors.grey,
                ),
                title: Text(d.name[app.lang] ?? d.name[AppLang.en]!),
                subtitle: Text(app.t('crop.${d.crop.name}')),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DiseaseEditScreen(disease: d),
                    ),
                  );
                  setState(() {});
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Correct one disease entry.
class DiseaseEditScreen extends StatefulWidget {
  const DiseaseEditScreen({super.key, required this.disease});
  final Disease disease;

  @override
  State<DiseaseEditScreen> createState() => _DiseaseEditScreenState();
}

class _DiseaseEditScreenState extends State<DiseaseEditScreen> {
  late final AppLang _lang;
  late final TextEditingController _signs;
  late final TextEditingController _action;
  final _signsEn = TextEditingController();
  final _actionEn = TextEditingController();
  late final TextEditingController _chems = TextEditingController(
    text: widget.disease.chemicals.join(', '),
  );
  late final Set<int> _months = {...widget.disease.months};
  late bool _checked = widget.disease.checkedAt != null;
  bool _busy = false;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    _lang = AppScope.of(context).lang;
    final d = widget.disease;
    _signs = TextEditingController(text: d.signs[_lang] ?? '');
    _action = TextEditingController(text: d.action[_lang] ?? '');
    final old = activeOverrides.diseases[d.id];
    if (_lang != AppLang.en) {
      _signsEn.text = old?.signs?[AppLang.en] ?? '';
      _actionEn.text = old?.action?[AppLang.en] ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_signs, _action, _signsEn, _actionEn, _chems]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<AppLang, String>? _text(
    Map<AppLang, String> current,
    TextEditingController main,
    TextEditingController en,
    Map<AppLang, String>? old,
  ) {
    final t = main.text.trim();
    final e = en.text.trim();
    final changed = t != (current[_lang] ?? '') || e.isNotEmpty;
    if (!changed) return old;
    if (t.isEmpty && e.isEmpty) return old;
    return {
      if (t.isNotEmpty) _lang: t,
      if (e.isNotEmpty && _lang != AppLang.en) AppLang.en: e,
    };
  }

  Future<void> _save(AppState app) async {
    final d = widget.disease;
    final old = activeOverrides.diseases[d.id];
    final chems = [
      for (final c in _chems.text.split(','))
        if (c.trim().isNotEmpty) c.trim(),
    ];
    final o = DiseaseOverride(
      id: d.id,
      signs: _text(d.signs, _signs, _signsEn, old?.signs),
      action: _text(d.action, _action, _actionEn, old?.action),
      chemicals: chems.join(',') == d.chemicals.join(',')
          ? old?.chemicals
          : chems,
      months: (_months.toList()..sort()).join(',') == d.months.join(',')
          ? old?.months
          : (_months.toList()..sort()),
      checked: _checked,
      by: app.profile?.name,
      at: DateTime.now(),
    );
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await app.guide.saveDisease(o);
      app.guideChanged();
      messenger.showSnackBar(SnackBar(content: Text(app.t('ge.saved'))));
      nav.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('ge.failed'))));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = widget.disease;
    final label = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700);
    return Scaffold(
      appBar: AppBar(title: Text(d.name[app.lang] ?? d.name[AppLang.en]!)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            app.t('ge.langNote'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Text(app.t('ge.signs'), style: label),
          TextField(
            key: const Key('ge-signs'),
            controller: _signs,
            minLines: 2,
            maxLines: 8,
          ),
          if (_lang != AppLang.en)
            TextField(
              key: const Key('ge-signs-en'),
              controller: _signsEn,
              minLines: 1,
              maxLines: 6,
              decoration: InputDecoration(labelText: app.t('ge.english')),
            ),
          const SizedBox(height: 16),
          Text(app.t('ge.action'), style: label),
          TextField(
            key: const Key('ge-action'),
            controller: _action,
            minLines: 3,
            maxLines: 10,
          ),
          if (_lang != AppLang.en)
            TextField(
              key: const Key('ge-action-en'),
              controller: _actionEn,
              minLines: 1,
              maxLines: 8,
              decoration: InputDecoration(labelText: app.t('ge.english')),
            ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('ge-chemicals'),
            controller: _chems,
            decoration: InputDecoration(labelText: app.t('ge.chemicals')),
          ),
          const SizedBox(height: 16),
          Text(app.t('ge.months'), style: label),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (var m = 1; m <= 12; m++)
                FilterChip(
                  key: Key('ge-month-$m'),
                  label: Text(app.t('month.$m')),
                  selected: _months.contains(m),
                  onSelected: (on) =>
                      setState(() => on ? _months.add(m) : _months.remove(m)),
                ),
            ],
          ),
          CheckboxListTile(
            key: const Key('ge-checked'),
            contentPadding: EdgeInsets.zero,
            value: _checked,
            onChanged: (v) => setState(() => _checked = v ?? false),
            title: Text(app.t('ge.checked')),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('ge-save'),
            onPressed: _busy ? null : () => _save(app),
            child: Text(app.t('ge.save')),
          ),
        ],
      ),
    );
  }
}

/// Correct one product's dose, waiting days and approval.
class ProductEditSheet extends StatefulWidget {
  const ProductEditSheet({super.key, required this.product});
  final PpcProduct product;

  @override
  State<ProductEditSheet> createState() => _ProductEditSheetState();
}

class _ProductEditSheetState extends State<ProductEditSheet> {
  late final _amount = TextEditingController(
    text: widget.product.dose == null
        ? ''
        : _n(widget.product.dose!.amount / widget.product.dose!.litres),
  );
  late String _unit = widget.product.dose?.unit ?? 'g';
  late final _wait = TextEditingController(
    text: widget.product.waitDays?.toString() ?? '',
  );
  late bool _approved = widget.product.registered;
  bool _busy = false;

  static String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  @override
  void dispose() {
    _amount.dispose();
    _wait.dispose();
    super.dispose();
  }

  Future<void> _save(AppState app) async {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    final wait = int.tryParse(_wait.text.trim());
    final o = ProductOverride(
      id: widget.product.id,
      dose: amount == null || amount <= 0 ? null : Dose.perLitre(amount, _unit),
      waitDays: wait,
      registered: _approved,
      by: app.profile?.name,
      at: DateTime.now(),
    );
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await app.guide.saveProduct(o);
      app.guideChanged();
      messenger.showSnackBar(SnackBar(content: Text(app.t('ge.saved'))));
      nav.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('ge.failed'))));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.product.name,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('ge-dose'),
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: app.t('ge.dose')),
                ),
              ),
              const SizedBox(width: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'g', label: Text('g')),
                  ButtonSegment(value: 'ml', label: Text('ml')),
                ],
                selected: {_unit},
                onSelectionChanged: (s) => setState(() => _unit = s.first),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('ge-wait'),
            controller: _wait,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: app.t('ge.wait')),
          ),
          SwitchListTile(
            key: const Key('ge-approved'),
            contentPadding: EdgeInsets.zero,
            value: _approved,
            onChanged: (v) => setState(() => _approved = v),
            title: Text(app.t('ge.approved')),
          ),
          FilledButton(
            key: const Key('ge-product-save'),
            onPressed: _busy ? null : () => _save(app),
            child: Text(app.t('ge.save')),
          ),
        ],
      ),
    );
  }
}
