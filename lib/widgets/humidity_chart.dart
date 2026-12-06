import 'package:flutter/material.dart';
import '../models/weather_model.dart';
import 'forecast_chart.dart';

class HumidityChart extends StatelessWidget {
  const HumidityChart(
      {super.key,
      required this.hourlyData,
      required this.timezone,
      required this.isDay,
      this.now});

  final List<HourlyForecast> hourlyData;
  final String timezone;
  final bool isDay;
  final DateTime? now;

  @override
  Widget build(BuildContext context) => ForecastChart(
        hourlyData: hourlyData,
        timezone: timezone,
        isDay: isDay,
        metric: ForecastMetric.humidity,
        now: now,
      );
}
