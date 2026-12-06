import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:viweather1/services/location_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter.baseflow.com/geolocator');
  final binding = TestDefaultBinaryMessengerBinding.instance;
  tearDown(() =>
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

  test('disabled location fails without requesting permissions', () async {
    final calls = <String>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      return false;
    });
    await expectLater(LocationService().getCurrentLocation(), throwsException);
    expect(calls, ['isLocationServiceEnabled']);
  });
  test('permission denial is reported before asking for a GPS fix', () async {
    final calls = <String>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      return call.method == 'isLocationServiceEnabled' ? true : 0;
    });
    await expectLater(LocationService().getCurrentLocation(), throwsException);
    expect(calls,
        ['isLocationServiceEnabled', 'checkPermission', 'requestPermission']);
  });
  test('permanently denied permission is not requested again', () async {
    final calls = <String>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      return call.method == 'isLocationServiceEnabled' ? true : 1;
    });
    await expectLater(LocationService().getCurrentLocation(), throwsException);
    expect(calls, ['isLocationServiceEnabled', 'checkPermission']);
  });
  testWidgets(
      'a stalled GPS fix times out rather than leaving initial loading forever',
      (tester) async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      if (call.method == 'isLocationServiceEnabled') return true;
      if (call.method == 'checkPermission') return 2;
      return Completer<Object?>().future;
    });
    final result = expectLater(LocationService().getCurrentLocation(),
        throwsA(isA<TimeoutException>()));
    await tester.pump();
    await tester.pump(const Duration(seconds: 16));
    await result;
  });
  test(
      'reverse-geocode failure labels southern and western coordinates correctly',
      () async {
    await http.runWithClient(() async {
      final info =
          await LocationService().getCityFromCoordinates(-33.87, -151.21);
      expect(info.cityName, '33.87°S, 151.21°W');
    }, () => MockClient((_) async => http.Response('offline', 503)));
  });
  test(
      'city labels need only one reverse-geocode request, without a translator',
      () async {
    var count = 0;
    await http.runWithClient(() async {
      final info = await LocationService().getCityFromCoordinates(53.9, 27.56);
      expect(info.cityName, 'Minsk');
      expect(info.countryCode, 'BY');
    },
        () => MockClient((request) async {
              count++;
              expect(request.url.host, 'nominatim.openstreetmap.org');
              expect(request.headers['Accept-Language'], 'en');
              return http.Response(
                  jsonEncode({
                    'address': {
                      'city': 'Minsk',
                      'country': 'Belarus',
                      'country_code': 'by'
                    },
                    'display_name': 'Minsk, Belarus'
                  }),
                  200);
            }));
    expect(count, 1);
  });
}
