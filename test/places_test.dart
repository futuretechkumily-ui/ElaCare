import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/places.dart';

void main() {
  test('all 52 Idukki grama panchayats and both municipalities are listed', () {
    const panchayats = [
      'Adimaly',
      'Alakode',
      'Arakkulam',
      'Ayyappancoil',
      'Bison Valley',
      'Chakkupallam',
      'Chinnakanal',
      'Devikulam',
      'Edamalakkudy',
      'Edavetty',
      'Elappara',
      'Erattayar',
      'Kamakshy',
      'Kanchiyar',
      'Kanjikuzhy',
      'Kanthalloor',
      'Karimannoor',
      'Karimkunnam',
      'Karunapuram',
      'Kodikulam',
      'Kokkayar',
      'Konnathady',
      'Kudayathoor',
      'Kumaramangalam',
      'Kumily',
      'Manakkad',
      'Mankulam',
      'Marayoor',
      'Mariyapuram',
      'Munnar',
      'Muttom',
      'Nedumkandam',
      'Pallivasal',
      'Pampadumpara',
      'Peermade',
      'Peruvanthanam',
      'Purappuzha',
      'Rajakkad',
      'Rajakumari',
      'Santhanpara',
      'Senapathy',
      'Udumbanchola',
      'Udumbannoor',
      'Upputhara',
      'Vandanmedu',
      'Vandiperiyar',
      'Vannappuram',
      'Vathikudy',
      'Vattavada',
      'Vazhathope',
      'Vellathooval',
      'Velliyamattom',
    ];
    expect(panchayats.toSet().length, 52);
    final names = {for (final p in idukkiPlaces) p.name};
    for (final n in [...panchayats, 'Thodupuzha', 'Kattappana']) {
      expect(names, contains(n));
    }
    // No duplicates, every place has a Malayalam name and a point in or
    // next to Idukki district.
    expect(names.length, idukkiPlaces.length);
    for (final p in idukkiPlaces) {
      expect(p.ml, isNotNull, reason: p.name);
      expect(p.lat, inInclusiveRange(9.4, 10.4), reason: p.name);
      expect(p.lon, inInclusiveRange(76.5, 77.4), reason: p.name);
    }
    expect(idukkiPlaces.first.name, 'Kumily');
  });

  test('labels follow the app language; saved names stay English', () {
    expect(placeLabel('Kumily', 'ml'), 'കുമളി');
    expect(placeLabel('Kumily', 'en'), 'Kumily');
    expect(placeLabel('My own place', 'ml'), 'My own place');
    expect(placeByName('കട്ടപ്പന').name, 'Kattappana');
    expect(placesSorted('en').first.name, 'Adimaly');
    expect(placesSorted('ml').length, idukkiPlaces.length);
  });
}
