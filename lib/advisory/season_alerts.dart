/// Weather-based alerts that complement the month-based crop calendar.
///
/// From the agri expert (Dec 2026): Fusarium and other rots need 3-4
/// preventive rounds a year, timed by the weather rather than the date:
/// 1. Summer rains ending, before the monsoon (Mar-May).
/// 2. A sunny break after heavy monsoon rain (Jun-Aug).
/// 3. Cold wind and mist (Sep-Dec).
/// 4. Heat followed by summer rain (Jan-Mar).
/// Lime goes in after the summer rains, by about May 15.
///
/// The rain and temperature thresholds below are a DRAFT for the expert
/// to tune; they are not from him.
library;

import 'weather.dart';

enum SeasonAlertKind {
  preMonsoon,
  sunAfterRain,
  coldMist,
  heatThenRain,
  limeNow,
}

class SeasonAlert {
  const SeasonAlert(this.kind);
  final SeasonAlertKind kind;

  /// Fusarium / rot alerts; lime is a soil task.
  bool get isFungal => kind != SeasonAlertKind.limeNow;
  String get titleKey => 'season.${kind.name}';
  String get bodyKey => 'season.${kind.name}.body';
}

/// Weather numbers the rules look at.
class WeatherSummary {
  const WeatherSummary({
    required this.rainPast7,
    required this.rainNext7,
    required this.rainNext3,
    required this.maxTempPast7,
    required this.minTempNext3,
    required this.humidityNext3,
  });
  final double rainPast7; // mm
  final double rainNext7; // mm
  final double rainNext3; // mm
  final double maxTempPast7; // °C
  final double minTempNext3; // °C
  final double humidityNext3; // average %

  factory WeatherSummary.of(Forecast f, DateTime now) {
    final hours = f.hours;
    Iterable<WeatherHour> between(Duration a, Duration b) => hours.where(
      (h) => !h.time.isBefore(now.add(a)) && h.time.isBefore(now.add(b)),
    );
    double rain(Iterable<WeatherHour> hs) =>
        hs.fold(0.0, (s, h) => s + h.rainMm);
    final past = between(const Duration(days: -7), Duration.zero);
    final next3 = between(Duration.zero, const Duration(days: 3)).toList();
    return WeatherSummary(
      rainPast7: rain(past),
      rainNext7: rain(between(Duration.zero, const Duration(days: 7))),
      rainNext3: rain(next3),
      maxTempPast7: past.fold(-99.0, (m, h) => h.tempC > m ? h.tempC : m),
      minTempNext3: next3.fold(99.0, (m, h) => h.tempC < m ? h.tempC : m),
      humidityNext3: next3.isEmpty
          ? 0
          : next3.fold(0.0, (s, h) => s + h.humidity) / next3.length,
    );
  }
}

/// Alerts for [now] given the weather around it.
List<SeasonAlert> seasonAlerts(WeatherSummary w, DateTime now) {
  final m = now.month;
  final summerRain = w.rainPast7 >= 20 || w.rainNext7 >= 20;
  return [
    if (m >= 3 && m <= 5 && summerRain)
      const SeasonAlert(SeasonAlertKind.preMonsoon),
    if (m >= 6 && m <= 8 && w.rainPast7 >= 100 && w.rainNext3 < 5)
      const SeasonAlert(SeasonAlertKind.sunAfterRain),
    if (m >= 9 && m <= 12 && w.minTempNext3 <= 16 && w.humidityNext3 >= 88)
      const SeasonAlert(SeasonAlertKind.coldMist),
    if (m >= 1 && m <= 3 && w.maxTempPast7 >= 30 && w.rainNext7 >= 10)
      const SeasonAlert(SeasonAlertKind.heatThenRain),
    if ((m == 4 || (m == 5 && now.day <= 15)) &&
        (w.rainPast7 >= 10 || w.rainNext7 >= 10))
      const SeasonAlert(SeasonAlertKind.limeNow),
  ];
}
