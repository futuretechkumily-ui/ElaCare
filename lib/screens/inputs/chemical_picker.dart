import '../common/voice_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../../inputs/models.dart';
import '../../state/app_state.dart';
import '../common/app_theme.dart';

/// Order of categories in the picker.
const chemicalCategories = [
  'fungicide',
  'insecticide',
  'acaricide',
  'nematicide',
  'bio',
  'fertilizer',
  'nutrient',
  'biofertilizer',
  'organic',
  'lime',
  'herbicide',
  'adjuvant',
];

String categoryLabel(AppState app, String c) {
  final key = 'chemcat.$c';
  final t = app.t(key);
  return t == key ? c : t;
}

/// Opens the full product list (grouped by kind, with a search box) and
/// returns the chosen chemical, or null.
Future<Chemical?> pickChemical(BuildContext context, List<Chemical> chemicals) {
  final app = AppScope.of(context);
  return showModalBottomSheet<Chemical>(
    context: context,
    isScrollControlled: true,
    builder: (_) => AppScope(
      state: app,
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: _PickerSheet(chemicals: chemicals),
      ),
    ),
  );
}

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({required this.chemicals});
  final List<Chemical> chemicals;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  final _q = TextEditingController();
  String? _cat;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cats = [
      for (final c in chemicalCategories)
        if (widget.chemicals.any((x) => x.category == c)) c,
      for (final c in {for (final x in widget.chemicals) x.category})
        if (!chemicalCategories.contains(c)) c,
    ];
    final shown = widget.chemicals
        .where(
          (c) => (_cat == null || c.category == _cat) && c.matches(_q.text),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              key: const Key('chem-search'),
              controller: _q,
              decoration: InputDecoration(
                labelText: app.t('inputs.search'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: MicButton(
                  key: const Key('mic-chem-search'),
                  controller: _q,
                  onDone: () => setState(() {}),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 44,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: const Key('cat-all'),
                      label: Text(app.t('inputs.all')),
                      selected: _cat == null,
                      onSelected: (_) => setState(() => _cat = null),
                    ),
                  ),
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        key: Key('cat-$c'),
                        label: Text(categoryLabel(app, c)),
                        selected: _cat == c,
                        onSelected: (_) => setState(() => _cat = c),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                // A name not in the list can still be searched as typed.
                if (_q.text.trim().isNotEmpty)
                  ListTile(
                    key: const Key('chem-typed'),
                    leading: const Icon(Icons.search),
                    title: Text('"${_q.text.trim()}"'),
                    onTap: () =>
                        Navigator.of(context)
                            .pop(Chemical('', _q.text.trim(), '')),
                  ),
                for (final c in cats)
                  if (shown.any((x) => x.category == c)) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        categoryLabel(app, c),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.ink(Color(0xFF1B5E20)),
                        ),
                      ),
                    ),
                    for (final x in shown.where((x) => x.category == c))
                      ListTile(
                        key: Key('chem-${x.id}'),
                        dense: true,
                        title: Text(x.name),
                        subtitle: x.aliases.isEmpty
                            ? null
                            : Text(x.aliases.join(', ')),
                        onTap: () => Navigator.of(context).pop(x),
                      ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
