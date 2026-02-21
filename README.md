<div align="center">
  <h1>AtmosWeather</h1>
  <p>A beautiful, modern weather application built with Flutter, featuring high-performance GPU-accelerated animated backgrounds using true GLSL Fragment Shaders.</p>
</div>

## Key Features

*   **GPU-Accelerated Weather Animations:** Uses a custom `FragmentProgram` (GLSL Shader) to render 8 distinct weather conditions (rain, snow, thunderstorms, clouds, fog, etc.) at a flawless 60/120fps with zero Dart CPU overhead.
*   **Modern Glassmorphism UI:** Features an elegant, frosted-glass interface that adapts dynamically to the current weather condition behind it.
*   **Timezone-Aware Forecasting:** Correctly handles 5-day daily and 3-hour hourly forecasts relative to the fetched city's exact local timezone, not the device's clock.
*   **Search & Geolocation:** Search for any city worldwide, or use device GPS to instantly pull local weather data.
*   **Secure API Handling:** API keys are injected at compile time via `dart-define`, keeping secrets out of version control.

## Tech Stack

*   **Framework:** Flutter (Dart)
*   **Shaders:** GLSL (Compiled via Impeller/Skia)
*   **Weather Data:** [OpenWeatherMap API](https://openweathermap.org/)
*   **Key Packages:**
    *   `http` (Network requests)
    *   `geolocator` & `geocoding` (GPS & Placemarks)
    *   `flutter_animate` (UI micro-interactions)
    *   `weather_icons` (Typography-based weather glyphs)

---

## Getting Started

To run this app locally, you need to provide your own OpenWeatherMap API key.

### 1. Get an API Key
1. Go to [OpenWeatherMap](https://openweathermap.org/) and create a free account.
2. Navigate to your profile and generate a new API key.

### 2. Configure the Project
To keep your API key secure, this project uses Dart environment variables. 

Create a file named `config.json` in the **root directory** of the project (next to `pubspec.yaml`):

```json
{
  "OWM_API_KEY": "paste_your_api_key_here"
}
```

*(Note: `config.json` is already included in `.gitignore` to prevent you from accidentally committing your secret key).*

### 3. Run the App
Because this project uses a native `.frag` shader, you must compile the app using the configuration file.

Run the following command in your terminal:

```bash
flutter run --dart-define-from-file=config.json
```

To build an APK or iOS App, apply the same flag to the build command:
```bash
flutter build apk --dart-define-from-file=config.json
```

## About the GLSL Shader

The animated background is not built using standard Flutter AnimatedBuilders or Canvas draw calls. Instead, it utilizes `dart:ui.FragmentProgram` to load `shaders/weather.frag`. 

This shader uses **Fractional Brownian Motion (FBM)**, **Procedural Noise**, and **Signed Distance Fields (SDFs)** to calculate millions of pixels mathematically in parallel directly on the device GPU. This yields incredibly complex, overlapping, glowing particle systems while leaving the main Flutter UI thread completely idle.
