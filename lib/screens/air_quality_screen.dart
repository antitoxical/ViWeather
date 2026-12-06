import '../models/weather_model.dart';
import '../theme/air_quality_colors.dart';
import 'package:flutter/material.dart';
import 'package:viweather1/theme/app_colors.dart';

class AirQualityDetailScreen extends StatelessWidget {
  final AirQualityCategory category;
  final bool isDay;

  const AirQualityDetailScreen({
    Key? key,
    required this.category,
    required this.isDay,
  }) : super(key: key);

  String _healthEffects() => const [
        'Air quality is satisfactory with little to no risk.',
        'Acceptable quality, but may affect sensitive individuals.',
        'Members of sensitive groups may experience health effects.',
        'Some members of the general public may experience effects.',
        'Health alert: risk of serious effects for everyone.',
        'Health warning of emergency conditions.',
      ][category.index];

  @override
  Widget build(BuildContext context) {
    final color = category.color;
    final aqiDescription = category.label;
    final healthEffects = _healthEffects();

    return Scaffold(
      backgroundColor:
          isDay ? AppColors.clearDayStart : AppColors.clearNightEnd,
      appBar: AppBar(
        title: const Text('Air Quality',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w300,
            )),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildMainCard(color, aqiDescription),
            const SizedBox(height: 16),
            _buildInfoCard(
                'Health Effects', healthEffects, Icons.health_and_safety),
            const SizedBox(height: 16),
            _buildAQIScaleCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildMainCard(Color color, String description) {
    return Container(
      decoration: BoxDecoration(
        color: isDay
            ? Colors.white.withOpacity(0.1)
            : Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            'Category ${category.epaIndex}',
            style: TextStyle(
              color: color,
              fontSize: 36,
              fontWeight: FontWeight.w200,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w300,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'US EPA air quality category',
            style: TextStyle(
              color: isDay ? AppColors.textSecondary : Colors.white70,
              fontSize: 16,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, String content, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: isDay
            ? Colors.white.withOpacity(0.1)
            : Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: isDay ? AppColors.textPrimary : Colors.white,
                size: 24,
              ),
              const SizedBox(width: 12),
              Flexible(
                  child: Text(
                title,
                style: TextStyle(
                  color: isDay ? AppColors.textPrimary : Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w300,
                ),
              )),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            content,
            style: TextStyle(
              color: isDay ? AppColors.textSecondary : Colors.white70,
              fontSize: 16,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAQIScaleCard() {
    return Container(
      decoration: BoxDecoration(
        color: isDay
            ? Colors.white.withOpacity(0.1)
            : Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.scale,
                color: isDay ? AppColors.textPrimary : Colors.white,
                size: 24,
              ),
              const SizedBox(width: 12),
              Flexible(
                  child: Text(
                'EPA Categories',
                style: TextStyle(
                  color: isDay ? AppColors.textPrimary : Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w300,
                ),
              )),
            ],
          ),
          const SizedBox(height: 16),
          ...AirQualityCategory.values.map(_buildAQIScaleItem),
        ],
      ),
    );
  }

  Widget _buildAQIScaleItem(AirQualityCategory value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: value.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              '${value.epaIndex}: ${value.label}',
              style: TextStyle(
                color: isDay ? AppColors.textPrimary : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
