import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:weather_icons/weather_icons.dart';
import '../models/forecast_model.dart';

/// A frosted-glass effect container with optional tap handler
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final double borderRadius;
  final VoidCallback? onTap;
  final Gradient? overlayGradient;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.width,
    this.height,
    this.borderRadius = 20,
    this.onTap,
    this.overlayGradient,
  });

  @override
  Widget build(BuildContext context) {
    Widget card = Container(
      width: width,
      height: height,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: overlayGradient,
        color: overlayGradient == null
            ? Colors.white.withValues(alpha: 0.1)
            : null,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: -5,
          ),
        ],
      ),
      child: child,
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: card);
    }
    return card;
  }
}

/// Section title widget for consistent headers
class SectionHeader extends StatelessWidget {
  final String title;
  final IconData? icon;

  const SectionHeader({super.key, required this.title, this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: Colors.white.withValues(alpha: 0.5), size: 18),
          const SizedBox(width: 6),
        ],
        Text(
          title,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

/// Weather info tile widget — horizontal layout with colored icon container
class WeatherInfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;

  const WeatherInfoTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? Colors.white70;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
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
        ),
      ],
    );
  }
}

/// Unified detail card containing a 2x2 grid of weather info items
class WeatherDetailsCard extends StatelessWidget {
  final List<WeatherInfoTile> items;

  const WeatherDetailsCard({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: items[0]),
              const SizedBox(width: 16),
              Expanded(child: items.length > 1 ? items[1] : const SizedBox()),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              color: Colors.white.withValues(alpha: 0.08),
              height: 1,
            ),
          ),
          Row(
            children: [
              Expanded(child: items.length > 2 ? items[2] : const SizedBox()),
              const SizedBox(width: 16),
              Expanded(child: items.length > 3 ? items[3] : const SizedBox()),
            ],
          ),
        ],
      ),
    );
  }
}

/// Forecast card for daily forecasts with temperature range bar
class ForecastCard extends StatelessWidget {
  final DailyForecast forecast;
  final bool isFirst;
  final double? globalMin;
  final double? globalMax;

  const ForecastCard({
    super.key,
    required this.forecast,
    this.isFirst = false,
    this.globalMin,
    this.globalMax,
  });

  @override
  Widget build(BuildContext context) {
    final dayName = isFirst
        ? 'Tomorrow'
        : DateFormat('EEE').format(forecast.date);

    return GlassCard(
      width: 90,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            dayName,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Image.network(
            forecast.iconUrl,
            width: 40,
            height: 40,
            errorBuilder: (context, error, stackTrace) => Icon(
              getWeatherIcon(forecast.weatherId),
              color: Colors.white54,
              size: 36,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${forecast.tempMax.round()}°',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          // Temperature range bar
          if (globalMin != null && globalMax != null)
            _buildTempRangeBar()
          else
            const SizedBox.shrink(),
          const SizedBox(height: 4),
          Text(
            '${forecast.tempMin.round()}°',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTempRangeBar() {
    final range = (globalMax! - globalMin!).clamp(1.0, double.infinity);
    final startFraction = ((forecast.tempMin - globalMin!) / range).clamp(
      0.0,
      1.0,
    );
    final endFraction = ((forecast.tempMax - globalMin!) / range).clamp(
      0.0,
      1.0,
    );

    return SizedBox(
      height: 4,
      width: 50,
      child: CustomPaint(
        painter: _TempRangeBarPainter(
          startFraction: startFraction,
          endFraction: endFraction,
        ),
      ),
    );
  }
}

class _TempRangeBarPainter extends CustomPainter {
  final double startFraction;
  final double endFraction;

  _TempRangeBarPainter({
    required this.startFraction,
    required this.endFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background track
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height;

    canvas.drawLine(
      Offset(size.height / 2, size.height / 2),
      Offset(size.width - size.height / 2, size.height / 2),
      bgPaint,
    );

    // Active range with gradient
    final startX = size.height / 2 + startFraction * (size.width - size.height);
    final endX = size.height / 2 + endFraction * (size.width - size.height);

    final gradient = LinearGradient(
      colors: [Colors.lightBlueAccent, Colors.amber],
    );

    final rangePaint = Paint()
      ..shader = gradient.createShader(
        Rect.fromLTRB(startX, 0, endX, size.height),
      )
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height;

    canvas.drawLine(
      Offset(startX, size.height / 2),
      Offset(endX, size.height / 2),
      rangePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TempRangeBarPainter oldDelegate) {
    return oldDelegate.startFraction != startFraction ||
        oldDelegate.endFraction != endFraction;
  }
}

/// Compact detail row for extra weather data
class WeatherDetailRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? subtitle;

  const WeatherDetailRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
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
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Maps weather condition IDs to gradient color pairs
class WeatherGradients {
  static List<Color> getGradient(int weatherId, bool isDay) {
    if (!isDay) {
      return [
        const Color(0xFF0D1B2A),
        const Color(0xFF1B2838),
        const Color(0xFF1A1A2E),
      ];
    }

    if (weatherId >= 200 && weatherId < 300) {
      // Thunderstorm
      return [
        const Color(0xFF1A1A2E),
        const Color(0xFF16213E),
        const Color(0xFF0F3460),
      ];
    } else if (weatherId >= 300 && weatherId < 600) {
      // Drizzle / Rain
      return [
        const Color(0xFF2C3E50),
        const Color(0xFF3498DB),
        const Color(0xFF2980B9),
      ];
    } else if (weatherId >= 600 && weatherId < 700) {
      // Snow
      return [
        const Color(0xFF83A4D4),
        const Color(0xFFB6FBFF),
        const Color(0xFFE8F0FE),
      ];
    } else if (weatherId >= 700 && weatherId < 800) {
      // Atmosphere (fog, mist, etc.)
      return [
        const Color(0xFF606C88),
        const Color(0xFF3F4C6B),
        const Color(0xFF485563),
      ];
    } else if (weatherId == 800) {
      // Clear sky
      return [
        const Color(0xFF4A90D9),
        const Color(0xFF67B8F0),
        const Color(0xFF89CFF0),
      ];
    } else {
      // Clouds
      return [
        const Color(0xFF516395),
        const Color(0xFF614385),
        const Color(0xFF7B68AE),
      ];
    }
  }
}

/// Maps weather condition IDs to weather icons from the weather_icons package
IconData getWeatherIcon(int weatherId, {bool isDay = true}) {
  // Thunderstorm (2xx)
  if (weatherId >= 200 && weatherId < 300) {
    if (weatherId == 211 || weatherId == 212 || weatherId == 221) {
      return WeatherIcons.thunderstorm;
    }
    return WeatherIcons.storm_showers;
  }
  // Drizzle (3xx)
  if (weatherId >= 300 && weatherId < 400) return WeatherIcons.sprinkle;
  // Rain (5xx)
  if (weatherId >= 500 && weatherId < 600) {
    if (weatherId == 500) return WeatherIcons.showers;
    if (weatherId == 501) return WeatherIcons.rain;
    if (weatherId >= 502) return WeatherIcons.rain_wind;
    return WeatherIcons.rain;
  }
  // Snow (6xx)
  if (weatherId >= 600 && weatherId < 700) {
    if (weatherId == 600) return WeatherIcons.snow;
    if (weatherId == 601 || weatherId == 602) return WeatherIcons.snow_wind;
    if (weatherId >= 611 && weatherId <= 616) return WeatherIcons.sleet;
    return WeatherIcons.snowflake_cold;
  }
  // Atmosphere (7xx)
  if (weatherId >= 700 && weatherId < 800) {
    if (weatherId == 701 || weatherId == 741) return WeatherIcons.fog;
    if (weatherId == 711) return WeatherIcons.smoke;
    if (weatherId == 721) return WeatherIcons.day_haze;
    if (weatherId == 731 || weatherId == 761) return WeatherIcons.dust;
    if (weatherId == 751) return WeatherIcons.sandstorm;
    if (weatherId == 771) return WeatherIcons.strong_wind;
    if (weatherId == 781) return WeatherIcons.tornado;
    return WeatherIcons.fog;
  }
  // Clear (800)
  if (weatherId == 800) {
    return isDay ? WeatherIcons.day_sunny : Icons.nightlight_round;
  }
  // Clouds (80x)
  if (weatherId == 801) {
    return isDay ? WeatherIcons.day_cloudy : Icons.nights_stay_rounded;
  }
  if (weatherId == 802) return WeatherIcons.cloud;
  if (weatherId == 803) return WeatherIcons.cloudy;
  if (weatherId == 804) return WeatherIcons.cloudy;

  return WeatherIcons.cloud;
}

/// Get a tint color for weather icons — night icons get warm amber, day gets white
Color getWeatherIconColor(int weatherId, {bool isDay = true}) {
  if (!isDay && weatherId == 800) return const Color(0xFFFFD54F); // amber
  if (!isDay && weatherId == 801) return const Color(0xFFFFE082); // light amber
  if (weatherId == 800 && isDay) return const Color(0xFFFFD740); // sunny gold
  return Colors.white;
}

/// Get a human-friendly weather condition category label
String getWeatherConditionLabel(int weatherId) {
  if (weatherId >= 200 && weatherId < 300) return 'Thunderstorm';
  if (weatherId >= 300 && weatherId < 400) return 'Drizzle';
  if (weatherId >= 500 && weatherId < 600) return 'Rain';
  if (weatherId >= 600 && weatherId < 700) return 'Snow';
  if (weatherId >= 700 && weatherId < 800) return 'Atmosphere';
  if (weatherId == 800) return 'Clear Sky';
  return 'Cloudy';
}

/// Get wind direction label from degrees
String getWindDirection(int degrees) {
  const directions = [
    'N',
    'NNE',
    'NE',
    'ENE',
    'E',
    'ESE',
    'SE',
    'SSE',
    'S',
    'SSW',
    'SW',
    'WSW',
    'W',
    'WNW',
    'NW',
    'NNW',
  ];
  final index = ((degrees / 22.5) + 0.5).floor() % 16;
  return directions[index];
}
