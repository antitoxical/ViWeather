import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viweather1/services/location_service.dart';
import 'package:viweather1/widgets/weather_map.dart';
import 'support/widget_fixtures.dart';

class MapLabels extends TestLocationService {
  final pending = <Completer<LocationInfo>>[];
  @override
  Future<LocationInfo> getCityFromCoordinates(double lat, double lon,
      {bool translate = true}) {
    final request = Completer<LocationInfo>();
    pending.add(request);
    return request.future;
  }
}

LocationInfo label(String city) => LocationInfo(
    cityName: city,
    countryCode: 'BY',
    countryName: 'Belarus',
    fullAddress: city);

void main() {
  setUpAll(loadRoboto);
  testWidgets('late map label lookup cannot update a disposed widget',
      (tester) async {
    final locations = MapLabels();
    await tester.pumpWidget(testApp(Scaffold(
        body: WeatherMap(
            latitude: 53.9,
            longitude: 27.56,
            locationService: locations,
            onLocationSelected: (_, __, ___) async {}))));
    await tester.pumpWidget(const SizedBox());
    locations.pending.single.complete(label('Late'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
  testWidgets('an older map lookup cannot overwrite a newer coordinate label',
      (tester) async {
    final locations = MapLabels();
    Widget map(double lat) => testApp(Scaffold(
        body: WeatherMap(
            latitude: lat,
            longitude: 27.56,
            locationService: locations,
            onLocationSelected: (_, __, ___) async {})));
    await tester.pumpWidget(map(53.9));
    await tester.pumpWidget(map(54));
    expect(locations.pending.length, 2);
    locations.pending[1].complete(label('New'));
    await tester.pump();
    locations.pending[0].complete(label('Old'));
    await tester.pump();
    expect(find.text('New, BY'), findsOneWidget);
    expect(find.text('Old, BY'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'a map tap requests weather before its optional reverse lookup finishes',
      (tester) async {
    final locations = MapLabels();
    var called = false;
    final weather = Completer<void>();
    await tester.pumpWidget(testApp(Scaffold(
        body: WeatherMap(
            latitude: 53.9,
            longitude: 27.56,
            locationService: locations,
            onLocationSelected: (lat, lon, _) {
              called = true;
              expect(lat, closeTo(53.9, 0.001));
              expect(lon, closeTo(27.56, 0.001));
              return weather.future;
            }))));
    await tester.tap(find.byType(FlutterMap));
    await tester.pump(const Duration(milliseconds: 350));
    expect(called, true);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    weather.complete();
    for (final request in locations.pending) {
      request.complete(label('Late'));
    }
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
