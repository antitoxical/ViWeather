import '../models/weather_model.dart';
import '../theme/air_quality_colors.dart';
import 'package:flutter/material.dart';
import 'package:viweather1/theme/app_colors.dart';
import 'package:viweather1/widgets/weather_card_base.dart';
import 'package:viweather1/screens/air_quality_screen.dart';

class AirQualityCard extends StatelessWidget {
  final AirQualityCategory? category;
  final String description;
  final String condition;
  final bool isDay;
  final VoidCallback? onTap;

  const AirQualityCard({
    Key? key,
    this.category,
    required this.description,
    this.condition = 'Clear',
    this.isDay = true,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => _showAQIDetails(context),
      child: WeatherCardBase(
        condition: condition,
        isDay: isDay,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.air,
                  color: AppColors.iconColor,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Flexible(
                    child: Text(
                  'Air Quality',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                )),
              ],
            ),
            const SizedBox(height: 16),
            _buildAQIInfo(),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                description,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAQIInfo() {
    final value = category;
    if (value == null) {
      return const Text('No data available',
          style: TextStyle(color: AppColors.textPrimary));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value.label,
          style: TextStyle(
              color: value.color, fontSize: 18, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Text('US EPA category ${value.epaIndex} of 6',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
    ]);
  }

  void _showAQIDetails(BuildContext context) {
    if (category == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AirQualityDetailScreen(
          category: category!,
          isDay: isDay,
        ),
      ),
    );
  }
}
