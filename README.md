# ViWeather

Flutter weather app powered by WeatherAPI. Includes city search, location-based
weather, hourly and daily forecasts, air quality categories, and weather details.

## Run locally

Validated with Flutter 3.50.2 / Dart 3.14.2.

1. Install Flutter and run `flutter pub get`.
2. Copy `config/local.example.json` to `config/local.json`.
3. Set `WEATHER_API_KEY` in that local file to a **new** WeatherAPI key.
4. Run:

```sh
flutter run --dart-define-from-file=config/local.json
```

Use the same `--dart-define-from-file` option with `flutter build` commands.
The local configuration is ignored by git. Without a configured key, the app
shows a recoverable configuration error instead of sending unauthenticated calls.

A previous key was committed to this public repository. Revoke/rotate it in the
WeatherAPI account; removing it from current source does not revoke it or remove
it from git history. Do not reuse the published key.

Build-time configuration prevents accidental source-control exposure. A key
bundled in a mobile application can still be extracted. Production deployments
that need to keep a provider key secret should use a backend proxy with suitable
access controls and quotas.

## Checks

```sh
flutter analyze --no-fatal-infos
flutter test
```

Tests use synthetic API responses and fake location services. They do not need a
real API key or device location. Widget tests load Roboto from the Flutter SDK's
material-font cache, populated by the Flutter tool.

## Data behavior

- One forecast request loads the current weather and all forecast days atomically.
- Hourly graphs use dated UTC instants and the selected city's IANA time zone.
  They continue into tomorrow and do not recycle today's hours.
- Weather from GPS, map taps, and city suggestions is requested by coordinates.
- WeatherAPI's `us-epa-index` is a category from 1 to 6, not a numeric 0–500 AQI.
  Missing air-quality data stays unavailable.
- Yesterday's wind comparison is hidden unless actual historical data is supplied.
- Missing sunrise/sunset (for example during polar day/night) stays unavailable.
