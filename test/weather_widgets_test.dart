import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viweather1/cards/air_quality_card.dart';
import 'package:viweather1/cards/sunrise_card.dart';
import 'package:viweather1/models/weather_model.dart';
import 'package:viweather1/screens/air_quality_screen.dart';
import 'package:viweather1/screens/precipitation_screen.dart';
import 'package:viweather1/screens/sunrise_screen.dart';
import 'package:viweather1/screens/wind_screen.dart';
import 'package:viweather1/widgets/forecast_chart.dart';
import 'package:viweather1/widgets/humidity_chart.dart';
import 'package:viweather1/widgets/precipitation_chart.dart';
import 'package:viweather1/widgets/pressure_chart.dart';
import 'package:viweather1/widgets/temperature_chart.dart';
import 'package:viweather1/widgets/wind_chart.dart';
import 'support/widget_fixtures.dart';

void main() {
  setUpAll(loadRoboto);

  void narrow(WidgetTester tester) {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  for (final category in AirQualityCategory.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'EPA ${category.epaIndex} card wraps on a narrow screen at text scale $scale',
          (tester) async {
        narrow(tester);
        await tester.pumpWidget(testApp(
            Scaffold(
                body: Center(
                    child: SizedBox(
                        width: 256,
                        child: AirQualityCard(
                            category: category,
                            description:
                                'Current air quality in your region')))),
            scale: scale));
        expect(find.text(category.label), findsOneWidget);
        expect(find.text('US EPA category ${category.epaIndex} of 6'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets(
      'missing air-quality data does not navigate to a fabricated value',
      (tester) async {
    await tester.pumpWidget(
        testApp(const Scaffold(body: AirQualityCard(description: ''))));
    expect(find.text('No data available'), findsOneWidget);
    await tester.tap(find.text('Air Quality'));
    await tester.pump();
    expect(find.byType(AirQualityDetailScreen), findsNothing);
    expect(find.text('50'), findsNothing);
  });
  testWidgets('EPA detail reports categories rather than numeric AQI ranges',
      (tester) async {
    narrow(tester);
    await tester.pumpWidget(testApp(
        const AirQualityDetailScreen(
            category: AirQualityCategory.unhealthyForSensitiveGroups,
            isDay: false),
        scale: 2));
    expect(find.text('US EPA air quality category'), findsOneWidget);
    expect(find.text('101-150: Unhealthy for Groups'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final metric in ForecastMetric.values) {
    testWidgets('$metric plots tomorrow after midnight', (tester) async {
      final data = await weatherData();
      final now = DateTime.utc(2026, 12, 6, 20, 30); // 23:30 Minsk
      final Widget widget = switch (metric) {
        ForecastMetric.temperature => TemperatureChart(
            hourlyData: data.hourly,
            timezone: 'Europe/Minsk',
            isDay: false,
            condition: 'Snow',
            now: now),
        ForecastMetric.humidity => HumidityChart(
            hourlyData: data.hourly,
            timezone: 'Europe/Minsk',
            isDay: false,
            now: now),
        ForecastMetric.pressure => PressureChart(
            hourlyData: data.hourly,
            timezone: 'Europe/Minsk',
            isDay: false,
            now: now),
        ForecastMetric.wind => WindChart(
            hourlyData: data.hourly,
            timezone: 'Europe/Minsk',
            isDay: false,
            now: now),
        ForecastMetric.precipitation => PrecipitationChart(
            hourlyData: data.hourly,
            timezone: 'Europe/Minsk',
            isDay: false,
            now: now),
      };
      await tester.pumpWidget(testApp(Scaffold(body: widget)));
      final spots = tester
          .widget<LineChart>(find.byType(LineChart))
          .data
          .lineBarsData
          .single
          .spots;
      final expected = switch (metric) {
        ForecastMetric.temperature => [2.3, 10.0],
        ForecastMetric.humidity => [52.3, 60.0],
        ForecastMetric.pressure => [1016.3, 1015.0],
        ForecastMetric.wind => [12.3, 15.0],
        ForecastMetric.precipitation => [0.33, 0.2],
      };
      expect(spots.length, 6);
      expect(spots[0].y, closeTo(expected[0], 0.0001));
      expect(spots[1].y, closeTo(expected[1], 0.0001));
      expect(find.text('00:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
      'exhausted data displays an empty forecast instead of repeating today',
      (tester) async {
    final data = await weatherData();
    await tester.pumpWidget(testApp(Scaffold(
        body: WindChart(
            hourlyData: data.hourly,
            timezone: 'Europe/Minsk',
            isDay: false,
            now: DateTime.utc(2026, 12, 9)))));
    expect(find.text('No forecast data available'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
  });
  testWidgets('missing metric values are gaps and are never plotted as zero',
      (tester) async {
    final now = DateTime.utc(2026, 12, 6);
    final hours = List.generate(
        3,
        (i) => HourlyForecast(
            time: '',
            timestamp: now.add(Duration(hours: i)),
            temperature: 1,
            windSpeed: i == 1 ? null : 10,
            condition: 'Clear'));
    await tester.pumpWidget(testApp(Scaffold(
        body: WindChart(
            hourlyData: hours, timezone: 'UTC', isDay: false, now: now))));
    final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(chart.lineBarsData.single.spots[1], FlSpot.nullSpot);
    expect(chart.minY, greaterThanOrEqualTo(0));
  });
  testWidgets('a single future hour still plots without an invalid x range',
      (tester) async {
    final now = DateTime.utc(2026, 12, 6);
    await tester.pumpWidget(testApp(Scaffold(
        body: PrecipitationChart(hourlyData: [
      HourlyForecast(
          time: '',
          timestamp: now,
          temperature: 1,
          precipitation: 0,
          condition: 'Clear')
    ], timezone: 'UTC', isDay: false, now: now))));
    final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(chart.minY, 0);
    expect(chart.maxX, greaterThan(chart.minX));
    expect(tester.takeException(), isNull);
  });
  testWidgets('wind does not claim a yesterday comparison without history',
      (tester) async {
    await tester.pumpWidget(testApp(const WindDetailScreen(
        currentWindSpeed: 14,
        currentWindGusts: 23,
        currentWindDirection: 'NW',
        maxDailyWind: 14,
        isDay: false,
        timezone: 'Europe/Minsk')));
    expect(find.text('Daily Comparison'), findsNothing);
  });
  testWidgets('equal historical wind is reported as equal', (tester) async {
    await tester.pumpWidget(testApp(const WindDetailScreen(
        currentWindSpeed: 14,
        currentWindGusts: 23,
        currentWindDirection: 'NW',
        maxDailyWind: 14,
        yesterdayMaxWind: 14,
        isDay: false,
        timezone: 'Europe/Minsk')));
    expect(find.textContaining('the same as'), findsOneWidget);
  });
  testWidgets(
      'precipitation probability does not cast a formatted string to int',
      (tester) async {
    await tester.pumpWidget(testApp(const PrecipitationDetailScreen(
        precipitation: 1,
        description: 60,
        probability: 20,
        isDay: false,
        timezone: 'Europe/Minsk')));
    expect(find.text('Chance of rain today'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'polar sun card and detail render missing sunrise without crashing',
      (tester) async {
    narrow(tester);
    await tester.pumpWidget(testApp(const Scaffold(
        body: Center(
            child: SizedBox(
                width: 256,
                child: SunriseSunsetCard(
                    sunrise: null, sunset: null, condition: 'Clear'))))));
    expect(find.text('Unavailable'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(testApp(const SunriseSunsetDetailScreen(
        sunrise: null, sunset: null, isDay: false)));
    expect(find.text('Day Length'), findsNothing);
    expect(find.text('Civil Twilight'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
