import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;
import '../models/weather_model.dart';

class WeatherTime {
  static bool _initialized = false;

  static tz.Location location(String timezone) {
    if (!_initialized) {
      data.initializeTimeZones();
      _initialized = true;
    }
    try {
      return tz.getLocation(timezone);
    } on tz.LocationNotFoundException {
      return tz.UTC;
    }
  }

  static tz.TZDateTime inCity(DateTime instant, String timezone) =>
      tz.TZDateTime.from(instant, location(timezone));

  /// Uses instants, including across midnight and daylight-saving transitions.
  /// A short response stays short; missing hours are never copied from today.
  static List<HourlyForecast> upcoming(
    List<HourlyForecast> forecast,
    String timezone, {
    DateTime? now,
    int count = 6,
  }) {
    final local = inCity(now ?? DateTime.now(), timezone);
    final start = local.subtract(Duration(
      minutes: local.minute,
      seconds: local.second,
      milliseconds: local.millisecond,
      microseconds: local.microsecond,
    ));
    final sorted = forecast.where((h) => !h.timestamp.isBefore(start)).toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return sorted.take(count).toList();
  }
}
