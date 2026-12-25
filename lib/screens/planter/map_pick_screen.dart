import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../advisory/places.dart';
import '../../state/app_state.dart';
import '../common/app_theme.dart';

/// Phone GPS position, or null when location is off or not allowed.
Future<LatLng?> deviceLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p == LocationPermission.denied ||
        p == LocationPermission.deniedForever) {
      return null;
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return LatLng(pos.latitude, pos.longitude);
  } catch (_) {
    return null;
  }
}

/// User taps the map (or uses GPS) where the farm, shop, dryer or home is.
/// Returns the picked [Place] (named after the nearest known town; forms
/// let them rename it).
class MapPickScreen extends StatefulWidget {
  const MapPickScreen({super.key, required this.start, this.titleKey});
  final Place start;

  /// App bar title; the farm title by default.
  final String? titleKey;

  /// Turned off in widget tests (no network there).
  static bool showTiles = true;

  /// GPS lookup; tests replace it.
  static Future<LatLng?> Function() locate = deviceLocation;

  @override
  State<MapPickScreen> createState() => _MapPickScreenState();
}

class _MapPickScreenState extends State<MapPickScreen> {
  final _map = MapController();
  late LatLng _point = LatLng(widget.start.lat, widget.start.lon);

  bool _locating = false;

  void _pick(LatLng p) => setState(() => _point = p);

  Future<void> _gps() async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    final p = await MapPickScreen.locate();
    if (!mounted) return;
    setState(() => _locating = false);
    if (p == null) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('loc.gpsFailed'))));
      return;
    }
    _pick(p);
    _map.move(p, 16);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t(widget.titleKey ?? 'farm.pickMap'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: DropdownButtonFormField<String>(
              key: const Key('map-town'),
              isExpanded: true,
              decoration: InputDecoration(labelText: app.t('farm.goTown')),
              items: [
                for (final p in placesSorted(app.lang.name))
                  DropdownMenuItem(
                    value: p.name,
                    child: Text(placeLabel(p.name, app.lang.name)),
                  ),
              ],
              onChanged: (v) {
                final p = placeByName(v!);
                final ll = LatLng(p.lat, p.lon);
                _pick(ll);
                _map.move(ll, 14);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.t('farm.mapHint')),
                TextButton.icon(
                  key: const Key('map-gps'),
                  onPressed: _locating ? null : _gps,
                  icon: _locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  label: Text(app.t('loc.gps')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: FlutterMap(
              key: const Key('farm-map'),
              mapController: _map,
              options: MapOptions(
                initialCenter: _point,
                initialZoom: 13,
                minZoom: 6,
                maxZoom: 18,
                onTap: (_, p) => _pick(p),
              ),
              children: [
                if (MapPickScreen.showTiles)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'app.elacare.mobile',
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _point,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: Icon(
                        Icons.location_on,
                        size: 44,
                        color: context.ink(Color(0xFFC62828)),
                      ),
                    ),
                  ],
                ),
                if (MapPickScreen.showTiles)
                  SimpleAttributionLayer.singleLink(
                    text: '© OpenStreetMap contributors',
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_point.latitude.toStringAsFixed(4)}, '
                    '${_point.longitude.toStringAsFixed(4)}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  FilledButton(
                    key: const Key('map-use'),
                    onPressed: () {
                      final near = nearestPlace(
                        _point.latitude,
                        _point.longitude,
                      );
                      Navigator.of(context).pop(
                        Place(near.name, _point.latitude, _point.longitude),
                      );
                    },
                    child: Text(app.t('farm.usePoint')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
