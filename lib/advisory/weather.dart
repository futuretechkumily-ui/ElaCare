import 'dart:convert';

import 'package:http/http.dart' as http;

/// One forecast hour.
class WeatherHour {
  const WeatherHour({
    required this.time,
    required this.tempC,
    required this.humidity,
    required this.rainChance,
    required this.rainMm,
    required this.windKmh,
  });
  final DateTime time;
  final double tempC;
  final double humidity;
  final double rainChance;
  final double rainMm;
  final double windKmh;
}

class Forecast {
  const Forecast(this.hours, {this.isSample = false});
  final List<WeatherHour> hours;

  /// True when this is built-in sample data because the live forecast failed.
  final bool isSample;

  /// Hours from [now] (inclusive of the current hour) for the next [count] hours.
  List<WeatherHour> from(DateTime now, int count) {
    final h0 = DateTime(now.year, now.month, now.day, now.hour);
    return hours.where((h) => !h.time.isBefore(h0)).take(count).toList();
  }
}

abstract class WeatherSource {
  Future<Forecast> forecast(double lat, double lon);
}

/// Free Open-Meteo forecast (no API key). https://open-meteo.com
class OpenMeteoSource implements WeatherSource {
  OpenMeteoSource({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static Uri url(double lat, double lon) =>
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': lat.toStringAsFixed(3),
        'longitude': lon.toStringAsFixed(3),
        'hourly': 'temperature_2m,relative_humidity_2m,precipitation_probability,precipitation,wind_speed_10m',
        'past_days': '7',
        'forecast_days': '7',
        'timezone': 'Asia/Kolkata',
      });

  static Forecast parse(String body) {
    final hourly =
        (jsonDecode(body) as Map<String, dynamic>)['hourly']
            as Map<String, dynamic>;
    final times = (hourly['time'] as List).cast<String>();
    double at(String key, int i) =>
        ((hourly[key] as List)[i] as num?)?.toDouble() ?? 0;
    return Forecast([
      for (var i = 0; i < times.length; i++)
        WeatherHour(
          time: DateTime.parse(times[i]),
          tempC: at('temperature_2m', i),
          humidity: at('relative_humidity_2m', i),
          rainChance: at('precipitation_probability', i),
          rainMm: at('precipitation', i),
          windKmh: at('wind_speed_10m', i),
        ),
    ]);
  }

  @override
  Future<Forecast> forecast(double lat, double lon) async {
    final res = await _client
        .get(url(lat, lon))
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('weather ${res.statusCode}');
    return parse(res.body);
  }
}

/// Built-in sample: humid morning, rain from 3 PM today, dry tomorrow morning.
Forecast sampleForecast(DateTime now) {
  final start = DateTime(now.year, now.month, now.day);
  return Forecast([
    for (var i = 0; i < 72; i++)
      () {
        final t = start.add(Duration(hours: i));
        final rainy = (i >= 15 && i <= 22) || (i >= 39 && i <= 44);
        return WeatherHour(
          time: t,
          tempC: 17 + 7 * (t.hour >= 9 && t.hour <= 16 ? 1 : 0.3),
          humidity: rainy ? 96 : 84,
          rainChance: rainy ? 75 : 15,
          rainMm: rainy ? 2.5 : 0,
          windKmh: 8,
        );
      }(),
  ], isSample: true);
}

enum SprayStatus { go, postpone }

class SprayAdvice {
  const SprayAdvice({
    required this.status,
    this.reasonKey,
    this.nextWindow,
    this.fungalRisk = false,
  });
  final SprayStatus status;

  /// String key explaining a postponement: 'spray.rainSoon' or 'spray.windy'.
  final String? reasonKey;

  /// Start of the next safe spraying window, if one is in the forecast.
  final DateTime? nextWindow;

  /// High humidity in mild temperatures for the next two days.
  final bool fungalRisk;
}

/// Thresholds (draft, to be tuned with agronomists).
const _rainChanceStop = 60.0;
const _rainMmStop = 1.0;
const _windStop = 20.0;
const _windowHours = 4;

bool _dry(WeatherHour h) =>
    h.rainChance < 40 && h.rainMm < 0.5 && h.windKmh < _windStop;

/// Decides whether spraying now is safe and finds the next safe window.
SprayAdvice sprayAdvice(Forecast f, DateTime now) {
  final next6 = f.from(now, 6);
  String? reason;
  if (next6.any(
    (h) => h.rainChance >= _rainChanceStop || h.rainMm >= _rainMmStop,
  )) {
    reason = 'spray.rainSoon';
  } else if (next6.any((h) => h.windKmh >= _windStop)) {
    reason = 'spray.windy';
  }

  DateTime? window;
  final hours = f.from(now, 72);
  for (var i = 0; i + _windowHours + 2 <= hours.length; i++) {
    final h = hours[i];
    if (h.time.hour < 6 || h.time.hour > 14) {
      continue; // spray in daylight, leave time to dry
    }
    final block = hours.sublist(i, i + _windowHours);
    final after = hours.sublist(i + _windowHours, i + _windowHours + 2);
    if (block.every(_dry) &&
        after.every((a) => a.rainChance < _rainChanceStop)) {
      window = h.time;
      break;
    }
  }

  final next48 = f.from(now, 48);
  final fungal =
      next48.isNotEmpty &&
      next48.map((h) => h.humidity).reduce((a, b) => a + b) / next48.length >=
          90 &&
      next48.every((h) => h.tempC >= 15 && h.tempC <= 30);

  return SprayAdvice(
    status: reason == null ? SprayStatus.go : SprayStatus.postpone,
    reasonKey: reason,
    nextWindow: window,
    fungalRisk: fungal,
  );
}
