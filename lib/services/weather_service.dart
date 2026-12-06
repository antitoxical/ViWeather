import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:timezone/timezone.dart' as tz;
import '../models/weather_model.dart';
import '../utils/weather_time.dart';

class WeatherException implements Exception {
  const WeatherException(this.message);
  final String message;
  @override
  String toString() => message;
}

class WeatherService {
  WeatherService({
    this.apiKey = const String.fromEnvironment('WEATHER_API_KEY'),
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 10),
  }) : _client = client;

  final String apiKey;
  final Duration requestTimeout;
  final http.Client? _client;

  Future<dynamic> _get(String endpoint, Map<String, String> parameters) async {
    if (apiKey.trim().isEmpty) {
      throw const WeatherException('Weather service is not configured.');
    }
    final uri = Uri.https('api.weatherapi.com', '/v1/$endpoint', {
      'key': apiKey,
      ...parameters,
    });
    try {
      final response =
          await (_client?.get(uri) ?? http.get(uri)).timeout(requestTimeout);
      if (response.statusCode != 200) {
        // Never expose the response body or request URL: they may contain a key.
        int? code;
        try {
          code = (jsonDecode(response.body) as Map<String, dynamic>)['error']
              ?['code'] as int?;
        } on FormatException {
          // Gateways can return HTML rather than the provider's JSON errors.
        } on TypeError {
          // An error response does not have to match the provider's schema.
        }
        if (code == 1006) {
          throw const WeatherException('Location not found. Try another city.');
        }
        if (response.statusCode == 401 || response.statusCode == 403) {
          throw const WeatherException(
              'Weather service is temporarily unavailable.');
        }
        throw const WeatherException(
            'Could not load weather. Please try again.');
      }
      return jsonDecode(response.body);
    } on TimeoutException {
      throw const WeatherException(
          'The weather request timed out. Please try again.');
    } on http.ClientException {
      throw const WeatherException(
          'Could not connect. Check your internet connection.');
    } on FormatException {
      throw const WeatherException(
          'The weather service returned an invalid response.');
    }
  }

  Future<WeatherData> getAllWeatherData(String query) async {
    try {
      final data = await _get('forecast.json', {
        'q': query.trim(),
        'days': '5',
        'aqi': 'yes',
      }) as Map<String, dynamic>;
      final days = data['forecast']['forecastday'] as List<dynamic>;
      if (days.isEmpty) {
        throw const WeatherException(
            'No forecast is available for this location.');
      }
      return WeatherData(
        current: CurrentWeather.fromJson(data),
        coordinates: {
          'latitude': (data['location']['lat'] as num).toDouble(),
          'longitude': (data['location']['lon'] as num).toDouble(),
        },
        hourly: days
            .expand((day) => (day['hour'] as List<dynamic>).map((hour) =>
                HourlyForecast.fromJson(hour as Map<String, dynamic>)))
            .toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
        daily: days
            .take(5)
            .map((day) => DailyForecast(
                  day: day['date'],
                  maxTemp: (day['day']['maxtemp_c'] as num).toDouble(),
                  minTemp: (day['day']['mintemp_c'] as num).toDouble(),
                  condition: day['day']['condition']['text'],
                ))
            .toList(),
        details: _parseWeatherDetails(data),
        airQuality: AirQualityCategory.fromEpaIndex(
            data['current']['air_quality']?['us-epa-index']),
      );
    } on FormatException {
      throw const WeatherException(
          'The weather service returned an invalid forecast.');
    } on TypeError {
      throw const WeatherException(
          'The weather service returned an invalid forecast.');
    } on NoSuchMethodError {
      throw const WeatherException(
          'The weather service returned an incomplete forecast.');
    }
  }

  CurrentWeatherDetails _parseWeatherDetails(Map<String, dynamic> data) {
    final today = data['forecast']['forecastday'][0];
    final current = data['current'];
    final timezone = data['location']['tz_id'] as String;
    final date = DateTime.parse(today['date']);
    return CurrentWeatherDetails(
      temperature: (current['temp_c'] as num).toDouble(),
      feelsLikeTemperature: (current['feelslike_c'] as num).toDouble(),
      precipitation: (today['day']['totalprecip_mm'] as num).toDouble(),
      visibility: (current['vis_km'] as num).toDouble(),
      humidity: (current['humidity'] as num).toDouble(),
      pressure: (current['pressure_mb'] as num).toDouble(),
      windSpeed: (current['wind_kph'] as num).toDouble(),
      windGusts: (current['gust_kph'] as num).toDouble(),
      windDirection: current['wind_dir'],
      uvIndex: (current['uv'] as num).toDouble(),
      sunrise: tryParseTime(today['astro']['sunrise'],
          date: date, timezone: timezone),
      sunset: tryParseTime(today['astro']['sunset'],
          date: date, timezone: timezone),
      moonIllumination:
          num.parse('${today['astro']['moon_illumination']}').toDouble(),
      moonPhase: today['astro']['moon_phase'],
      dewPoint: (current['dewpoint_c'] as num).toDouble(),
      cloudCover: (current['cloud'] as num).toDouble(),
      chanceOfRain:
          (today['day']['daily_chance_of_rain'] as num?)?.toInt() ?? 0,
      chanceOfSnow:
          (today['day']['daily_chance_of_snow'] as num?)?.toInt() ?? 0,
      maxDailyWind: (today['day']['maxwind_kph'] as num).toDouble(),
      // forecastday[1] is tomorrow. No history was requested, so yesterday is unknown.
    );
  }

  Future<List<CitySuggestion>> searchCities(String query) async {
    if (query.trim().isEmpty) return [];
    final data =
        await _get('search.json', {'q': query.trim()}) as List<dynamic>;
    return data
        .map((city) => CitySuggestion.fromJson(city as Map<String, dynamic>))
        .toList();
  }

  DateTime? tryParseTime(String? text,
      {required DateTime date, required String timezone}) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(text?.trim() ?? '');
    if (match == null)
      return null; // Includes polar day/night: no sunrise/sunset.
    final hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    if (hour < 1 || hour > 12 || minute > 59) return null;
    return tz.TZDateTime(
        WeatherTime.location(timezone),
        date.year,
        date.month,
        date.day,
        hour % 12 + (match[3]!.toUpperCase() == 'PM' ? 12 : 0),
        minute);
  }
}
