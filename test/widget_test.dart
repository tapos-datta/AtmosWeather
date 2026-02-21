import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:weather_app/main.dart';

void main() {
  testWidgets('Weather app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const WeatherApp());

    // Verify loading state appears
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Fetching weather...'), findsOneWidget);
  });
}
