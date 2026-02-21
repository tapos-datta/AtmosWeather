import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Animated weather background driven by a high-performance GLSL Fragment Shader.
///
/// Runs entirely on the GPU, leaving the UI thread completely free.
class WeatherBackground extends StatefulWidget {
  final int weatherId;
  final bool isDay;

  const WeatherBackground({
    super.key,
    required this.weatherId,
    required this.isDay,
  });

  @override
  State<WeatherBackground> createState() => _WeatherBackgroundState();
}

class _WeatherBackgroundState extends State<WeatherBackground>
    with SingleTickerProviderStateMixin {
  ui.FragmentProgram? _program;
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _loadShader();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(minutes: 5), // Arbitrary long duration
    )..repeat();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/weather.frag',
      );
      if (mounted) {
        setState(() {
          _program = program;
        });
      }
    } catch (e) {
      debugPrint('Error loading weather shader: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _WeatherType get _type => _WeatherType.from(widget.weatherId, widget.isDay);

  @override
  Widget build(BuildContext context) {
    if (_program == null) {
      return const SizedBox.expand(); // Empty while loading
    }

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ShaderPainter(
            shader: _program!.fragmentShader(),
            repaint: _controller,
            time: _controller,
            type: _type.shaderUniformValue,
          ),
          size: Size.infinite, // Will expand to fill Positioned.fill
        ),
      ),
    );
  }
}

// ─── Weather Type Classification ─────────────────────────────────────────

enum _WeatherType {
  clearDay(0.0),
  clearNight(1.0),
  cloudy(2.0),
  drizzle(3.0),
  rain(4.0),
  snow(5.0),
  thunderstorm(6.0),
  fog(7.0);

  final double shaderUniformValue;

  const _WeatherType(this.shaderUniformValue);

  static _WeatherType from(int id, bool isDay) {
    if (id >= 200 && id < 300) return thunderstorm;
    if (id >= 300 && id < 400) return drizzle;
    if (id >= 500 && id < 600) return rain;
    if (id >= 600 && id < 700) return snow;
    if (id >= 700 && id < 800) return fog;
    if (id == 800) return isDay ? clearDay : clearNight;
    return cloudy; // 801-804
  }
}

// ─── Shader Painter ──────────────────────────────────────────────────────

class _ShaderPainter extends CustomPainter {
  final ui.FragmentShader shader;
  final Animation<double> time;
  final double type;

  _ShaderPainter({
    required this.shader,
    required Listenable repaint,
    required this.time,
    required this.type,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Set uniforms

    // 1. u_resolution (vec2)
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);

    // 2. u_time (float)
    // Controller runs 0..1 over 5 minutes. Multiply to get usable seconds.
    // 5 minutes = 300 seconds.
    shader.setFloat(2, time.value * 300.0);

    // 3. u_type (float)
    shader.setFloat(3, type);

    final paint = Paint()..shader = shader;

    // Draw exactly one rectangle covering the screen using the shader
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _ShaderPainter old) {
    return old.type != type || old.shader != shader;
  }
}
