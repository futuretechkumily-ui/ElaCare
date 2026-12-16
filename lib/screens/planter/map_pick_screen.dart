import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../advisory/places.dart';
import '../../state/app_state.dart';

/// Planter taps the map where the farm is. Returns the picked [Place]
/// (named after the nearest known town; the form lets them rename it).
class MapPickScreen extends StatefulWidget {
  const MapPickScreen({super.key, required this.start});
  final Place start;

  /// Turned off in widget tests (no network there).
  static bool showTiles = true;

  @override
  State<MapPickScreen> createState() => _MapPickScreenState();
}

class _MapPickScreenState extends State<MapPickScreen> {
  final _map = MapController();
  late LatLng _point = LatLng(widget.start.lat, widget.start.lon);

  void _pick(LatLng p) => setState(() => _point = p);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('farm.pickMap'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: DropdownButtonFormField<String>(
              key: const Key('map-town'),
              isExpanded: true,
              decoration: InputDecoration(labelText: app.t('farm.goTown')),
              items: [
                for (final p in idukkiPlaces)
                  DropdownMenuItem(value: p.name, child: Text(p.name)),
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
            child: Text(app.t('farm.mapHint')),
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
                      child: const Icon(
                        Icons.location_on,
                        size: 44,
                        color: Color(0xFFC62828),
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
