/// Places in Idukki district (and the two Tamil Nadu auction towns next to
/// it), with approximate coordinates for weather forecasts and maps.
///
/// The list holds all 52 grama panchayats of Idukki district, the two
/// municipalities (Thodupuzha, Kattappana) and a few well-known towns.
/// Panchayat names follow the Kerala LSG / OpenStreetMap list; the point
/// is the panchayat's main town, good to a few km.
class Place {
  const Place(this.name, this.lat, this.lon, [this.ml]);

  /// English name. This is what is saved in the database.
  final String name;
  final double lat;
  final double lon;

  /// Malayalam name, shown when the app is in Malayalam.
  final String? ml;
}

/// What to show for a saved place name in the app's language. Names that
/// are not in the list (typed by the user) are shown as they are.
String placeLabel(String name, String langCode) {
  if (langCode != 'ml') return name;
  for (final p in idukkiPlaces) {
    if (p.name == name) return p.ml ?? name;
  }
  return name;
}

/// The list sorted by the name the user sees, for dropdowns.
List<Place> placesSorted(String langCode) {
  final list = [...idukkiPlaces];
  list.sort(
    (a, b) =>
        placeLabel(a.name, langCode).compareTo(placeLabel(b.name, langCode)),
  );
  return list;
}

/// Kumily stays first: it is the default place everywhere.
const idukkiPlaces = <Place>[
  Place('Kumily', 9.605, 77.164, 'കുമളി'),
  // Grama panchayats (52), A to Z.
  Place('Adimaly', 10.014, 76.953, 'അടിമാലി'),
  Place('Alakode', 9.895, 76.745, 'ആലക്കോട്'),
  Place('Arakkulam', 9.812, 76.858, 'അറക്കുളം'),
  Place('Ayyappancoil', 9.716, 77.033, 'അയ്യപ്പൻകോവിൽ'),
  Place('Bison Valley', 9.995, 77.050, 'ബൈസൺവാലി'),
  Place('Chakkupallam', 9.653, 77.123, 'ചക്കുപള്ളം'),
  Place('Chinnakanal', 10.030, 77.210, 'ചിന്നക്കനാൽ'),
  Place('Devikulam', 10.063, 77.104, 'ദേവികുളം'),
  Place('Edamalakkudy', 10.175, 76.975, 'ഇടമലക്കുടി'),
  Place('Edavetty', 9.910, 76.700, 'ഇടവെട്ടി'),
  Place('Elappara', 9.630, 76.980, 'ഏലപ്പാറ'),
  Place('Erattayar', 9.798, 77.105, 'ഇരട്ടയാർ'),
  Place('Kamakshy', 9.830, 77.050, 'കാമാക്ഷി'),
  Place('Kanchiyar', 9.735, 77.075, 'കാഞ്ചിയാർ'),
  Place('Kanjikuzhy', 9.920, 76.930, 'കഞ്ഞിക്കുഴി'),
  Place('Kanthalloor', 10.240, 77.200, 'കാന്തല്ലൂർ'),
  Place('Karimannoor', 9.920, 76.790, 'കരിമണ്ണൂർ'),
  Place('Karimkunnam', 9.870, 76.690, 'കരിങ്കുന്നം'),
  Place('Karunapuram', 9.761, 77.221, 'കരുണാപുരം'),
  Place('Kodikulam', 9.940, 76.730, 'കോടിക്കുളം'),
  Place('Kokkayar', 9.570, 76.880, 'കൊക്കയാർ'),
  Place('Konnathady', 9.967, 77.017, 'കൊന്നത്തടി'),
  Place('Kudayathoor', 9.830, 76.790, 'കുടയത്തൂർ'),
  Place('Kumaramangalam', 9.920, 76.690, 'കുമാരമംഗലം'),
  Place('Manakkad', 9.870, 76.660, 'മണക്കാട്'),
  Place('Mankulam', 10.110, 76.950, 'മാങ്കുളം'),
  Place('Marayoor', 10.270, 77.160, 'മറയൂർ'),
  Place('Mariyapuram', 9.850, 76.985, 'മരിയാപുരം'),
  Place('Munnar', 10.089, 77.060, 'മൂന്നാർ'),
  Place('Muttom', 9.850, 76.730, 'മുട്ടം'),
  Place('Nedumkandam', 9.836, 77.159, 'നെടുങ്കണ്ടം'),
  Place('Pallivasal', 10.040, 77.050, 'പള്ളിവാസൽ'),
  Place('Pampadumpara', 9.791, 77.158, 'പാമ്പാടുംപാറ'),
  Place('Peermade', 9.570, 76.980, 'പീരുമേട്'),
  Place('Peruvanthanam', 9.550, 76.920, 'പെരുവന്താനം'),
  Place('Purappuzha', 9.880, 76.630, 'പുറപ്പുഴ'),
  Place('Rajakkad', 9.986, 77.117, 'രാജാക്കാട്'),
  Place('Rajakumari', 9.970, 77.160, 'രാജകുമാരി'),
  Place('Santhanpara', 9.996, 77.239, 'ശാന്തൻപാറ'),
  Place('Senapathy', 9.930, 77.150, 'സേനാപതി'),
  Place('Udumbanchola', 9.900, 77.140, 'ഉടുമ്പൻചോല'),
  Place('Udumbannoor', 9.900, 76.830, 'ഉടുമ്പന്നൂർ'),
  Place('Upputhara', 9.683, 77.017, 'ഉപ്പുതറ'),
  Place('Vandanmedu', 9.704, 77.155, 'വണ്ടന്മേട്'),
  Place('Vandiperiyar', 9.570, 77.090, 'വണ്ടിപ്പെരിയാർ'),
  Place('Vannappuram', 9.980, 76.800, 'വണ്ണപ്പുറം'),
  Place('Vathikudy', 9.880, 77.020, 'വാത്തിക്കുടി'),
  Place('Vattavada', 10.183, 77.257, 'വട്ടവട'),
  Place('Vazhathope', 9.846, 76.970, 'വാഴത്തോപ്പ്'),
  Place('Vellathooval', 10.020, 76.960, 'വെള്ളത്തൂവൽ'),
  Place('Velliyamattom', 9.860, 76.790, 'വെള്ളിയാമറ്റം'),
  // Municipalities.
  Place('Kattappana', 9.755, 77.116, 'കട്ടപ്പന'),
  Place('Thodupuzha', 9.894, 76.718, 'തൊടുപുഴ'),
  // Well-known towns inside the panchayats above.
  Place('Anakkara', 9.661, 77.165, 'ആനക്കര'),
  Place('Cheruthoni', 9.852, 76.965, 'ചെറുതോണി'),
  Place('Kambammettu', 9.790, 77.205, 'കമ്പംമെട്ട്'),
  Place('Kuttikkanam', 9.585, 76.972, 'കുട്ടിക്കാനം'),
  Place('Moolamattom', 9.795, 76.849, 'മൂലമറ്റം'),
  Place('Murickassery', 9.885, 77.040, 'മുരിക്കാശ്ശേരി'),
  Place('Painavu', 9.850, 76.940, 'പൈനാവ്'),
  Place('Pooppara', 9.990, 77.225, 'പൂപ്പാറ'),
  Place('Puliyanmala', 9.770, 77.125, 'പുളിയന്മല'),
  Place('Puttady', 9.735, 77.180, 'പുറ്റടി'),
  Place('Thookkupalam', 9.820, 77.170, 'തൂക്കുപാലം'),
  // Tamil Nadu auction towns next to the district.
  Place('Bodinayakanur', 10.011, 77.349, 'ബോഡിനായ്ക്കന്നൂർ'),
  Place('Cumbum', 9.737, 77.282, 'കമ്പം'),
];

Place placeByName(String name) => idukkiPlaces.firstWhere(
  (p) => p.name == name || p.ml == name,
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
