#include <flutter/runtime_effect.glsl>

uniform vec2 u_resolution;
uniform float u_time;
uniform float u_type; // 0=clearDay, 1=clearNight, 2=cloudy, 3=drizzle, 4=rain, 5=snow, 6=thunder, 7=fog

out vec4 fragColor;

// --- Utility Functions ---

float random(vec2 st) {
    return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

// ---------------- NOISE ----------------
float noise(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);

    float a = random(i);
    float b = random(i + vec2(1.0, 0.0));
    float c = random(i + vec2(0.0, 1.0));
    float d = random(i + vec2(1.0, 1.0));

    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(a, b, u.x) +
           (c - a) * u.y * (1.0 - u.x) +
           (d - b) * u.x * u.y;
}

// ------------- FBM (Cloud Look) -------------
float fbm(vec2 st) {
    float value = 0.0;
    float amplitude = 0.5;

    for (int i = 0; i < 5; i++) {
        value += amplitude * noise(st);
        st *= 2.0;
        amplitude *= 0.5;
    }

    return value;
}

// ------------- CROSS GLOW ---------------
float crossGlow(vec2 uv, vec2 center, float size, float intensity) {
    vec2 d = abs(uv - center);

    // Horizontal beam
    float h = intensity / (d.y * d.y * size + 0.0005);

    // Vertical beam
    float v = intensity / (d.x * d.x * size + 0.0005);

    return h * v;
}
// ------------- SOFT STAR ---------------
float glow(vec2 uv, vec2 center, float size, float intensity) {
    float d = length(uv - center);
    return intensity / (d * d * size + 0.0005);
}

// Draw a line segment
float segment(vec2 p, vec2 a, vec2 b, float r) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

// --- Effects ---

// ------------- RADIAL RAYS --------------
float sunRays(vec2 uv, vec2 sunPos) {

    vec2 diff = uv - sunPos;
    float angle = atan(diff.y, diff.x);
    float dist  = length(diff);

    // Create beam pattern using angle
    float rays = sin(angle * 40. + u_time * 0.6);

    rays = smoothstep(0.7, 1.0, rays);

    // Fade rays outward
    float fade = exp(-dist * 3.0);

    return rays * fade;
}

// ------------ SUN GLOW ------------------
float sunGlow(vec2 uv, vec2 sunPos) {
    float d = length(uv - sunPos);
    return 0.02 / (d * d + 0.009);
}

vec4 drawClearDay(vec2 uv) {

    // ---- Sky Gradient ----
    vec3 skyTop    = vec3(0.070,0.507,1.000);   // deep sky blue
    vec3 skyBottom = vec3(0.806,0.888,1.000);    // horizon glow
    
    vec3 color = mix(skyBottom, skyTop, uv.y);

    // ---- Sun position ----
    vec2 sunPos = vec2(0.460,-0.05);

    // ---- Sun glow ----
    float glow = sunGlow(uv, sunPos);

    // ---- Rays ----
    float rays = sunRays(uv, sunPos);

    // ---- Combine ----
    vec3 sunColor = vec3(1.0, 0.95, 0.8);

    color += sunColor * glow;
    color += sunColor * rays * 0.5;

    // Tone soften (for UI)
    color = pow(color, vec3(0.9));

    return vec4(color * 0.5, 1.0);
}

vec4 drawClearNight(vec2 uv) {
    // ----- Sky gradient -----
    vec3 col = mix(
        vec3(0.02, 0.03, 0.10),  // deep night
        vec3(0.05, 0.07, 0.20),  // upper sky
        uv.y
    );

    float t = u_time * 0.6;

    // ----- Small twinkling stars -----
    for(float i = 0.0; i < 40.0; i++) {
        vec2 p = vec2(
            random(vec2(i, 1.0)),
            random(vec2(1.0, i))
        );

        float twinkle = sin(t * (1.0 + i * 0.1)) * 0.5 + 0.5;

        float star = glow(uv, p, 1500.0, 0.002 * twinkle);

        col += vec3(1.0) * star;
    }

    // ----- Main glowing hero star -----
    vec2 mainStar = vec2(0.7, 0.75);

    float glow = glow(uv, mainStar, 800.0, 0.02);
    float cross = crossGlow(uv, mainStar, 12000.0, 0.003);

    col += vec3(1.0, 0.95, 0.8) * (glow + cross);

    // Soft tone mapping
    col = pow(col, vec3(0.8));

    return vec4(col, 1.0);
}

vec4 drawClouds(vec2 uv) {
    // Slow drifting motion
    vec2 movement = vec2(u_time * 0.05, 0.0);

    // Generate cloud density
    float clouds = fbm(uv * 3.0 + movement);

    // Smooth cloud shape
    clouds = smoothstep(0.4, 0.8, clouds);

    // Sky background (adjust per weather)
    vec3 skyColor = vec3(0.091,0.235,0.850); // daytime blue
    vec3 fogColor = vec3(0.970,0.968,0.935); // fog white

    // Blend clouds over sky
    vec3 color = (mix(skyColor, fogColor, clouds * 0.7) * 0.8);
    
    return vec4(color, 1.0);
}

vec4 drawRain(vec2 uv, float drops, float speed, float slant) {

    vec3 col = vec3(0.0);
    float alpha = 0.0;
    float t = u_time * speed;

    for(float i = 0.0; i < 200.0; i++) {

        if (i > drops) break;

        // Random horizontal position
        float x = random(vec2(i, 0.0));

        // Random drop length
        float len = 0.03 + random(vec2(i, 2.0)) * 0.07;

        // Random falling speed
        float dropSpeed = 0.5 + random(vec2(i, 3.0));

        // Random vertical start offset
        float yOffset = random(vec2(4.0, i));

        // Apply slant transform
        vec2 p = uv;
        //p.x -= p.y * slant;
        p.x -= p.y * slant + sin(u_time + x * 10.0) * 0.002;

        // Drop position
        float y = fract(p.y - t * dropSpeed + yOffset);

        // Horizontal thinness
        float dx = abs(p.x - x);

        float thickness = 0.002 + random(vec2(i, 5.0)) * 0.003;

        float line = smoothstep(thickness, 0.0, dx)
                   * smoothstep(len, 0.0, y);

        float intensity = 0.3 + random(vec2(i, 6.0)) * 0.4;

        col += vec3(0.6, 0.8, 1.0) * line * intensity;
        alpha += line * intensity;
    }

    return vec4(col, clamp(alpha, 0.0, 1.0));
}

vec4 drawSnow(vec2 uv) {
    uv.y = 1.0 - uv.y;
    vec3 col = vec3(0.0);
    float alpha = 0.0;
    float t = u_time * 0.3;
    
    for(float i=0.0; i<10.0; i++) {
        float x = random(vec2(i, 0.0));
        float yOffset = random(vec2(0.0, i));
        float sway = sin(t * 3.0 + i) * 0.05;
        
        vec2 p = vec2(
            fract(x + sway),
            fract(yOffset - t * (1.0 + x*0.5))
        );
        
        float size = 850.0 + random(vec2(i))*400.0;
        float g = glow(uv, p, size, 0.01);
        col += vec3(1.0) * g;
        alpha += g;
    }
    
    return vec4(col, min(1.0, alpha * 0.7));
}

vec4 drawThunderstorm(vec2 uv) {
    // Heavy rain
    vec4 base = drawRain(uv, 40.0, 1.5, 0.15);
    
    // Screen flash for lightning
    // Flashes randomly roughly every 2-4 seconds
    float flash = 0.0;
    float seed = floor(u_time * 2.0); // 2 intervals per second
    if (random(vec2(seed)) < 0.05) { // 5% chance per interval
        // Decay the flash within the interval
        float localT = fract(u_time * 2.0);
        flash = (1.0 - localT) * 0.6; 
        
        // Secondary flicker
        flash += sin(u_time * 50.0) * 0.2 * (1.0 - localT);
    }
    
    vec3 flashCol = vec3(0.8, 0.9, 1.0) * max(0.0, flash);
    
    return vec4(base.rgb + flashCol, min(1.0, base.a + flash));
}

vec4 drawFog(vec2 uv) {
    vec2 pos = vec2(uv.x * 2.0, uv.y * 5.0); // stretch horizontally
    pos.x -= u_time * 0.03;
    
    float f = fbm(pos);
    
    vec3 col = vec3(0.9, 0.95, 1.0);
    // Banded fog effect mostly on lower half
    float gradient = smoothstep(1.0, 0.0, uv.y);
    float alpha = smoothstep(0.4, 0.6, f) * 0.15 * gradient;
    
    return vec4(col * alpha, alpha);
}

void main() {
    // Standard 0.0 -> 1.0 coordinates for placement and layout
    vec2 uv = FlutterFragCoord().xy / u_resolution.xy;
    
    vec4 result;
    
    if (u_type < 0.5) result = drawClearDay(uv);           // 0
    else if (u_type < 1.5) result = drawClearNight(uv);    // 1
    else if (u_type < 2.5) result = drawClouds(uv);       // 2
    else if (u_type < 3.5) result = drawRain(uv, 15.0, 0.8, 0.15); // 3 (Drizzle)
    else if (u_type < 4.5) result = drawRain(uv, 50.0, 1.5, 0.1);  // 4 (Rain)
    else if (u_type < 5.5) result = drawSnow(uv);          // 5
    else if (u_type < 6.5) result = drawThunderstorm(uv);  // 6
    else result = drawFog(uv);                             // 7
    
    fragColor = result;
}
