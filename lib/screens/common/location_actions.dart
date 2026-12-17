import 'package:material_ui/material_ui.dart';

import '../../advisory/places.dart';
import '../../state/app_state.dart';
import '../planter/map_pick_screen.dart';
import 'call_buttons.dart';

/// Google Maps directions to a point.
Uri directionsUri(double lat, double lon) =>
    Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lon');

/// Google Maps link that shows a pin at a point.
Uri mapLink(double lat, double lon) =>
    Uri.parse('https://maps.google.com/?q=$lat,$lon');

/// WhatsApp "share" with a label and a Google Maps link.
Uri shareLocationUri(String label, double lat, double lon) => Uri.parse(
  'https://wa.me/?text=${Uri.encodeComponent('$label\n${mapLink(lat, lon)}')}',
);

/// "Directions" and "Share location" buttons for one map point.
class LocationActions extends StatelessWidget {
  const LocationActions({
    super.key,
    required this.id,
    required this.lat,
    required this.lon,
    required this.label,
  });

  /// Used in the button keys: `dir-<id>`, `share-loc-<id>`.
  final String id;
  final double lat;
  final double lon;

  /// Name sent with the shared link (store, farm or dryer name).
  final String label;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        OutlinedButton.icon(
          key: Key('dir-$id'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => openLink(directionsUri(lat, lon)),
          icon: const Icon(Icons.directions_outlined, size: 18),
          label: Text(app.t('loc.directions')),
        ),
        OutlinedButton.icon(
          key: Key('share-loc-$id'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => openLink(shareLocationUri(label, lat, lon)),
          icon: const Icon(Icons.share_location_outlined, size: 18),
          label: Text(app.t('loc.share')),
        ),
      ],
    );
  }
}

/// Account setting: mark my own point on the map (buyers, store owners,
/// worker leaders, dryers). Shown to others only with a deal or booking.
class MyLocationTile extends StatefulWidget {
  const MyLocationTile({super.key});

  @override
  State<MyLocationTile> createState() => _MyLocationTileState();
}

class _MyLocationTileState extends State<MyLocationTile> {
  (double, double)? _point;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    AppScope.of(context).contacts
        .myLocation()
        .then((p) {
          if (mounted) setState(() => _point = p);
        })
        .catchError((_) {});
  }

  Future<void> _pick() async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final p = _point;
    final start = p == null
        ? idukkiPlaces.first
        : Place(nearestPlace(p.$1, p.$2).name, p.$1, p.$2);
    final picked = await Navigator.of(context).push<Place>(
      MaterialPageRoute(
        builder: (_) => MapPickScreen(start: start, titleKey: 'loc.my'),
      ),
    );
    if (picked == null) return;
    await app.contacts.saveMyLocation(picked.lat, picked.lon);
    if (!mounted) return;
    setState(() => _point = (picked.lat, picked.lon));
    messenger.showSnackBar(SnackBar(content: Text(app.t('loc.saved'))));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = _point;
    return ListTile(
      key: const Key('my-location'),
      leading: const Icon(Icons.location_on_outlined),
      title: Text(app.t('loc.my')),
      subtitle: Text(
        p == null
            ? '${app.t('loc.notSet')} · ${app.t('loc.mySub')}'
            : '${nearestPlace(p.$1, p.$2).name} (${p.$1.toStringAsFixed(4)}, ${p.$2.toStringAsFixed(4)})\n${app.t('loc.mySub')}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: _pick,
    );
  }
}
