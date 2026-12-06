class CurrentWeather {
  final String location;
  final String? region;
  final String? country;
  final double temperature;
  final double maxTemp;
  final double minTemp;
  final String condition;
  final String timezone;
  final bool isDay;

  CurrentWeather({
    required this.location,
    this.region,
    this.country,
    required this.temperature,
    required this.maxTemp,
    required this.minTemp,
    required this.condition,
    required this.timezone,
    this.isDay = true,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      location: json['location']['name'] ?? '',
      region: json['location']['region'],
      country: json['location']['country'],
      temperature: (json['current']['temp_c'] as num).toDouble(),
      maxTemp: (json['forecast']['forecastday'][0]['day']['maxtemp_c'] as num)
          .toDouble(),
      minTemp: (json['forecast']['forecastday'][0]['day']['mintemp_c'] as num)
          .toDouble(),
      condition: json['current']['condition']['text'] ?? '',
      timezone: json['location']['tz_id'] ?? '',
      isDay: json['current']['is_day'] == 1,
    );
  }
}

class HourlyForecast {
  final String time;
  final DateTime timestamp;
  final double temperature;
  final String condition;
  final double? humidity;
  final double? windSpeed;
  final double? precipitation;
  final double? pressure;
  final double? cloudCover;
  final double? feelsLike;
  final double? uvIndex;
  final String? windDirection;

  HourlyForecast({
    required this.time,
    required this.timestamp,
    required this.temperature,
    required this.condition,
    this.humidity,
    this.windSpeed,
    this.precipitation,
    this.pressure,
    this.cloudCover,
    this.feelsLike,
    this.uvIndex,
    this.windDirection,
  });

  factory HourlyForecast.fromJson(Map<String, dynamic> json) {
    return HourlyForecast(
      time: json['time'].split(' ')[1],
      timestamp: DateTime.fromMillisecondsSinceEpoch(
          (json['time_epoch'] as num).toInt() * 1000,
          isUtc: true),
      temperature: json['temp_c'].toDouble(),
      condition: json['condition']['text'],
      humidity: json['humidity']?.toDouble(),
      windSpeed: json['wind_kph']?.toDouble(),
      precipitation: json['precip_mm']?.toDouble(),
      pressure: json['pressure_mb']?.toDouble(),
      cloudCover: json['cloud']?.toDouble(),
      feelsLike: json['feelslike_c']?.toDouble(),
      uvIndex: json['uv']?.toDouble(),
      windDirection: json['wind_dir'],
    );
  }
}

class DailyForecast {
  final String day;
  final double maxTemp;
  final double minTemp;
  final String condition;

  DailyForecast({
    required this.day,
    required this.maxTemp,
    required this.minTemp,
    required this.condition,
  });
}

class CurrentWeatherDetails {
  final double temperature;
  final double feelsLikeTemperature;
  final double precipitation;
  final double visibility;
  final double humidity;
  final double pressure;
  final double windSpeed;
  final double windGusts;
  final String windDirection;
  final double uvIndex;
  final DateTime? sunrise;
  final DateTime? sunset;
  final double moonIllumination;
  final String moonPhase;
  final double dewPoint;
  final double cloudCover;
  final int chanceOfRain;
  final int chanceOfSnow;
  final double maxDailyWind;
  final double? yesterdayMaxWind;

  CurrentWeatherDetails({
    required this.temperature,
    required this.feelsLikeTemperature,
    required this.precipitation,
    required this.visibility,
    required this.humidity,
    required this.pressure,
    required this.windSpeed,
    required this.windGusts,
    required this.windDirection,
    required this.uvIndex,
    required this.sunrise,
    required this.sunset,
    required this.moonIllumination,
    required this.moonPhase,
    required this.dewPoint,
    required this.cloudCover,
    required this.chanceOfRain,
    required this.chanceOfSnow,
    required this.maxDailyWind,
    this.yesterdayMaxWind,
  });
}

enum AirQualityCategory {
  good('Good'),
  moderate('Moderate'),
  unhealthyForSensitiveGroups('Unhealthy for sensitive groups'),
  unhealthy('Unhealthy'),
  veryUnhealthy('Very unhealthy'),
  hazardous('Hazardous');

  const AirQualityCategory(this.label);
  final String label;
  int get epaIndex => index + 1;

  static AirQualityCategory? fromEpaIndex(Object? value) {
    final index = int.tryParse('$value');
    return index != null && index >= 1 && index <= values.length
        ? values[index - 1]
        : null;
  }
}

class CitySuggestion {
  final String name;
  final String region;
  final String country;
  final double latitude;
  final double longitude;

  const CitySuggestion(
      {required this.name,
      required this.region,
      required this.country,
      required this.latitude,
      required this.longitude});

  factory CitySuggestion.fromJson(Map<String, dynamic> json) => CitySuggestion(
        name: json['name'] as String,
        region: json['region'] as String? ?? '',
        country: json['country'] as String? ?? '',
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lon'] as num).toDouble(),
      );
}

class WeatherData {
  final CurrentWeather current;
  final Map<String, double> coordinates;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;
  final CurrentWeatherDetails details;
  final AirQualityCategory? airQuality;

  const WeatherData(
      {required this.current,
      required this.coordinates,
      required this.hourly,
      required this.daily,
      required this.details,
      required this.airQuality});
}
