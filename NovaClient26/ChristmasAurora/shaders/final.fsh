#version 120
#extension GL_ARB_shader_texture_lod : enable
#include "/lib/settings.glsl"

#ifdef BLOOM
const bool colortex0MipmapEnabled = true;
#if BLOOM_QUALITY == 1
  #define BLOOM_LODS 3
#else
  #define BLOOM_LODS 5
#endif
#endif

uniform sampler2D colortex0;
uniform float viewWidth;
uniform float viewHeight;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform ivec2 eyeBrightnessSmooth;
varying vec2 texcoord;

float hash(vec2 p){
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

#ifdef BLOOM
vec3 bloomSample(vec2 uv, float lod){
    return texture2DLod(colortex0, clamp(uv, vec2(0.001), vec2(0.999)), lod).rgb;
}

vec3 getBloom(vec2 uv){
    vec3 sum = vec3(0.0);
    float total = 0.0;
    vec2 px = 1.0 / vec2(viewWidth, viewHeight);
    for(int i = 0; i < BLOOM_LODS; i++){
        float lod = float(i) + 2.0;
        float w = 1.0 / (1.0 + 0.45 * float(i));
        vec2 t = px * exp2(lod);
        vec3 s = bloomSample(uv, lod);
#if BLOOM_QUALITY > 1
        s = s * 0.4
          + bloomSample(uv + vec2( t.x, 0.0), lod) * 0.15
          + bloomSample(uv + vec2(-t.x, 0.0), lod) * 0.15
          + bloomSample(uv + vec2(0.0,  t.y), lod) * 0.15
          + bloomSample(uv + vec2(0.0, -t.y), lod) * 0.15;
#endif
        float luma = dot(s, vec3(0.2126, 0.7152, 0.0722));
        vec3 bright = max(s - 0.78, 0.0) / max(1.0 - 0.78 + luma * 0.35, 0.001);
        sum += bright * w;
        total += w;
    }
    vec3 bloom = sum / max(total, 0.001);
    vec3 haze = max(bloomSample(uv, 5.0) - 0.85, 0.0) * 0.08;
    return (bloom + haze) * BLOOM_INTENSITY * 0.85;
}
#endif

#if SNOW_FLAKES > 0
float flakeLayer(vec2 uv, float scale, float speed, float seed){
    uv.x *= viewWidth / viewHeight;
    uv *= scale;
    uv.y += frameTimeCounter * speed;
    uv.x += sin(frameTimeCounter * 0.35 + uv.y * 0.5 + seed) * 0.2;
    vec2 cell = floor(uv + seed * 17.0);
    vec2 f = fract(uv) - 0.5;
    float h = hash(cell);
    vec2 off = (vec2(h, hash(cell + 1.7)) - 0.5) * 0.45;
    float r = 0.03 + 0.035 * h;
    float keep = step(0.62, hash(cell + 4.2));
    float d = length(f - off);
    return keep * (1.0 - smoothstep(r * 0.2, r, d)) * smoothstep(0.0, 0.02, r - d * 0.5);
}
#endif

void main(){
    vec3 c = texture2D(colortex0, texcoord).rgb;

#ifdef BLOOM
    c += getBloom(texcoord);
#endif
    c = c / (1.0 + max(c.r, max(c.g, c.b)) * 0.08);

#ifdef COLOR_GRADE
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    c = mix(vec3(l), c, 1.08);
    c *= mix(vec3(0.97, 1.0, 1.05), vec3(1.05, 1.0, 0.95), smoothstep(0.2, 0.9, l));
#endif

    if(FROST_VIGNETTE > 0.0){
    vec2 q = (texcoord - 0.5) * vec2(viewWidth / viewHeight, 1.0);
    float v = smoothstep(0.45, 1.0, length(q));
    c = mix(c, vec3(0.80, 0.90, 1.0), v * float(FROST_VIGNETTE) * 0.25);
    }

#if SNOW_FLAKES > 0
    float expo = smoothstep(0.45, 0.95, float(eyeBrightnessSmooth.y) / 240.0);
    float fl = 0.0;
    for(int i = 0; i < SNOW_FLAKES; i++){
        float fi = float(i);
        fl += flakeLayer(texcoord, 12.0 + fi * 8.0, 0.18 + fi * 0.12, fi * 3.3) * (0.55 - fi * 0.08);
    }
    fl = clamp(fl, 0.0, 1.0);
    c = mix(c, vec3(0.95, 0.97, 1.0), fl * expo * (0.18 + 0.22 * rainStrength));
#endif

    gl_FragData[0] = vec4(c, 1.0);
}
