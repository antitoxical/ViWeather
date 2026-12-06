import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:viweather1/models/weather_model.dart';
import 'package:viweather1/screens/home_screen.dart';
import 'package:viweather1/widgets/animated_weather_background.dart';
import 'package:viweather1/services/weather_service.dart';
import 'support/widget_fixtures.dart';

void main() {
  setUpAll(loadRoboto);

  Future<void> start(WidgetTester tester, TestWeatherService service,
      {TestLocationService? location}) async {
    await tester.pumpWidget(testApp(HomeScreen(
        weatherService: service,
        locationService: location ?? TestLocationService())));
    await tester.pump();
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.tap(find.text('Search'));
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  testWidgets(
      'disabled location has an explicit state and leaves manual search usable',
      (tester) async {
    final service = TestWeatherService();
    await start(tester, service);
    expect(find.text('Location unavailable. Search for a city manually.'),
        findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await search(tester, 'Minsk');
    expect(service.queries, ['Minsk']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    service.requests['Minsk']!
        .completeError(const WeatherException('Please try again.'));
    await tester.pump();
    expect(find.text('Please try again.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await close(tester);
  });
  testWidgets('only the latest weather request can update the displayed city',
      (tester) async {
    final a = await weatherData(name: 'Alpha');
    final b = await weatherData(name: 'Beta');
    final service = TestWeatherService();
    await start(tester, service);
    await search(tester, 'Alpha');
    await search(tester, 'Beta');
    service.requests['Beta']!.complete(b);
    await tester.pump();
    service.requests['Alpha']!.complete(a);
    await tester.pump();
    expect(find.byWidgetPredicate((w) => w is Text && w.data == 'Beta'),
        findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is Text && w.data == 'Alpha'),
        findsNothing);
    expect(
        tester
            .widget<AnimatedWeatherBackground>(
                find.byType(AnimatedWeatherBackground))
            .isDay,
        false);
    expect(service.queries, ['Alpha', 'Beta']);
    await close(tester);
  });
  testWidgets('late GPS result cannot override a manual weather request',
      (tester) async {
    final gps = Completer<Position>();
    final service = TestWeatherService();
    await start(tester, service,
        location: TestLocationService(position: gps.future));
    await search(tester, 'Berlin');
    gps.complete(testPosition(53.9, 27.56));
    await tester.pump();
    expect(service.queries, ['Berlin']);
    await close(tester);
    service.requests['Berlin']!.complete(await weatherData());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'search suggestions are debounced and stale responses are ignored',
      (tester) async {
    final service = TestWeatherService();
    await start(tester, service);
    await tester.enterText(find.byType(TextField), 'S');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'Sp');
    await tester.pump(const Duration(milliseconds: 300));
    expect(service.searches, ['Sp']);
    await tester.enterText(find.byType(TextField), 'Berlin');
    await tester.pump(const Duration(milliseconds: 300));
    service.searchRequests['Berlin']!.complete([
      const CitySuggestion(
          name: 'Berlin',
          region: 'Berlin',
          country: 'Germany',
          latitude: 52.52,
          longitude: 13.4)
    ]);
    await tester.pump();
    service.searchRequests['Sp']!.complete([springfield]);
    await tester.pump();
    expect(find.text('Springfield'), findsNothing);
    expect(find.text('Berlin, Germany'), findsOneWidget);
    await close(tester);
  });
  testWidgets('clearing a query invalidates its outstanding suggestions',
      (tester) async {
    final service = TestWeatherService();
    await start(tester, service);
    await tester.enterText(find.byType(TextField), 'Sp');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), '');
    service.searchRequests['Sp']!.complete([springfield]);
    await tester.pump();
    expect(find.text('Springfield'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await close(tester);
  });
  testWidgets(
      'selecting a city requests its coordinates instead of a duplicate name',
      (tester) async {
    final service = TestWeatherService();
    await start(tester, service);
    await tester.enterText(find.byType(TextField), 'Sp');
    await tester.pump(const Duration(milliseconds: 300));
    service.searchRequests['Sp']!.complete([springfield]);
    await tester.pump();
    await tester.tap(find.text('Springfield'));
    await tester.pump();
    expect(service.queries, ['39.78,-89.65']);
    expect(find.text('Illinois, USA'), findsNothing);
    await close(tester);
  });
  testWidgets('late suggestions and GPS completion after disposal are harmless',
      (tester) async {
    final gps = Completer<Position>();
    final service = TestWeatherService();
    await start(tester, service,
        location: TestLocationService(position: gps.future));
    await tester.enterText(find.byType(TextField), 'Sp');
    await tester.pump(const Duration(milliseconds: 300));
    await close(tester);
    service.searchRequests['Sp']!.complete([springfield]);
    gps.completeError(Exception('permission denied'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
  testWidgets('disposing cancels a search debounce before any request starts',
      (tester) async {
    final service = TestWeatherService();
    await start(tester, service);
    await tester.enterText(find.byType(TextField), 'Sp');
    await close(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(service.searches, isEmpty);
  });
  testWidgets('typing a city already supersedes a pending GPS lookup',
      (tester) async {
    final gps = Completer<Position>();
    final service = TestWeatherService();
    await start(tester, service,
        location: TestLocationService(position: gps.future));
    await tester.enterText(find.byType(TextField), 'Berlin');
    gps.complete(testPosition(53.9, 27.56));
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Berlin');
    expect(service.queries, isEmpty);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await close(tester);
  });
  testWidgets(
      'refresh retains existing data and exposes loading and failure states',
      (tester) async {
    final service = TestWeatherService();
    final data = await weatherData(name: 'Alpha');
    await start(tester, service);
    await search(tester, 'Alpha');
    service.requests['Alpha']!.complete(data);
    await tester.pump();
    await search(tester, 'Beta');
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is Text && w.data == 'Alpha'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    service.requests['Beta']!
        .completeError(const WeatherException('Could not connect.'));
    await tester.pump();
    expect(find.text('Could not connect.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byWidgetPredicate((w) => w is Text && w.data == 'Alpha'),
        findsOneWidget);
    await close(tester);
  });
  testWidgets('suggestion failure remains recoverable through manual search',
      (tester) async {
    final service = TestWeatherService();
    await start(tester, service);
    await tester.enterText(find.byType(TextField), 'Sp');
    await tester.pump(const Duration(milliseconds: 300));
    service.searchRequests['Sp']!.completeError(Exception('offline'));
    await tester.pump();
    expect(find.text('City suggestions are unavailable. You can still search.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Search'));
    await tester.pump();
    expect(service.queries, ['Sp']);
    await close(tester);
  });
  testWidgets('the loaded home screen fits a 320px viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final data = await weatherData();
    final service = TestWeatherService();
    await start(tester, service);
    await search(tester, 'Minsk');
    service.requests['Minsk']!.complete(data);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
