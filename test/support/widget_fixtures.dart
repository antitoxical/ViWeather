import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:viweather1/models/weather_model.dart';
import 'package:viweather1/services/location_service.dart';
import 'package:viweather1/services/weather_service.dart';
import 'weather_fixture.dart';

/// Ahem makes every glyph a square. Use Flutter's own cached Roboto fonts so
/// layout regressions are checked with the font the Android app actually uses.
Future<void> loadRoboto() async {
  final config = File('.dart_tool/package_config.json').absolute;
  final packages = jsonDecode(await config.readAsString())['packages'] as List;
  final flutter = packages.singleWhere((p) => p['name'] == 'flutter');
  final sdk =
      Directory.fromUri(config.uri.resolve(flutter['rootUri'] as String))
          .parent
          .parent;
  final loader = FontLoader('Roboto');
  for (final name in ['Regular', 'Light', 'Bold']) {
    final file =
        File('${sdk.path}/bin/cache/artifacts/material_fonts/Roboto-$name.ttf');
    loader.addFont(file.readAsBytes().then(ByteData.sublistView));
  }
  await loader.load();
}

Widget testApp(Widget child, {double scale = 1}) => MaterialApp(
      theme: ThemeData(fontFamily: 'Roboto'),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: child,
    );

Future<WeatherData> weatherData({String name = 'Minsk'}) => WeatherService(
      apiKey: 'test-key',
      client: MockClient((_) async =>
          http.Response(jsonEncode(weatherFixture(name: name)), 200)),
    ).getAllWeatherData(name);

class TestLocationService extends LocationService {
  TestLocationService({this.position, this.reverse});
  final Future<Position>? position;
  final Future<LocationInfo>? reverse;

  @override
  Future<Position> getCurrentLocation() =>
      position ?? Future.error(Exception('disabled'));

  @override
  Future<LocationInfo> getCityFromCoordinates(double lat, double lon,
          {bool translate = true}) =>
      reverse ??
      Future.value(LocationInfo(
          cityName: 'Map label',
          countryCode: 'BY',
          countryName: 'Belarus',
          fullAddress: ''));
}

Position testPosition(double lat, double lon) => Position(
      latitude: lat,
      longitude: lon,
      timestamp: DateTime.utc(2026, 12, 6),
      accuracy: 10,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

class TestWeatherService extends WeatherService {
  TestWeatherService() : super(apiKey: 'test-key');
  final queries = <String>[];
  final searches = <String>[];
  final requests = <String, Completer<WeatherData>>{};
  final searchRequests = <String, Completer<List<CitySuggestion>>>{};

  @override
  Future<WeatherData> getAllWeatherData(String query) {
    queries.add(query);
    return (requests[query] ??= Completer<WeatherData>()).future;
  }

  @override
  Future<List<CitySuggestion>> searchCities(String query) {
    searches.add(query);
    return (searchRequests[query] ??= Completer<List<CitySuggestion>>()).future;
  }
}

const springfield = CitySuggestion(
    name: 'Springfield',
    region: 'Illinois',
    country: 'USA',
    latitude: 39.78,
    longitude: -89.65);
