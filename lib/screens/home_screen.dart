import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:viweather1/models/weather_model.dart';
import 'package:viweather1/services/weather_service.dart';
import 'package:viweather1/services/location_service.dart';
import 'package:viweather1/widgets/temperature_chart.dart';
import 'package:viweather1/widgets/weather_map.dart';
import 'package:viweather1/cards/air_quality_card.dart';
import 'package:viweather1/widgets/animated_weather_icon.dart';
import 'package:viweather1/widgets/animated_weather_background.dart';
import '../cards/humidity_card.dart';
import '../cards/moonphase_card.dart';
import '../cards/precipitation_card.dart';
import '../cards/pressure_card.dart';
import '../cards/sunrise_card.dart';
import '../cards/wind_card.dart';
import 'package:viweather1/cards/clothing_recommendation_card.dart';
import 'package:viweather1/widgets/weather_card_base.dart';

import '../theme/app_colors.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.weatherService, this.locationService});

  final WeatherService? weatherService;
  final LocationService? locationService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final WeatherService _weatherService =
      widget.weatherService ?? WeatherService();
  late final LocationService _locationService =
      widget.locationService ?? LocationService();
  bool _isLoading = true;
  String? _errorMessage;
  String? _searchError;
  int _weatherRequestId = 0;
  int _searchRequestId = 0;
  Timer? _searchDebounce;

  CurrentWeather? currentWeather;
  List<HourlyForecast>? hourlyForecast;
  List<DailyForecast>? dailyForecast;
  CurrentWeatherDetails? currentWeatherDetails;
  Map<String, double>? cityCoordinates;
  AirQualityCategory? airQuality;

  final TextEditingController _cityController = TextEditingController();
  List<CitySuggestion> _citySuggestions = [];
  bool _isSearching = false;
  bool _suppressSearch = false;

  void _setCityText(String text) {
    _suppressSearch = true;
    _cityController.text = text;
    _suppressSearch = false;
  }

  Future<void> _getCurrentLocation() async {
    final requestId = ++_weatherRequestId;
    try {
      final position = await _locationService.getCurrentLocation();
      if (!mounted || requestId != _weatherRequestId) return;
      await _fetchWeather(
          '${position.latitude},${position.longitude}', requestId);
    } catch (_) {
      if (!mounted || requestId != _weatherRequestId) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Location unavailable. Search for a city manually.';
      });
    }
  }

  Future<void> fetchWeatherDataByCoordinates(double lat, double lon) =>
      fetchWeatherData('$lat,$lon');

  Future<void> fetchWeatherData(String query) async {
    if (!mounted || query.trim().isEmpty) return;
    final requestId = ++_weatherRequestId;
    _searchRequestId++;
    _searchDebounce?.cancel();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _searchError = null;
      _citySuggestions = [];
      _isSearching = false;
    });
    await _fetchWeather(query, requestId);
  }

  Future<void> _fetchWeather(String query, int requestId) async {
    try {
      final data = await _weatherService.getAllWeatherData(query);
      if (!mounted || requestId != _weatherRequestId) return;
      setState(() {
        currentWeather = data.current;
        hourlyForecast = data.hourly;
        dailyForecast = data.daily;
        currentWeatherDetails = data.details;
        cityCoordinates = data.coordinates;
        airQuality = data.airQuality;
        _isLoading = false;
        _errorMessage = null;
        _setCityText(data.current.location);
      });
    } catch (error) {
      if (!mounted || requestId != _weatherRequestId) return;
      setState(() {
        _isLoading = false;
        _errorMessage = error is WeatherException
            ? error.message
            : 'Could not load weather. Please try again.';
      });
    }
  }

  void _onCityChanged() {
    if (_suppressSearch) return;
    _searchDebounce?.cancel();
    final requestId = ++_searchRequestId;
    final query = _cityController.text.trim();
    // Editing expresses a new location intent, even before Search is pressed.
    // A late GPS fix or old forecast must not replace the text being entered.
    _weatherRequestId++;
    setState(() {
      _isLoading = false;
      _errorMessage = null;
      _citySuggestions = [];
      _isSearching = query.isNotEmpty;
      _searchError = null;
    });
    if (query.isNotEmpty) {
      _searchDebounce = Timer(const Duration(milliseconds: 300),
          () => _searchCities(query, requestId));
    }
  }

  Future<void> _searchCities(String query, int requestId) async {
    try {
      final suggestions = await _weatherService.searchCities(query);
      if (!mounted || requestId != _searchRequestId) return;
      setState(() {
        _citySuggestions = suggestions;
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted || requestId != _searchRequestId) return;
      setState(() {
        _isSearching = false;
        _searchError =
            'City suggestions are unavailable. You can still search.';
      });
    }
  }

  Future<void> _handleMapLocationSelected(
          double lat, double lon, LocationInfo locationInfo) =>
      fetchWeatherDataByCoordinates(lat, lon);

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _cityController.addListener(_onCityChanged);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _cityController.removeListener(_onCityChanged);
    _cityController.dispose();
    super.dispose();
  }

  bool _isDayTime() => currentWeather?.isDay ?? true;

  @override
  Widget build(BuildContext context) {
    final isDay = _isDayTime();

    return Scaffold(
      body: Stack(
        children: [
          AnimatedWeatherBackground(
            weatherCondition: currentWeather?.condition ?? 'Clear',
            isDay: isDay,
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _cityController,
                              decoration: InputDecoration(
                                labelText: 'Enter city name',
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.15),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: Colors.white.withOpacity(0.2),
                                  ),
                                ),
                                labelStyle: TextStyle(color: Colors.white),
                                suffixIcon: _isSearching
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white),
                                        ),
                                      )
                                    : null,
                              ),
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              final city = _cityController.text.trim();
                              if (city.isNotEmpty) {
                                fetchWeatherData(city);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text('Please enter a city name')),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.2),
                            ),
                            child: Text('Search',
                                style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                      if (_citySuggestions.isNotEmpty)
                        Container(
                          margin: EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          constraints: const BoxConstraints(maxHeight: 160),
                          child: ListView.builder(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            itemCount: _citySuggestions.length,
                            itemBuilder: (context, index) {
                              final city = _citySuggestions[index];
                              return Material(
                                  type: MaterialType.transparency,
                                  child: ListTile(
                                    title: Text(
                                      city.name,
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    subtitle: Text(
                                      '${city.region}, ${city.country}',
                                      style: TextStyle(
                                          color: Colors.white.withOpacity(0.7)),
                                    ),
                                    onTap: () {
                                      _setCityText(city.name);
                                      FocusScope.of(context).unfocus();
                                      fetchWeatherDataByCoordinates(
                                          city.latitude, city.longitude);
                                    },
                                  ));
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                if (_searchError != null)
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(_searchError!,
                          style: const TextStyle(color: Colors.white))),
                if (_isLoading && currentWeather != null)
                  const LinearProgressIndicator(),
                if (_errorMessage != null && currentWeather != null)
                  Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(_errorMessage!,
                          style: const TextStyle(color: Colors.white))),
                Expanded(
                  child: _isLoading && currentWeather == null
                      ? const Center(child: CircularProgressIndicator())
                      : currentWeather == null
                          ? Center(
                              child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                  _errorMessage ??
                                      'Search for a city to see its weather.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white)),
                            ))
                          : SingleChildScrollView(
                              physics: AlwaysScrollableScrollPhysics(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (currentWeather != null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Center(
                                            child: Column(
                                              children: [
                                                Text(
                                                  currentWeather!.location,
                                                  style: TextStyle(
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontSize: 32,
                                                    fontWeight: FontWeight.w300,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                                if (currentWeather!.region !=
                                                        null &&
                                                    currentWeather!.country !=
                                                        null)
                                                  Text(
                                                    '${currentWeather!.region}, ${currentWeather!.country}',
                                                    style: TextStyle(
                                                      color: AppColors
                                                          .textSecondary,
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                    ),
                                                    textAlign: TextAlign.center,
                                                  ),
                                              ],
                                            ),
                                          ),
                                          Center(
                                            child: Text(
                                              '${currentWeather!.temperature.toStringAsFixed(0)}°',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 96,
                                                fontWeight: FontWeight.w200,
                                              ),
                                            ),
                                          ),
                                          Center(
                                            child: Text(
                                              currentWeather!.condition,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 24,
                                                fontWeight: FontWeight.w300,
                                              ),
                                            ),
                                          ),
                                          Center(
                                            child: Text(
                                              'H:${currentWeather!.maxTemp.toStringAsFixed(0)}° L:${currentWeather!.minTemp.toStringAsFixed(0)}°',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 20,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: 20),
                                          if (dailyForecast != null)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.all(16.0),
                                              child: Container(
                                                width: double.infinity,
                                                child: WeatherCardBase(
                                                  condition: currentWeather
                                                          ?.condition ??
                                                      'Clear',
                                                  isDay: isDay,
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'DAILY FORECAST',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 18,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                      ListView.builder(
                                                        shrinkWrap: true,
                                                        physics:
                                                            NeverScrollableScrollPhysics(),
                                                        itemCount:
                                                            dailyForecast!
                                                                .length,
                                                        itemBuilder:
                                                            (context, index) {
                                                          final forecast =
                                                              dailyForecast![
                                                                  index];
                                                          return Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                                    vertical:
                                                                        8.0),
                                                            child: Row(
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .spaceBetween,
                                                              children: [
                                                                Row(
                                                                  children: [
                                                                    AnimatedWeatherIcon(
                                                                      condition:
                                                                          forecast
                                                                              .condition,
                                                                      size: 24,
                                                                    ),
                                                                    SizedBox(
                                                                        width:
                                                                            8),
                                                                    Text(
                                                                      DateFormat
                                                                              .E()
                                                                          .format(
                                                                              DateTime.parse(forecast.day)),
                                                                      style:
                                                                          TextStyle(
                                                                        color: Colors
                                                                            .white,
                                                                        fontSize:
                                                                            18,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                                Text(
                                                                  '${forecast.maxTemp.toStringAsFixed(0)}°/${forecast.minTemp.toStringAsFixed(0)}°',
                                                                  style:
                                                                      TextStyle(
                                                                    color: Colors
                                                                        .white,
                                                                    fontSize:
                                                                        18,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (hourlyForecast != null &&
                                              hourlyForecast!.isNotEmpty)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 8.0),
                                              child: TemperatureChart(
                                                hourlyData: hourlyForecast!,
                                                timezone:
                                                    currentWeather!.timezone,
                                                isDay: isDay,
                                                condition:
                                                    currentWeather?.condition ??
                                                        'Clear',
                                              ),
                                            ),
                                          if (currentWeatherDetails != null)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.all(16.0),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'DETAILED INFORMATION',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 16),
                                                  if (cityCoordinates != null)
                                                    Container(
                                                      width: double.infinity,
                                                      margin:
                                                          const EdgeInsets.only(
                                                              bottom: 16),
                                                      child: AirQualityCard(
                                                        category: airQuality,
                                                        description:
                                                            'Current air quality in your region',
                                                        condition:
                                                            currentWeather!
                                                                .condition,
                                                        isDay: isDay,
                                                      ),
                                                    ),
                                                  Container(
                                                    width: double.infinity,
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16),
                                                    child: WindCard(
                                                      windSpeed:
                                                          currentWeatherDetails!
                                                              .windSpeed,
                                                      windGusts:
                                                          currentWeatherDetails!
                                                              .windGusts,
                                                      windDirection:
                                                          currentWeatherDetails!
                                                              .windDirection,
                                                      condition: currentWeather!
                                                          .condition,
                                                      maxDailyWind:
                                                          currentWeatherDetails!
                                                              .maxDailyWind,
                                                      yesterdayMaxWind:
                                                          currentWeatherDetails!
                                                              .yesterdayMaxWind,
                                                      isDay: isDay,
                                                      hourlyData:
                                                          hourlyForecast,
                                                      timezone: currentWeather!
                                                          .timezone,
                                                    ),
                                                  ),
                                                  Container(
                                                    width: double.infinity,
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16),
                                                    child: HumidityCard(
                                                      humidity:
                                                          currentWeatherDetails!
                                                              .humidity,
                                                      dewPoint:
                                                          currentWeatherDetails!
                                                              .dewPoint,
                                                      condition: currentWeather!
                                                          .condition,
                                                      isDay: isDay,
                                                      hourlyData:
                                                          hourlyForecast,
                                                      timezone: currentWeather!
                                                          .timezone,
                                                    ),
                                                  ),
                                                  Container(
                                                    width: double.infinity,
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16),
                                                    child: PressureCard(
                                                      pressure:
                                                          currentWeatherDetails!
                                                              .pressure,
                                                      condition: currentWeather!
                                                          .condition,
                                                      isDay: isDay,
                                                      hourlyData:
                                                          hourlyForecast,
                                                      timezone: currentWeather!
                                                          .timezone,
                                                    ),
                                                  ),
                                                  Container(
                                                    width: double.infinity,
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16),
                                                    child: SunriseSunsetCard(
                                                      sunrise:
                                                          currentWeatherDetails!
                                                              .sunrise,
                                                      sunset:
                                                          currentWeatherDetails!
                                                              .sunset,
                                                      condition: currentWeather!
                                                          .condition,
                                                      isDay: isDay,
                                                    ),
                                                  ),
                                                  Container(
                                                    width: double.infinity,
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16),
                                                    child: MoonPhaseCard(
                                                      moonIllumination:
                                                          currentWeatherDetails!
                                                              .moonIllumination,
                                                      moonPhase:
                                                          currentWeatherDetails!
                                                              .moonPhase,
                                                      condition: currentWeather!
                                                          .condition,
                                                      isDay: isDay,
                                                    ),
                                                  ),
                                                  Container(
                                                    width: double.infinity,
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16),
                                                    child: PrecipitationCard(
                                                      precipitation:
                                                          currentWeatherDetails!
                                                              .precipitation,
                                                      description:
                                                          currentWeatherDetails!
                                                              .chanceOfRain,
                                                      condition: currentWeather!
                                                          .condition,
                                                      isDay: isDay,
                                                      hourlyData:
                                                          hourlyForecast,
                                                      timezone: currentWeather!
                                                          .timezone,
                                                    ),
                                                  ),
                                                  Container(
                                                    width: double.infinity,
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16),
                                                    child:
                                                        ClothingRecommendationCard(
                                                      temperature:
                                                          currentWeather!
                                                              .temperature,
                                                      condition: currentWeather!
                                                          .condition,
                                                      isDay: isDay,
                                                    ),
                                                  ),
                                                  Container(
                                                    height: 200,
                                                    width: double.infinity,
                                                    margin:
                                                        const EdgeInsets.only(
                                                            bottom: 16),
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                      child: WeatherMap(
                                                        locationService:
                                                            _locationService,
                                                        latitude:
                                                            cityCoordinates![
                                                                'latitude']!,
                                                        longitude:
                                                            cityCoordinates![
                                                                'longitude']!,
                                                        onLocationSelected:
                                                            _handleMapLocationSelected,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
