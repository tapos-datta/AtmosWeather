import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../models/weather_model.dart';
import '../models/forecast_model.dart';
import '../services/weather_service.dart';
import '../widgets/weather_widgets.dart';
import '../widgets/weather_background.dart';
import 'search_screen.dart';
import 'weather_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final _weatherService = WeatherService();
  WeatherModel? _weather;
  List<DailyForecast> _dailyForecasts = [];
  List<ForecastItem> _hourlyForecasts = [];
  bool _isLoading = true;
  String? _error;

  // Default: London
  double _lat = 51.5074;
  double _lon = -0.1278;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final weather = await _weatherService.getCurrentWeather(_lat, _lon);
      final forecast = await _weatherService.getForecast(_lat, _lon);
      final daily = _weatherService.aggregateDailyForecasts(
        forecast,
        timezoneOffset: weather.timezoneOffset,
      );

      setState(() {
        _weather = weather;
        _hourlyForecasts = forecast.take(8).toList();
        _dailyForecasts = daily;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showSnackBar('Location permission denied');
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        _showSnackBar('Location permissions are permanently denied');
        return;
      }

      setState(() => _isLoading = true);

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );

      _lat = position.latitude;
      _lon = position.longitude;

      await _loadWeather();
    } catch (e) {
      _showSnackBar('Could not get your location');
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: Colors.white.withValues(alpha: 0.15),
      ),
    );
  }

  Future<void> _openSearch() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );

    if (result != null) {
      _lat = result['lat'] as double;
      _lon = result['lon'] as double;
      await _loadWeather();
    }
  }

  void _openDetail() {
    if (_weather == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WeatherDetailScreen(weather: _weather!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradientColors = _weather != null
        ? WeatherGradients.getGradient(_weather!.weatherId, _weather!.isDay)
        : [
            const Color(0xFF1A1A2E),
            const Color(0xFF16213E),
            const Color(0xFF0F3460),
          ];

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
            if (_weather != null)
              Positioned.fill(
                child: WeatherBackground(
                  weatherId: _weather!.weatherId,
                  isDay: _weather!.isDay,
                ),
              ),
            // Main content
            SafeArea(
              child: _isLoading
                  ? _buildLoadingState()
                  : _error != null
                  ? _buildErrorState()
                  : _buildWeatherContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Colors.white70, strokeWidth: 3),
          SizedBox(height: 20),
          Text(
            'Fetching weather...',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              color: Colors.white.withValues(alpha: 0.4),
              size: 80,
            ),
            const SizedBox(height: 20),
            Text(
              _error ?? 'Something went wrong',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadWeather,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _openSearch,
              icon: const Icon(Icons.search_rounded, size: 18),
              label: const Text('Search City'),
              style: TextButton.styleFrom(foregroundColor: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherContent() {
    final w = _weather!;

    // Compute global min/max for temperature range bars
    double? globalMin;
    double? globalMax;
    if (_dailyForecasts.isNotEmpty) {
      globalMin = _dailyForecasts
          .map((f) => f.tempMin)
          .reduce((a, b) => a < b ? a : b);
      globalMax = _dailyForecasts
          .map((f) => f.tempMax)
          .reduce((a, b) => a > b ? a : b);
    }

    return RefreshIndicator(
      onRefresh: _loadWeather,
      color: Colors.white,
      backgroundColor: Colors.white.withValues(alpha: 0.2),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildTopBar(w),
            ),
            const SizedBox(height: 10),

            // Main temperature — tap to open detail page
            Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: _openDetail,
                    child: _buildMainTemp(w),
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms)
                .scale(
                  begin: const Offset(0.9, 0.9),
                  duration: 600.ms,
                  curve: Curves.easeOutBack,
                ),

            const SizedBox(height: 28),

            // Weather details unified card
            Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildDetailsCard(w),
                )
                .animate()
                .fadeIn(duration: 500.ms, delay: 200.ms)
                .slideY(begin: 0.1, duration: 500.ms, delay: 200.ms),

            const SizedBox(height: 24),

            // Hourly forecast — full width scroll
            _buildHourlySection()
                .animate()
                .fadeIn(duration: 500.ms, delay: 300.ms)
                .slideY(begin: 0.1, duration: 500.ms, delay: 300.ms),

            const SizedBox(height: 24),

            // Daily forecast — full width scroll
            _buildDailySection(globalMin, globalMax)
                .animate()
                .fadeIn(duration: 500.ms, delay: 400.ms)
                .slideY(begin: 0.1, duration: 500.ms, delay: 400.ms),

            const SizedBox(height: 24),

            // Sunrise/Sunset
            Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildSunriseSunset(w),
                )
                .animate()
                .fadeIn(duration: 500.ms, delay: 500.ms)
                .slideY(begin: 0.1, duration: 500.ms, delay: 500.ms),

            const SizedBox(height: 16),

            // Extra row: Visibility + Cloud Cover
            Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildExtraRow(w),
                )
                .animate()
                .fadeIn(duration: 500.ms, delay: 600.ms)
                .slideY(begin: 0.1, duration: 500.ms, delay: 600.ms),

            const SizedBox(height: 16),

            // Last updated
            _buildLastUpdated().animate().fadeIn(
              duration: 400.ms,
              delay: 700.ms,
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(WeatherModel w) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Location button
          IconButton(
            onPressed: _getCurrentLocation,
            icon: const Icon(Icons.my_location_rounded),
            color: Colors.white,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          // City name
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      color: Colors.white70,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${w.cityName}, ${w.country}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${DateFormat('EEEE, d MMM yyyy').format(w.locationNow)}  •  ${w.timezoneLabel}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          // Search button — prominent search icon
          IconButton(
            onPressed: _openSearch,
            icon: const Icon(Icons.search_rounded, size: 26),
            color: Colors.white,
            tooltip: 'Search city',
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              padding: const EdgeInsets.all(10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainTemp(WeatherModel w) {
    return Column(
      children: [
        // Weather icon from API
        Image.network(
          w.iconUrl,
          width: 120,
          height: 120,
          errorBuilder: (context, error, stackTrace) => Icon(
            getWeatherIcon(w.weatherId, isDay: w.isDay),
            color: getWeatherIconColor(w.weatherId, isDay: w.isDay),
            size: 80,
          ),
        ),
        // Temperature
        Text(
          '${w.temp.round()}°',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 84,
            fontWeight: FontWeight.w200,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        // Description — with hint to tap for details
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              w.description[0].toUpperCase() + w.description.substring(1),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white.withValues(alpha: 0.4),
              size: 14,
            ),
          ],
        ),
        const SizedBox(height: 6),
        // High / Low
        Text(
          'H: ${w.tempMax.round()}°  L: ${w.tempMin.round()}°',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsCard(WeatherModel w) {
    return WeatherDetailsCard(
      items: [
        WeatherInfoTile(
          icon: Icons.thermostat_rounded,
          label: 'FEELS LIKE',
          value: '${w.feelsLike.round()}°C',
          iconColor: Colors.orangeAccent,
        ),
        WeatherInfoTile(
          icon: Icons.water_drop_rounded,
          label: 'HUMIDITY',
          value: '${w.humidity}%',
          iconColor: Colors.lightBlueAccent,
        ),
        WeatherInfoTile(
          icon: Icons.air_rounded,
          label: 'WIND',
          value: '${w.windSpeed.toStringAsFixed(1)} m/s',
          iconColor: Colors.tealAccent,
        ),
        WeatherInfoTile(
          icon: Icons.compress_rounded,
          label: 'PRESSURE',
          value: '${w.pressure} hPa',
          iconColor: Colors.purpleAccent,
        ),
      ],
    );
  }

  Widget _buildHourlySection() {
    if (_hourlyForecasts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: SectionHeader(
            title: 'Hourly Forecast',
            icon: Icons.schedule_rounded,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _hourlyForecasts.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = _hourlyForecasts[index];
              final localTime = _weather!.toLocalTime(item.dateTime.toUtc());
              final timeLabel = index == 0
                  ? 'Now'
                  : DateFormat('HH:mm').format(localTime);
              return GlassCard(
                width: 75,
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 8,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      timeLabel,
                      style: TextStyle(
                        color: index == 0
                            ? Colors.lightBlueAccent
                            : Colors.white.withValues(alpha: 0.6),
                        fontSize: 13,
                        fontWeight: index == 0
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Image.network(
                      item.iconUrl,
                      width: 36,
                      height: 36,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        getWeatherIcon(item.weatherId),
                        color: Colors.white54,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${item.temp.round()}°',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDailySection(double? globalMin, double? globalMax) {
    if (_dailyForecasts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: SectionHeader(
            title: '5-Day Forecast',
            icon: Icons.calendar_today_rounded,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 170,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _dailyForecasts.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              return ForecastCard(
                forecast: _dailyForecasts[index],
                isFirst: index == 0,
                globalMin: globalMin,
                globalMax: globalMax,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSunriseSunset(WeatherModel w) {
    return Row(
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
                      DateFormat('HH:mm').format(w.localSunrise),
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
                      DateFormat('HH:mm').format(w.localSunset),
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
    );
  }

  Widget _buildExtraRow(WeatherModel w) {
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.visibility_rounded,
                    color: Colors.cyanAccent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Visibility',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${(w.visibility / 1000).toStringAsFixed(1)} km',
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
                    color: Colors.grey.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.cloud_rounded,
                    color: Colors.grey.shade400,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clouds',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${w.clouds}%',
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
    );
  }

  Widget _buildLastUpdated() {
    return Center(
      child: Text(
        'Updated ${DateFormat('HH:mm').format(_weather?.locationNow ?? DateTime.now())} (${_weather?.timezoneLabel ?? 'local'})',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.3),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
