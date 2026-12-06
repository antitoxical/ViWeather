Map<String, dynamic> weatherFixture(
        {String name = 'Minsk',
        int? epa = 3,
        bool isDay = false,
        int days = 2}) =>
    {
      'location': {
        'name': name,
        'region': 'Minsk',
        'country': 'Belarus',
        'lat': 53.9,
        'lon': 27.56,
        'tz_id': 'Europe/Minsk'
      },
      'current': {
        'temp_c': -3.0,
        'is_day': isDay ? 1 : 0,
        'condition': {'text': 'Light snow'},
        'feelslike_c': -7.0,
        'vis_km': 8.0,
        'humidity': 84,
        'pressure_mb': 1014.0,
        'wind_kph': 14.0,
        'gust_kph': 23.0,
        'wind_dir': 'NW',
        'uv': 0.0,
        'dewpoint_c': -5.0,
        'cloud': 90,
        if (epa != null) 'air_quality': {'us-epa-index': epa},
      },
      'forecast': {
        'forecastday': List.generate(
            days,
            (d) => {
                  'date': '2026-12-0${d + 6}',
                  'day': {
                    'maxtemp_c': -1.0,
                    'mintemp_c': -6.0,
                    'condition': {'text': 'Light snow'},
                    'maxwind_kph': d == 0 ? 14.0 : 99.0,
                    'totalprecip_mm': 1.0,
                    'daily_chance_of_rain': 0,
                    'daily_chance_of_snow': 60
                  },
                  'astro': {
                    'sunrise': '09:11 AM',
                    'sunset': '04:48 PM',
                    'moon_illumination': '50',
                    'moon_phase': 'Full Moon'
                  },
                  'hour': List.generate(
                      24,
                      (h) => {
                            'time':
                                '2026-12-0${d + 6} ${h.toString().padLeft(2, '0')}:00',
                            'time_epoch': DateTime.utc(2026, 12, 6 + d, h - 3)
                                    .millisecondsSinceEpoch ~/
                                1000,
                            'temp_c': d * 10.0 + h / 10,
                            'condition': {'text': 'Light snow'},
                            'humidity': 50.0 + d * 10 + h / 10,
                            'pressure_mb': 1014.0 + d + h / 10,
                            'wind_kph': 10.0 + d * 5 + h / 10,
                            'precip_mm': (d + 1) * 0.1 + h * 0.01,
                          }),
                })
      },
    };
