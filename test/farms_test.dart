import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/advisory/farm.dart';
import 'package:highrange_agri/advisory/places.dart';
import 'package:highrange_agri/advisory/weather.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/planter/map_pick_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

class _NoWeather implements WeatherSource {
  @override
  Future<Forecast> forecast(double lat, double lon) async =>
      throw Exception('offline');
}

void main() {
  test('nearest town to a map point', () {
    expect(nearestPlace(9.70, 77.16).name, 'Vandanmedu');
    expect(nearestPlace(10.09, 77.06).name, 'Munnar');
  });

  test('a planter keeps several farms; load gives the active one', () async {
    final repo = DemoFarmRepository();
    const plot = {Crop.cardamom: CropPlot(ageYears: 5, acres: 2)};
    final a = await repo.save(
      'p',
      FarmProfile(place: idukkiPlaces.first, crops: plot),
    );
    final b = await repo.save(
      'p',
      const FarmProfile(
        name: 'Hill estate',
        place: Place('Chinnakanal', 10.03, 77.21),
        crops: plot,
      ),
    );
    expect(a.id, isNot(b.id));
    expect((await repo.list('p')).length, 2);
    expect((await repo.load('p'))!.id, a.id); // first by default
    repo.activeId = b.id;
    expect((await repo.load('p'))!.label, 'Hill estate · Chinnakanal');
    await repo.save('p', b.withId(b.id!)); // update keeps the count
    expect((await repo.list('p')).length, 2);
    await repo.delete('p', b.id!);
    expect((await repo.load('p'))!.id, a.id);
  });

  testWidgets('planter adds a second farm picked on the map and switches', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    MapPickScreen.showTiles = false;
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            farms: DemoFarmRepository(),
            weather: _NoWeather(),
            isDemo: true,
          )
          ..setLanguage(AppLang.en)
          ..setProfile(
            const Profile(
              id: 'p',
              name: 'Joseph',
              phone: '+91',
              role: UserRole.planter,
              lang: 'en',
            ),
          );
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();

    // First farm: a known town.
    await tester.tap(find.byKey(const Key('setup-farm')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('age-cardamom')), '6');
    await tester.tap(find.byKey(const Key('save-farm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kumily'), findsWidgets);

    // Farm list → add a second farm, placed on the map.
    await tester.tap(find.byTooltip('My farm'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-farm')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('farm-name')), 'Hill estate');
    await tester.tap(find.byKey(const Key('pick-map')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('map-town')));
    await tester.pumpAndSettle();
    // The town list is long (every panchayat): scroll to Munnar.
    await tester.scrollUntilVisible(
      find.text('Munnar'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Munnar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('farm-map')), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('map-use')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('farm-point')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('farm-place')),
      'Chithirapuram',
    );
    await tester.enterText(find.byKey(const Key('age-cardamom')), '3');
    await tester.tap(find.byKey(const Key('save-farm')));
    await tester.pumpAndSettle();

    // Back on the list: two farms.
    final farms = await state.farms.list('p');
    expect(farms.length, 2);
    expect(farms[1].place.name, 'Chithirapuram');
    expect(farms[1].place.lat, closeTo(10.089, 0.05));
    await tester.tap(find.byKey(Key('farm-${farms[1].id}')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hill estate · Chithirapuram'), findsWidgets);
  });
}
