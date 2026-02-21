import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../models/weather_model.dart';
import '../widgets/weather_widgets.dart';
import '../widgets/weather_background.dart';

class WeatherDetailScreen extends StatelessWidget {
  final WeatherModel weather;

  const WeatherDetailScreen({super.key, required this.weather});

  @override
  Widget build(BuildContext context) {
    final gradientColors = WeatherGradients.getGradient(
      weather.weatherId,
      weather.isDay,
    );

    return Scaffold(
      backgroundColor: gradientColors.first,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradientColors,
          ),
        ),
        child: Stack(
          children: [
            // Animated weather background
            Positioned.fill(
              child: WeatherBackground(
                weatherId: weather.weatherId,
                isDay: weather.isDay,
              ),
            ),
            // Main content
            SafeArea(
              child: Column(
                children: [
                  _buildAppBar(context),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          _buildHeroSection()
                              .animate()
                              .fadeIn(duration: 500.ms)
                              .scale(
                                begin: const Offset(0.95, 0.95),
                                duration: 500.ms,
                                curve: Curves.easeOutBack,
                              ),
                          const SizedBox(height: 28),
                          _buildTemperatureSection()
                              .animate()
                              .fadeIn(duration: 400.ms, delay: 100.ms)
                              .slideY(
                                begin: 0.05,
                                duration: 400.ms,
                                delay: 100.ms,
                              ),
                          const SizedBox(height: 16),
                          _buildWindSection()
                              .animate()
                              .fadeIn(duration: 400.ms, delay: 200.ms)
                              .slideY(
                                begin: 0.05,
                                duration: 400.ms,
                                delay: 200.ms,
                              ),
                          const SizedBox(height: 16),
                          _buildAtmosphereSection()
                              .animate()
                              .fadeIn(duration: 400.ms, delay: 300.ms)
                              .slideY(
                                begin: 0.05,
                                duration: 400.ms,
                                delay: 300.ms,
                              ),
                          const SizedBox(height: 16),
                          _buildSunTimesSection()
                              .animate()
                              .fadeIn(duration: 400.ms, delay: 400.ms)
                              .slideY(
                                begin: 0.05,
                                duration: 400.ms,
                                delay: 400.ms,
                              ),
                          const SizedBox(height: 16),
                          _buildExtraInfoSection()
                              .animate()
                              .fadeIn(duration: 400.ms, delay: 500.ms)
                              .slideY(
                                begin: 0.05,
                                duration: 400.ms,
                                delay: 500.ms,
                              ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: Colors.white,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${weather.cityName}, ${weather.country}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${DateFormat('d MMM, HH:mm').format(weather.locationNow)}  ${weather.timezoneLabel}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    final description =
        weather.description[0].toUpperCase() + weather.description.substring(1);
    final conditionLabel = getWeatherConditionLabel(weather.weatherId);

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          // Left column: icon + condition badge
          Expanded(
            flex: 4,
            child: Column(
              children: [
                Image.network(
                  weather.iconUrl,
                  width: 90,
                  height: 90,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    getWeatherIcon(weather.weatherId, isDay: weather.isDay),
                    color: getWeatherIconColor(
                      weather.weatherId,
                      isDay: weather.isDay,
                    ),
                    size: 70,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    conditionLabel,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Right column: temp + description + high/low
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${weather.temp.round()}°C',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 52,
                    fontWeight: FontWeight.w200,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'H: ${weather.tempMax.round()}°  •  L: ${weather.tempMin.round()}°',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Feels like ${weather.feelsLike.round()}°C',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemperatureSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Temperature',
          icon: Icons.thermostat_rounded,
        ),
        const SizedBox(height: 10),
        GlassCard(
          child: Column(
            children: [
              _infoRow(
                Icons.thermostat_auto_rounded,
                Colors.orangeAccent,
                'Feels Like',
                '${weather.feelsLike.round()}°C',
                _getFeelsLikeContext(),
              ),
              _divider(),
              _infoRow(
                Icons.arrow_upward_rounded,
                Colors.redAccent,
                'High',
                '${weather.tempMax.round()}°C',
                null,
              ),
              _divider(),
              _infoRow(
                Icons.arrow_downward_rounded,
                Colors.lightBlueAccent,
                'Low',
                '${weather.tempMin.round()}°C',
                null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWindSection() {
    final windDir = getWindDirection(weather.windDeg);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Wind', icon: Icons.air_rounded),
        const SizedBox(height: 10),
        GlassCard(
          child: Column(
            children: [
              _infoRow(
                Icons.speed_rounded,
                Colors.tealAccent,
                'Speed',
                '${weather.windSpeed.toStringAsFixed(1)} m/s',
                _getWindSpeedContext(),
              ),
              _divider(),
              _infoRow(
                Icons.explore_rounded,
                Colors.blueAccent,
                'Direction',
                '$windDir (${weather.windDeg}°)',
                null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAtmosphereSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Atmosphere',
          icon: Icons.water_drop_rounded,
        ),
        const SizedBox(height: 10),
        GlassCard(
          child: Column(
            children: [
              _infoRow(
                Icons.water_drop_rounded,
                Colors.lightBlueAccent,
                'Humidity',
                '${weather.humidity}%',
                _getHumidityContext(),
              ),
              _divider(),
              _infoRow(
                Icons.compress_rounded,
                Colors.purpleAccent,
                'Pressure',
                '${weather.pressure} hPa',
                _getPressureContext(),
              ),
              _divider(),
              _infoRow(
                Icons.visibility_rounded,
                Colors.cyanAccent,
                'Visibility',
                '${(weather.visibility / 1000).toStringAsFixed(1)} km',
                null,
              ),
              _divider(),
              _infoRow(
                Icons.cloud_rounded,
                Colors.grey.shade400,
                'Cloud Cover',
                '${weather.clouds}%',
                null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSunTimesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Sun', icon: Icons.wb_sunny_rounded),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GlassCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.wb_twilight_rounded,
                        color: Colors.amber,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sunrise',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          DateFormat('HH:mm').format(weather.localSunrise),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.deepOrange.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.nightlight_round,
                        color: Colors.deepOrange,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sunset',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          DateFormat('HH:mm').format(weather.localSunset),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExtraInfoSection() {
    final daylightDuration = weather.sunset.difference(weather.sunrise);
    final hours = daylightDuration.inHours;
    final minutes = daylightDuration.inMinutes % 60;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Extra', icon: Icons.info_outline_rounded),
        const SizedBox(height: 10),
        GlassCard(
          child: Column(
            children: [
              _infoRow(
                Icons.wb_sunny_rounded,
                Colors.amberAccent,
                'Daylight',
                '${hours}h ${minutes}m',
                null,
              ),
              _divider(),
              _infoRow(
                Icons.pin_drop_rounded,
                Colors.greenAccent,
                'Coordinates',
                '${weather.lat.toStringAsFixed(2)}°, ${weather.lon.toStringAsFixed(2)}°',
                null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoRow(
    IconData icon,
    Color color,
    String label,
    String value,
    String? subtitle,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.35),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Divider(color: Colors.white.withValues(alpha: 0.08), height: 16);
  }

  // Context helpers
  String _getFeelsLikeContext() {
    final diff = weather.feelsLike - weather.temp;
    if (diff.abs() <= 1) return 'Similar to actual temperature';
    if (diff > 0) return 'Feels warmer due to humidity';
    return 'Feels cooler due to wind';
  }

  String _getWindSpeedContext() {
    if (weather.windSpeed < 1) return 'Calm';
    if (weather.windSpeed < 5) return 'Light breeze';
    if (weather.windSpeed < 11) return 'Moderate wind';
    if (weather.windSpeed < 17) return 'Strong wind';
    return 'Very strong wind';
  }

  String _getHumidityContext() {
    if (weather.humidity < 30) return 'Very dry';
    if (weather.humidity < 50) return 'Comfortable';
    if (weather.humidity < 70) return 'Moderate humidity';
    return 'High humidity';
  }

  String _getPressureContext() {
    if (weather.pressure < 1000) return 'Low pressure – possible rain';
    if (weather.pressure > 1020) return 'High pressure – fair weather';
    return 'Normal pressure';
  }
}
