#include <flutter/runtime_effect.glsl>

uniform vec2 u_resolution;
uniform float u_time;
uniform float u_type; // 0=clearDay, 1=clearNight, 2=cloudy, 3=drizzle, 4=rain, 5=snow, 6=thunder, 7=fog

out vec4 fragColor;

// --- Utility Functions ---

float random(vec2 st) {
    return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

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

// Fractional Brownian Motion for clouds/fog
float fbm(vec2 pos) {
    float v = 0.0;
    float a = 0.5;
    vec2 shift = vec2(100.0);
    mat2 rot = mat2(cos(0.5), sin(0.5), -sin(0.5), cos(0.5));
    for (int i = 0; i < 4; ++i) {
        v += a * noise(pos);
        pos = rot * pos * 2.0 + shift;
        a *= 0.5;
    }
    return v;
}

// Draw a soft glowing dot
float glow(vec2 p, vec2 center, float size, float intensity) {
    float d = length(p - center);
    return intensity / (d * d * size + 0.001);
}

// Draw a line segment
float segment(vec2 p, vec2 a, vec2 b, float r) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

// --- Effects ---

vec4 drawClearDay(vec2 uv) {
    vec3 col = vec3(0.0);
    float t = u_time * 0.2;
    
    // Sun rays / floating amber dust
    for(float i=0.0; i<15.0; i++) {
        float speed = 0.1 + random(vec2(i, 0.0)) * 0.1;
        vec2 p = vec2(
            fract(random(vec2(1.0, i)) + sin(t*speed)*0.1),
            fract(random(vec2(i, 2.0)) - t * speed * 0.5)
        );
        float size = 50.0 + random(vec2(i))*100.0;
        float g = glow(uv, p, size, 0.005);
        
        // Sway
        p.x += sin(t + i)*0.05;
        col += vec3(1.0, 0.8, 0.2) * g;
    }
    
    // Subtle heat haze noise
    float n = fbm(uv * 5.0 + t);
    col += vec3(1.0, 0.8, 0.4) * n * 0.03;

    return vec4(col, min(1.0, dot(col, vec3(0.333))));
}

vec4 drawClearNight(vec2 uv) {
    vec3 col = vec3(0.0);
    float t = u_time * 0.5;
    
    for(float i=0.0; i<40.0; i++) {
        vec2 p = vec2(random(vec2(i, 0.0)), random(vec2(0.0, i)) * 0.8);
        float twinkle = sin(t * (1.0 + random(vec2(i))) + i) * 0.5 + 0.5;
        float g = glow(uv, p, 1000.0, 0.002 * twinkle);
        
        // Cross points
        float cross = max(
            smoothstep(0.02, 0.0, length(uv.y - p.y) * length(uv.x - p.x) * 100.0),
            0.0
        );
        col += vec3(1.0) * (g + cross * 0.1 * twinkle);
    }

    return vec4(col, min(1.0, dot(col, vec3(0.333))));
}

vec4 drawClouds(vec2 uv) {
    vec2 pos = uv * 3.0;
    pos.x += u_time * 0.05; // horizontal drift
    
    float q = fbm(pos);
    float f = fbm(pos + q + u_time * 0.02);
    
    vec3 col = vec3(1.0); // White clouds
    float alpha = smoothstep(0.3, 0.7, f) * 0.15; // low opacity
    
    return vec4(col * alpha, alpha);
}

vec4 drawRain(vec2 uv, float drops, float speed, float slant) {
    vec3 col = vec3(0.0);
    float alpha = 0.0;
    float t = u_time * speed;
    
    for(float i=0.0; i<drops; i++) {
        float x = random(vec2(i, 0.0));
        float yOffset = random(vec2(0.0, i));
        
        // Falling motion with slant
        vec2 p = uv;
        p.x -= p.y * slant;
        
        float cellY = fract(p.y * 5.0 - t * (1.0 + x * 0.2) + yOffset);
        float cellX = fract(p.x * 15.0 - x); // density
        
        if (cellX < 0.01 && cellY < 0.2) {
            float lineAlpha = (0.2 - cellY) * 5.0 * 0.4;
            col += vec3(0.5, 0.8, 1.0) * lineAlpha;
            alpha += lineAlpha;
        }
    }
    
    return vec4(col, min(1.0, alpha));
}

vec4 drawSnow(vec2 uv) {
    vec3 col = vec3(0.0);
    float alpha = 0.0;
    float t = u_time * 0.3;
    
    for(float i=0.0; i<30.0; i++) {
        float x = random(vec2(i, 0.0));
        float yOffset = random(vec2(0.0, i));
        float sway = sin(t * 2.0 + i) * 0.05;
        
        vec2 p = vec2(
            fract(x + sway),
            fract(yOffset - t * (1.0 + x*0.5))
        );
        
        float size = 800.0 + random(vec2(i))*400.0;
        float g = glow(uv, p, size, 0.01);
        col += vec3(1.0) * g;
        alpha += g;
    }
    
    return vec4(col, min(1.0, alpha * 2.0));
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
    vec2 uv = FlutterFragCoord().xy / u_resolution;
    
    vec4 result;
    
    if (u_type < 0.5) result = drawClearDay(uv);           // 0
    else if (u_type < 1.5) result = drawClearNight(uv);    // 1
    else if (u_type < 2.5) result = drawClouds(uv);        // 2
    else if (u_type < 3.5) result = drawRain(uv, 15.0, 0.8, 0.05); // 3 (Drizzle)
    else if (u_type < 4.5) result = drawRain(uv, 25.0, 1.2, 0.1);  // 4 (Rain)
    else if (u_type < 5.5) result = drawSnow(uv);          // 5
    else if (u_type < 6.5) result = drawThunderstorm(uv);  // 6
    else result = drawFog(uv);                             // 7
    
    fragColor = result;
}
