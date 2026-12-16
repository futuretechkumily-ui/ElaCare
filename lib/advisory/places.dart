/// Cardamom and pepper growing places in the Idukki high range (and nearby),
/// with approximate coordinates for weather forecasts.
class Place {
  const Place(this.name, this.lat, this.lon);
  final String name;
  final double lat;
  final double lon;
}

const idukkiPlaces = <Place>[
  Place('Kumily', 9.605, 77.164),
  Place('Vandanmedu', 9.704, 77.155),
  Place('Puttady', 9.735, 77.180),
  Place('Anakkara', 9.661, 77.165),
  Place('Kattappana', 9.755, 77.116),
  Place('Nedumkandam', 9.836, 77.159),
  Place('Udumbanchola', 9.900, 77.140),
  Place('Santhanpara', 9.996, 77.239),
  Place('Rajakkad', 9.986, 77.117),
  Place('Munnar', 10.089, 77.060),
  Place('Vandiperiyar', 9.570, 77.090),
  Place('Bodinayakanur', 10.011, 77.349),
  Place('Cumbum', 9.737, 77.282),
];

Place placeByName(String name) => idukkiPlaces.firstWhere(
  (p) => p.name == name,
  orElse: () => idukkiPlaces.first,
);

/// The known town nearest to a map point (rough flat-earth distance is fine
/// at this scale).
Place nearestPlace(double lat, double lon) {
  var best = idukkiPlaces.first;
  var bestD = double.infinity;
  for (final p in idukkiPlaces) {
    final d = (p.lat - lat) * (p.lat - lat) + (p.lon - lon) * (p.lon - lon);
    if (d < bestD) {
      bestD = d;
      best = p;
    }
  }
  return best;
}
