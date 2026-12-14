import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/advisory/farm.dart';
import 'package:highrange_agri/advisory/places.dart';
import 'package:highrange_agri/advisory/weather.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

WeatherHour hour(
  DateTime t, {
  double rain = 0,
  double mm = 0,
  double wind = 5,
  double hum = 80,
  double temp = 22,
}) => WeatherHour(
  time: t,
  tempC: temp,
  humidity: hum,
  rainChance: rain,
  rainMm: mm,
  windKmh: wind,
);

Forecast forecast(
  DateTime start,
  int n,
  WeatherHour Function(DateTime t, int i) f,
) =>
    Forecast([for (var i = 0; i < n; i++) f(start.add(Duration(hours: i)), i)]);

class FakeWeather implements WeatherSource {
  FakeWeather(this.f);
  final Forecast? f;
  @override
  Future<Forecast> forecast(double lat, double lon) async =>
      f ?? (throw Exception('offline'));
}

void main() {
  final morning = DateTime(2026, 12, 14, 8);

  group('crop calendar', () {
    test('cardamom tasks are sorted and within the year', () {
      final tasks = upcomingTasks({Crop.cardamom: 6}, DateTime(2026, 12, 14));
      expect(
        tasks.first.template.id,
        'cd_thrips1',
      ); // 15 March 2027 (Dec 1 mulch already passed)
      expect(tasks.every((t) => t.template.crop == Crop.cardamom), isTrue);
      for (var i = 1; i < tasks.length; i++) {
        expect(tasks[i].due.isBefore(tasks[i - 1].due), isFalse);
      }
      expect(
        tasks.length,
        calendarTemplates.where((t) => t.crop == Crop.cardamom).length,
      );
    });

    test('young plants skip age-limited tasks', () {
      final tasks = upcomingTasks({Crop.pepper: 1}, DateTime(2026, 1, 1));
      expect(tasks.any((t) => t.template.id == 'pp_pollu'), isFalse);
    });

    test('every template has a title in all four languages', () {
      for (final t in calendarTemplates) {
        expect(stringEntry(t.titleKey)?.length, 4, reason: t.titleKey);
      }
    });
  });

  group('weather', () {
    test('parses Open-Meteo hourly data, treating null as 0', () {
      final f = OpenMeteoSource.parse(
        File('test/fixtures/open_meteo.json').readAsStringSync(),
      );
      expect(f.hours, hasLength(3));
      expect(f.hours.first.time, DateTime(2026, 12, 14, 8));
      expect(f.hours[1].tempC, 21.4);
      expect(f.hours[2].rainChance, 0);
    });

    test('dry forecast: go', () {
      final f = forecast(morning, 48, (t, _) => hour(t));
      final a = sprayAdvice(f, morning);
      expect(a.status, SprayStatus.go);
      expect(a.nextWindow, morning);
    });

    test('rain in 3 hours: postpone, next window tomorrow morning', () {
      final f = forecast(
        morning,
        48,
        (t, i) => (i >= 3 && i <= 14) ? hour(t, rain: 80, mm: 3) : hour(t),
      );
      final a = sprayAdvice(f, morning);
      expect(a.status, SprayStatus.postpone);
      expect(a.reasonKey, 'spray.rainSoon');
      expect(a.nextWindow, DateTime(2026, 12, 15, 6));
    });

    test('windy: postpone', () {
      final f = forecast(morning, 24, (t, _) => hour(t, wind: 30));
      expect(sprayAdvice(f, morning).reasonKey, 'spray.windy');
    });

    test('humid and mild for two days: fungal risk', () {
      final f = forecast(morning, 48, (t, _) => hour(t, hum: 95, temp: 20));
      expect(sprayAdvice(f, morning).fungalRisk, isTrue);
    });
  });

  testWidgets('planter sets up farm and sees spray advice and tasks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final rainy = forecast(
      DateTime(2026, 12, 14),
      72,
      (t, i) => (i >= 10 && i <= 20) ? hour(t, rain: 80, mm: 2) : hour(t),
    );
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            farms: DemoFarmRepository(),
            weather: FakeWeather(rainy),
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

    expect(find.byKey(const Key('setup-farm')), findsOneWidget);
    await tester.tap(find.byKey(const Key('setup-farm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-farm')));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('age-cardamom')), '6');
    await tester.tap(find.byKey(const Key('save-farm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('spray-advice')), findsOneWidget);
    expect(find.text('Upcoming tasks'), findsOneWidget);
    expect((await state.farms.load('p'))!.place.name, idukkiPlaces.first.name);
  });
}
