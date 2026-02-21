import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';
import '../models/forecast_model.dart';

class WeatherService {
  // Replace with your own OpenWeatherMap API key
  // Get one free at: https://home.openweathermap.org/api_keys
  static const String _apiKey = String.fromEnvironment('OWM_API_KEY');
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5';
  static const String _geoUrl = 'https://api.openweathermap.org/geo/1.0';

  /// Fetch current weather by latitude and longitude
  Future<WeatherModel> getCurrentWeather(double lat, double lon) async {
    final url = Uri.parse(
      '$_baseUrl/weather?lat=$lat&lon=$lon&appid=$_apiKey&units=metric',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return WeatherModel.fromJson(json);
    } else if (response.statusCode == 401) {
      throw Exception(
        'Invalid API key. Please check your OpenWeatherMap API key.',
      );
    } else {
      throw Exception('Failed to load weather data (${response.statusCode})');
    }
  }

  /// Fetch 5-day / 3-hour forecast
  Future<List<ForecastItem>> getForecast(double lat, double lon) async {
    final url = Uri.parse(
      '$_baseUrl/forecast?lat=$lat&lon=$lon&appid=$_apiKey&units=metric',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final list = json['list'] as List;
      return list.map((item) => ForecastItem.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load forecast data (${response.statusCode})');
    }
  }

  /// Aggregate 3-hour forecasts into daily forecasts
  List<DailyForecast> aggregateDailyForecasts(
    List<ForecastItem> items, {
    int timezoneOffset = 0,
  }) {
    final Map<String, List<ForecastItem>> grouped = {};

    // Convert each forecast timestamp to the city's local time for grouping
    for (final item in items) {
      final cityLocal = item.dateTime.toUtc().add(
        Duration(seconds: timezoneOffset),
      );
      final key = '${cityLocal.year}-${cityLocal.month}-${cityLocal.day}';
      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(item);
    }

    // "Today" in the city's local timezone
    final nowUtc = DateTime.now().toUtc();
    final cityNow = nowUtc.add(Duration(seconds: timezoneOffset));
    final today = '${cityNow.year}-${cityNow.month}-${cityNow.day}';

    return grouped.entries.where((e) => e.key != today).take(5).map((entry) {
      final dayItems = entry.value;
      final minTemp = dayItems
          .map((e) => e.tempMin)
          .reduce((a, b) => a < b ? a : b);
      final maxTemp = dayItems
          .map((e) => e.tempMax)
          .reduce((a, b) => a > b ? a : b);
      // Use the midday icon, or first available
      final midday = dayItems.length > 3 ? dayItems[3] : dayItems[0];

      // Store the date as the city's local time
      final firstLocal = dayItems.first.dateTime.toUtc().add(
        Duration(seconds: timezoneOffset),
      );

      return DailyForecast(
        date: firstLocal,
        tempMin: minTemp,
        tempMax: maxTemp,
        icon: midday.icon,
        weatherId: midday.weatherId,
        description: midday.description,
      );
    }).toList();
  }

  /// Search cities by name using Geocoding API
  Future<List<CityResult>> searchCity(String query) async {
    if (query.trim().isEmpty) return [];

    final url = Uri.parse(
      '$_geoUrl/direct?q=${Uri.encodeComponent(query)}&limit=5&appid=$_apiKey',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List;
      return list.map((item) => CityResult.fromJson(item)).toList();
    } else {
      throw Exception('Failed to search cities');
    }
  }
}

class CityResult {
  final String name;
  final String country;
  final String? state;
  final double lat;
  final double lon;

  CityResult({
    required this.name,
    required this.country,
    this.state,
    required this.lat,
    required this.lon,
  });

  factory CityResult.fromJson(Map<String, dynamic> json) {
    return CityResult(
      name: json['name'] ?? '',
      country: json['country'] ?? '',
      state: json['state'],
      lat: (json['lat'] as num).toDouble(),
      lon: (json['lon'] as num).toDouble(),
    );
  }

  String get displayName {
    final parts = [name];
    if (state != null && state!.isNotEmpty) parts.add(state!);
    parts.add(country);
    return parts.join(', ');
  }
}
