import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../advisory/farm.dart';
import '../../state/app_state.dart';
import 'farm_setup_screen.dart';
import '../common/app_theme.dart';

/// All of a planter's farms. Tapping one makes it the farm the home screen
/// shows (weather, tasks, spray advice); the pencil edits it.
class FarmsScreen extends StatefulWidget {
  const FarmsScreen({super.key});

  @override
  State<FarmsScreen> createState() => _FarmsScreenState();
}

class _FarmsScreenState extends State<FarmsScreen> with LoadGuard<FarmsScreen> {
  List<FarmProfile>? _farms;
  String? _active;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_farms == null) _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final all = await app.farms.list(app.profile!.id);
    final active = await app.farms.load(app.profile!.id);
    if (!mounted) return;
    setState(() {
      _farms = all;
      _active = active?.id;
    });
  });

  Future<void> _open({FarmProfile? farm}) async {
    final app = AppScope.of(context);
    await Navigator.of(context).push<FarmProfile>(
      MaterialPageRoute(
        builder: (_) => FarmSetupScreen(
          initial: farm,
          canDelete: (_farms?.length ?? 0) > 1,
        ),
      ),
    );
    if (!mounted) return;
    final all = await app.farms.list(app.profile!.id);
    if (all.isEmpty) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await _load();
  }

  void _choose(FarmProfile f) {
    final app = AppScope.of(context);
    app.farms.activeId = f.id;
    Navigator.of(context).pop(f);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final farms = _farms;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('farm.list'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-farm'),
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: Text(app.t('farm.add')),
      ),
      body: farms == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              children: [
                for (final f in farms)
                  Card(
                    child: ListTile(
                      key: Key('farm-${f.id}'),
                      leading: Icon(
                        f.id == _active
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: context.ink(Color(0xFF1B5E20)),
                      ),
                      title: Text(
                        f.label,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        [
                          for (final e in f.crops.entries)
                            '${app.t('crop.${e.key.name}')} '
                                '${e.value.acres} ac',
                          if (f.id == _active) app.t('farm.active'),
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        key: Key('edit-farm-${f.id}'),
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _open(farm: f),
                      ),
                      onTap: () => _choose(f),
                    ),
                  ),
                if (farms.length > 1)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      app.t('farm.mainNote'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
    );
  }
}
