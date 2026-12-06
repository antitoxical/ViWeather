import 'package:flutter/material.dart';
import '../models/weather_model.dart';
import 'forecast_chart.dart';

class TemperatureChart extends StatelessWidget {
  const TemperatureChart(
      {super.key,
      required this.hourlyData,
      required this.timezone,
      required this.isDay,
      required this.condition,
      this.now});

  final List<HourlyForecast> hourlyData;
  final String timezone;
  final bool isDay;
  final String condition;
  final DateTime? now;

  @override
  Widget build(BuildContext context) => ForecastChart(
        hourlyData: hourlyData,
        timezone: timezone,
        isDay: isDay,
        metric: ForecastMetric.temperature,
        condition: condition,
        now: now,
      );
}
