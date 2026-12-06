import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:viweather1/models/weather_model.dart';
import 'package:viweather1/services/weather_service.dart';
import 'package:viweather1/utils/weather_time.dart';
import 'support/weather_fixture.dart';

WeatherService serviceFor(Map<String, dynamic> fixture) => WeatherService(
    apiKey: 'test-key',
    client: MockClient((_) async => http.Response(jsonEncode(fixture), 200)));

void main() {
  test('loads the whole forecast atomically in one request', () async {
    var count = 0;
    final service = WeatherService(
        apiKey: 'test-key',
        client: MockClient((request) async {
          count++;
          expect(request.url.path, '/v1/forecast.json');
          expect(request.url.queryParameters['aqi'], 'yes');
          return http.Response(jsonEncode(weatherFixture()), 200);
        }));
    final data = await service.getAllWeatherData('Minsk');
    expect(count, 1);
    expect(data.hourly.length, 48);
    expect(data.daily.length, 2);
    expect(data.coordinates, {'latitude': 53.9, 'longitude': 27.56});
    expect(data.current.isDay, false);
    expect(data.details.yesterdayMaxWind, isNull);
    expect(data.details.moonIllumination, 50);
  });

  test('encodes a city name as one query value', () async {
    final service = WeatherService(
        apiKey: 'test-key',
        client: MockClient((request) async {
          expect(request.url.queryParameters['q'], 'Minsk&aqi=no#tag');
          expect(request.url.queryParametersAll['aqi'], ['yes']);
          expect(request.url.fragment, isEmpty);
          return http.Response(jsonEncode(weatherFixture()), 200);
        }));
    await service.getAllWeatherData('Minsk&aqi=no#tag');
  });

  test('retains the selected city coordinates and identity', () async {
    final service = WeatherService(
        apiKey: 'test-key',
        client: MockClient((request) async {
          expect(request.url.queryParameters['q'], 'Springfield');
          return http.Response(
              jsonEncode([
                {
                  'name': 'Springfield',
                  'region': 'Illinois',
                  'country': 'USA',
                  'lat': 39.78,
                  'lon': -89.65
                }
              ]),
              200);
        }));
    final cities = await service.searchCities('Springfield');
    expect(cities.single.region, 'Illinois');
    expect(cities.single.latitude, 39.78);
    expect(cities.single.longitude, -89.65);
  });

  for (var index = 1; index <= 6; index++) {
    test('preserves EPA category $index without inventing a numeric AQI',
        () async {
      final data = await serviceFor(weatherFixture(epa: index))
          .getAllWeatherData('Minsk');
      expect(data.airQuality, AirQualityCategory.values[index - 1]);
      expect(data.airQuality!.epaIndex, index);
    });
  }
  for (final index in [null, 0, 7]) {
    test('missing or invalid EPA index $index stays unavailable', () async {
      expect(
          (await serviceFor(weatherFixture(epa: index))
                  .getAllWeatherData('Minsk'))
              .airQuality,
          isNull);
    });
  }

  test('empty forecast does not index a nonexistent day', () async {
    await expectLater(
        serviceFor(weatherFixture(days: 0)).getAllWeatherData('Minsk'),
        throwsA(isA<WeatherException>()));
  });
  test('missing required temperature is not fabricated as zero', () async {
    final fixture = weatherFixture();
    (fixture['current'] as Map).remove('temp_c');
    await expectLater(serviceFor(fixture).getAllWeatherData('Minsk'),
        throwsA(isA<WeatherException>()));
  });
  test('a key is required and is never sent when absent', () async {
    var called = false;
    final service = WeatherService(
        apiKey: '',
        client: MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }));
    await expectLater(
        service.getAllWeatherData('Minsk'), throwsA(isA<WeatherException>()));
    expect(called, false);
  });
  for (final response in [
    http.Response('<html>test-key</html>', 502),
    http.Response('[]', 403),
    http.Response('{"error":{"code":2006,"message":"test-key"}}', 401)
  ]) {
    test(
        'HTTP ${response.statusCode} is safe to show without raw response or key',
        () async {
      final service = WeatherService(
          apiKey: 'test-key', client: MockClient((_) async => response));
      await expectLater(
          service.getAllWeatherData('Minsk'),
          throwsA(isA<WeatherException>().having(
              (e) => e.message, 'message', isNot(contains('test-key')))));
    });
  }
  test('bad JSON in a successful response becomes a recoverable error',
      () async {
    final service = WeatherService(
        apiKey: 'test-key',
        client: MockClient((_) async => http.Response('invalid', 200)));
    await expectLater(
        service.getAllWeatherData('Minsk'), throwsA(isA<WeatherException>()));
  });
  test('request timeout becomes a recoverable error', () async {
    final service = WeatherService(
        apiKey: 'test-key',
        requestTimeout: const Duration(milliseconds: 1),
        client: MockClient((_) => Completer<http.Response>().future));
    await expectLater(
        service.getAllWeatherData('Minsk'),
        throwsA(isA<WeatherException>()
            .having((e) => e.message, 'message', contains('timed out'))));
  });
  test('provider location-not-found error is actionable', () async {
    final service = WeatherService(
        apiKey: 'test-key',
        client: MockClient(
            (_) async => http.Response('{"error":{"code":1006}}', 400)));
    await expectLater(
        service.getAllWeatherData('unknown'),
        throwsA(isA<WeatherException>().having(
            (e) => e.message, 'message', contains('Location not found'))));
  });

  test('astronomy uses the forecast date and city time zone', () async {
    final data = await serviceFor(weatherFixture()).getAllWeatherData('Minsk');
    expect(data.details.sunrise!.toUtc(), DateTime.utc(2026, 12, 6, 6, 11));
    expect(data.details.sunset!.hour, 16);
    final service = serviceFor(weatherFixture());
    expect(
        service
            .tryParseTime('12:00 AM',
                date: DateTime(2026, 12, 6), timezone: 'Europe/Minsk')!
            .hour,
        0);
    expect(
        service
            .tryParseTime('12:00 PM',
                date: DateTime(2026, 12, 6), timezone: 'Europe/Minsk')!
            .hour,
        12);
  });
  test('unavailable polar sunrise does not break all weather', () async {
    final fixture = weatherFixture();
    fixture['forecast']['forecastday'][0]['astro']['sunrise'] = 'No sunrise';
    fixture['forecast']['forecastday'][0]['astro']['sunset'] = 'No sunset';
    final data = await serviceFor(fixture).getAllWeatherData('Minsk');
    expect(data.details.sunrise, isNull);
    expect(data.details.sunset, isNull);
    expect(data.current.temperature, -3);
  });

  test('next six hours cross midnight into tomorrow', () async {
    final data = await serviceFor(weatherFixture()).getAllWeatherData('Minsk');
    final hours = WeatherTime.upcoming(data.hourly, 'Europe/Minsk',
        now: DateTime.utc(2026, 12, 6, 20, 30));
    expect(
        hours.map((h) => h.temperature), [2.3, 10.0, 10.1, 10.2, 10.3, 10.4]);
    expect(
        hours.map((h) => WeatherTime.inCity(h.timestamp, 'Europe/Minsk').hour),
        [23, 0, 1, 2, 3, 4]);
  });
  test('short or exhausted forecasts never wrap around to older data',
      () async {
    final data =
        await serviceFor(weatherFixture(days: 1)).getAllWeatherData('Minsk');
    expect(
        WeatherTime.upcoming(data.hourly, 'Europe/Minsk',
                now: DateTime.utc(2026, 12, 6, 20, 30))
            .length,
        1);
    expect(
        WeatherTime.upcoming(data.hourly, 'Europe/Minsk',
            now: DateTime.utc(2026, 12, 7)),
        isEmpty);
  });
  test('city time supports half-hour offsets and an invalid zone', () {
    expect(WeatherTime.inCity(DateTime.utc(2026, 12, 6), 'Asia/Kolkata').minute,
        30);
    expect(WeatherTime.inCity(DateTime.utc(2026, 12, 6), 'invalid').hour, 0);
  });
  test('repeated DST hours remain distinct and in chronological order', () {
    final start = DateTime.utc(2026, 11, 1, 5);
    final hours = List.generate(
        7,
        (i) => HourlyForecast(
            time: '',
            timestamp: start.add(Duration(hours: i)),
            temperature: i.toDouble(),
            condition: 'Clear'));
    final result = WeatherTime.upcoming(hours, 'America/New_York',
        now: DateTime.utc(2026, 11, 1, 6, 30));
    expect(result.first.temperature, 1);
    expect(result.length, 6);
  });
}
