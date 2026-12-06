import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:viweather1/services/location_service.dart';

class WeatherMap extends StatefulWidget {
  final double latitude;
  final double longitude;
  final Future<void> Function(double lat, double lon, LocationInfo locationInfo)
      onLocationSelected;
  final LocationService? locationService;

  const WeatherMap({
    Key? key,
    required this.latitude,
    required this.longitude,
    required this.onLocationSelected,
    this.locationService,
  }) : super(key: key);

  @override
  State<WeatherMap> createState() => _WeatherMapState();
}

class _WeatherMapState extends State<WeatherMap> {
  late final MapController _mapController;
  late final LocationService _locationService =
      widget.locationService ?? LocationService();
  LatLng? _selectedLocation;
  LocationInfo? _currentLocationInfo;
  bool _isLoading = false;
  double _currentZoom = 10.0;
  int _locationRequestId = 0;
  int _tapRequestId = 0;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedLocation = LatLng(widget.latitude, widget.longitude);
    _updateLocationInfo();
  }

  Future<void> _updateLocationInfo() async {
    final point = _selectedLocation;
    if (point == null) return;
    final requestId = ++_locationRequestId;
    final info = await _locationService.getCityFromCoordinates(
        point.latitude, point.longitude);
    if (!mounted || requestId != _locationRequestId) return;
    setState(() => _currentLocationInfo = info);
  }

  @override
  void didUpdateWidget(WeatherMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _selectedLocation = LatLng(widget.latitude, widget.longitude);
      _currentLocationInfo = null;
      if (_mapReady) _mapController.move(_selectedLocation!, _currentZoom);
      _updateLocationInfo();
    }
  }

  void _handleZoomIn() {
    final newZoom = _currentZoom + 1;
    if (newZoom <= 18) {
      // Максимальный зум для OpenStreetMap
      setState(() {
        _currentZoom = newZoom;
      });
      _mapController.move(_selectedLocation!, _currentZoom);
    }
  }

  void _handleZoomOut() {
    final newZoom = _currentZoom - 1;
    if (newZoom >= 3) {
      // Минимальный зум для комфортного просмотра
      setState(() {
        _currentZoom = newZoom;
      });
      _mapController.move(_selectedLocation!, _currentZoom);
    }
  }

  Future<void> _handleTap(LatLng location) async {
    final requestId = ++_tapRequestId;
    setState(() {
      _isLoading = true;
      _selectedLocation = location;
      _currentLocationInfo = null;
    });
    // Reverse geocoding is only a label; weather uses the exact selected point.
    unawaited(_updateLocationInfo());
    try {
      await widget.onLocationSelected(
          location.latitude,
          location.longitude,
          LocationInfo(
              cityName: '', countryCode: '', countryName: '', fullAddress: ''));
    } catch (_) {
      if (!mounted || requestId != _tapRequestId) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not load weather for this location.')),
      );
    } finally {
      if (mounted && requestId == _tapRequestId) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedLocation!,
                initialZoom: _currentZoom,
                onTap: (_, location) => _handleTap(location),
                onMapReady: () {
                  _mapReady = true;
                  _mapController.move(_selectedLocation!, _currentZoom);
                },
                interactionOptions:
                    const InteractionOptions(flags: InteractiveFlag.all),
                onPositionChanged: (position, _) {
                  _currentZoom = position.zoom ?? _currentZoom;
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.viweather1',
                ),
                MarkerLayer(
                  markers: [
                    if (_selectedLocation != null)
                      Marker(
                        point: _selectedLocation!,
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 5,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.location_on,
                            color: Colors.red,
                            size: 30,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Location info overlay
        if (_currentLocationInfo != null)
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '${_currentLocationInfo!.cityName}, ${_currentLocationInfo!.countryCode}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        // Кнопки масштабирования
        Positioned(
          right: 8,
          top: 8,
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.add, size: 20),
                      onPressed: _handleZoomIn,
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(),
                      color: Colors.black87,
                    ),
                    Container(
                      height: 1,
                      color: Colors.grey.withOpacity(0.3),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove, size: 20),
                      onPressed: _handleZoomOut,
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(),
                      color: Colors.black87,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_isLoading)
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.black.withOpacity(0.3),
            ),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
      ],
    );
  }
}
