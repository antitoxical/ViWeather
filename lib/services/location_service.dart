import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class LocationInfo {
  final String cityName;
  final String countryCode;
  final String countryName;
  final String fullAddress;

  LocationInfo({
    required this.cityName,
    required this.countryCode,
    required this.countryName,
    required this.fullAddress,
  });
}

class LocationService {
  Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Проверяем, включена ли служба геолокации
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Служба геолокации отключена');
    }

    // Проверяем разрешения
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Разрешение на геолокацию отклонено');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Разрешение на геолокацию отклонено навсегда');
    }

    // Получаем текущее местоположение
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
      timeLimit: const Duration(seconds: 15),
    );
  }

  Future<LocationInfo> getCityFromCoordinates(double lat, double lon,
      {bool translate = true}) async {
    try {
      final url = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon&addressdetails=1');
      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'ViWeather/1.0',
          if (translate) 'Accept-Language': 'en'
        },
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw Exception('Превышено время ожидания ответа от сервера');
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['address'];

        // Get city name
        String? cityName = address['city'] ??
            address['town'] ??
            address['village'] ??
            address['municipality'] ??
            address['county'];

        // Get country information
        String countryCode = address['country_code']?.toUpperCase() ?? '';
        String countryName = address['country'] ?? '';

        // Get full address for better context
        String fullAddress = data['display_name'] ?? '';

        if (cityName != null) {
          return LocationInfo(
            cityName: cityName,
            countryCode: countryCode,
            countryName: countryName,
            fullAddress: fullAddress,
          );
        }

        // If no city found, return coordinates with country info
        return LocationInfo(
          cityName:
              '${lat.abs().toStringAsFixed(2)}°${lat < 0 ? 'S' : 'N'}, ${lon.abs().toStringAsFixed(2)}°${lon < 0 ? 'W' : 'E'}',
          countryCode: countryCode,
          countryName: countryName,
          fullAddress: fullAddress,
        );
      } else {
        return LocationInfo(
          cityName:
              '${lat.abs().toStringAsFixed(2)}°${lat < 0 ? 'S' : 'N'}, ${lon.abs().toStringAsFixed(2)}°${lon < 0 ? 'W' : 'E'}',
          countryCode: '',
          countryName: '',
          fullAddress: '',
        );
      }
    } catch (e) {
      return LocationInfo(
        cityName:
            '${lat.abs().toStringAsFixed(2)}°${lat < 0 ? 'S' : 'N'}, ${lon.abs().toStringAsFixed(2)}°${lon < 0 ? 'W' : 'E'}',
        countryCode: '',
        countryName: '',
        fullAddress: '',
      );
    }
  }
}
