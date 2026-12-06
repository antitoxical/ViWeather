import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/weather_model.dart';
import '../utils/weather_time.dart';
import 'weather_card_base.dart';

enum ForecastMetric { temperature, humidity, pressure, wind, precipitation }

class ForecastChart extends StatelessWidget {
  const ForecastChart(
      {super.key,
      required this.hourlyData,
      required this.timezone,
      required this.isDay,
      required this.metric,
      this.condition,
      this.now});

  final List<HourlyForecast> hourlyData;
  final String timezone;
  final bool isDay;
  final ForecastMetric metric;
  final String? condition;
  final DateTime? now;

  double? _value(HourlyForecast hour) {
    final value = switch (metric) {
      ForecastMetric.temperature => hour.temperature,
      ForecastMetric.humidity => hour.humidity,
      ForecastMetric.pressure => hour.pressure,
      ForecastMetric.wind => hour.windSpeed,
      ForecastMetric.precipitation => hour.precipitation,
    };
    if (value == null || !value.isFinite) return null;
    if (metric == ForecastMetric.humidity && (value < 0 || value > 100))
      return null;
    if (metric != ForecastMetric.temperature && value < 0) return null;
    return value;
  }

  String get _title => switch (metric) {
        ForecastMetric.temperature => 'Temperature by Hour',
        ForecastMetric.humidity => 'Humidity by Hour',
        ForecastMetric.pressure => 'Pressure by Hour',
        ForecastMetric.wind => 'Wind by Hour',
        ForecastMetric.precipitation => 'Precipitation by Hour',
      };

  String get _unit => switch (metric) {
        ForecastMetric.temperature => '°',
        ForecastMetric.humidity => '%',
        ForecastMetric.pressure => ' mb',
        ForecastMetric.wind => ' km/h',
        ForecastMetric.precipitation => ' mm',
      };

  @override
  Widget build(BuildContext context) {
    final hours = WeatherTime.upcoming(hourlyData, timezone, now: now);
    final values =
        hours.map(_value).whereType<double>().where((v) => v.isFinite).toList();
    final color =
        metric == ForecastMetric.pressure ? Colors.orange : Colors.blue;
    Widget chart = const Center(
        child: Text('No forecast data available',
            style: TextStyle(color: Colors.white70)));
    if (values.isNotEmpty) {
      final low = values.reduce(math.min);
      final high = values.reduce(math.max);
      final padding = math.max(
          (high - low) / 5, metric == ForecastMetric.precipitation ? 0.1 : 1.0);
      final nonNegative = metric == ForecastMetric.humidity ||
          metric == ForecastMetric.wind ||
          metric == ForecastMetric.precipitation;
      final minY = nonNegative ? math.max(0.0, low - padding) : low - padding;
      final maxY = metric == ForecastMetric.humidity
          ? math.min(100.0, high + padding)
          : high + padding;
      final interval = (maxY - minY) / 4;
      chart = LineChart(LineChartData(
        minX: 0,
        maxX: math.max(1, hours.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
            show: true,
            horizontalInterval: interval,
            verticalInterval: 1,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1),
            getDrawingVerticalLine: (_) =>
                FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1)),
        titlesData: FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: 1,
                  getTitlesWidget: (value, _) {
                    final index = value.toInt();
                    if (value != index || index < 0 || index >= hours.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                            DateFormat('HH:mm').format(WeatherTime.inCity(
                                hours[index].timestamp, timezone)),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 10)));
                  })),
          leftTitles: AxisTitles(
              sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: metric == ForecastMetric.temperature ? 32 : 48,
                  interval: interval,
                  getTitlesWidget: (value, _) => Text(
                      '${value.toStringAsFixed(interval < 0.1 ? 2 : interval < 1 ? 1 : 0)}$_unit',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 10)))),
        ),
        borderData: FlBorderData(
            show: true,
            border: Border.all(color: Colors.grey.withOpacity(0.2))),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(hours.length, (index) {
              final value = _value(hours[index]);
              return value == null || !value.isFinite
                  ? FlSpot.nullSpot
                  : FlSpot(index.toDouble(), value);
            }),
            isCurved: true,
            color: color,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: true),
            belowBarData:
                BarAreaData(show: true, color: color.withOpacity(0.1)),
          )
        ],
      ));
    }
    final content =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_title,
          style: const TextStyle(
              color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Expanded(child: chart),
    ]);
    if (condition != null) {
      return SizedBox(
          height: 300,
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: WeatherCardBase(
                  condition: condition!, isDay: isDay, child: content)));
    }
    return Container(
        height: 200,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: isDay
                ? Colors.white.withOpacity(0.1)
                : Colors.black.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12)),
        child: content);
  }
}
