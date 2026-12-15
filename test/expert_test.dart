import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/advisory/farm.dart';
import 'package:highrange_agri/advisory/places.dart';
import 'package:highrange_agri/advisory/season_alerts.dart';
import 'package:highrange_agri/advisory/weather.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/soil/soil.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

WeatherSummary w({
  double past = 0,
  double next7 = 0,
  double next3 = 0,
  double maxPast = 25,
  double minNext = 18,
  double hum = 80,
}) => WeatherSummary(
  rainPast7: past,
  rainNext7: next7,
  rainNext3: next3,
  maxTempPast7: maxPast,
  minTempNext3: minNext,
  humidityNext3: hum,
);

Set<SeasonAlertKind> kinds(WeatherSummary s, DateTime d) => {
  for (final a in seasonAlerts(s, d)) a.kind,
};

void main() {
  test('lime: 150 g a plant at pH 5, 400 plants is 60 kg', () {
    expect(limeGramsPerPlant(5.0), 150);
    expect(limeGramsPerPlant(6.0), isNull);
    expect(LimePlan(gramsPerPlant: 150, plants: 400).totalKg, 60);
    expect(const CropPlot(ageYears: 5, acres: 2).plantCount, 800);
    expect(const CropPlot(ageYears: 5, acres: 2, plants: 650).plantCount, 650);
  });

  test('lime reminder is before May 15', () {
    final t = calendarTemplates.firstWhere((t) => t.id == 'cd_lime');
    expect(DateTime(2027, t.month, t.day).isBefore(limeDeadline(2027)), isTrue);
  });

  test('season alerts follow the weather, not only the month', () {
    expect(kinds(w(past: 30), DateTime(2027, 4, 20)), {
      SeasonAlertKind.preMonsoon,
      SeasonAlertKind.limeNow,
    });
    expect(kinds(w(), DateTime(2027, 4, 20)), isEmpty);
    expect(kinds(w(past: 150, next3: 1), DateTime(2027, 7, 10)), {
      SeasonAlertKind.sunAfterRain,
    });
    expect(kinds(w(past: 150, next3: 40), DateTime(2027, 7, 10)), isEmpty);
    expect(kinds(w(minNext: 14, hum: 93), DateTime(2026, 12, 15)), {
      SeasonAlertKind.coldMist,
    });
    expect(kinds(w(maxPast: 32, next7: 15), DateTime(2027, 2, 10)), {
      SeasonAlertKind.heatThenRain,
    });
    expect(kinds(w(past: 30), DateTime(2027, 5, 20)), {
      SeasonAlertKind.preMonsoon,
    });
  });

  test('summary reads past and coming rain from the forecast', () {
    final now = DateTime(2026, 12, 15, 12);
    final f = Forecast([
      for (var i = -48; i < 48; i++)
        WeatherHour(
          time: now.add(Duration(hours: i)),
          tempC: i < 0 ? 31 : 14,
          humidity: 95,
          rainChance: 0,
          rainMm: i < 0 ? 1 : 0.5,
          windKmh: 3,
        ),
    ]);
    final s = WeatherSummary.of(f, now);
    expect(s.rainPast7, 48);
    expect(s.rainNext7, 24);
    expect(s.maxTempPast7, 31);
    expect(s.minTempNext3, 14);
    expect(seasonAlerts(s, now).single.kind, SeasonAlertKind.coldMist);
  });

  testWidgets('soil test shows total lime from the plant count', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final farms = DemoFarmRepository();
    await farms.save(
      'p',
      FarmProfile(
        place: idukkiPlaces.first,
        crops: {
          Crop.cardamom: const CropPlot(ageYears: 6, acres: 1, plants: 400),
        },
      ),
    );
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            farms: farms,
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
    await tester.scrollUntilVisible(
      find.byKey(const Key('feature-soil')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('feature-soil')));
    await tester.pumpAndSettle();
    // Weather loads after the first scroll and can push the tile down.
    await tester.ensureVisible(find.byKey(const Key('feature-soil')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feature-soil')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('soil-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('soil-ph')), '5.0');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('soil-save')));
    await tester.tap(find.byKey(const Key('soil-save')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('lime-total')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('150 g × 400 plants = 60 kg'), findsOneWidget);
  });
}
