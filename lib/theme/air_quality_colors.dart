import 'package:flutter/material.dart';
import '../models/weather_model.dart';

extension AirQualityColor on AirQualityCategory {
  Color get color => const [
        Color(0xFF4CAF50),
        Color(0xFFFFC107),
        Color(0xFFFF9800),
        Color(0xFFF44336),
        Color(0xFF9C27B0),
        Color(0xFF795548),
      ][index];
}
