#version 120

#define OVERWORLD
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
uniform sampler2D texture;
uniform vec4 entityColor;
uniform int entityId;
varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying vec3 worldPos;
varying vec3 worldN;
varying float dist;

void main(){
    vec4 c = texture2D(texture, texcoord) * glcolor;
    if(c.a < 0.1) discard;
#if defined(OVERWORLD) && defined(MOB_SNOW)
    if(entityId != 10100 && entityColor.a < 0.01){
        // snow dusts upward-facing parts (backs, heads) of mobs that stand under open sky
        float top     = smoothstep(0.45, 0.92, worldN.y);
        float exposed = smoothstep(0.72, 0.96, lmcoord.y) * (1.0 - smoothstep(0.35, 0.90, lmcoord.x));
        vec2  cell    = floor(worldPos.xz * 6.0 + worldPos.y * 2.0);
        float n = hash12(cell);
        float m = top * exposed * smoothstep(1.0 - MOB_SNOW_AMOUNT * 0.7, 1.0, n);
        m *= 0.28;
        vec3 snow = vec3(0.93, 0.96, 1.0) * (0.88 + 0.12 * dot(c.rgb, vec3(0.299, 0.587, 0.114)));
        c.rgb = mix(c.rgb, snow, clamp(m, 0.0, 1.0));
    }
#endif
    c.rgb = mix(c.rgb, entityColor.rgb, entityColor.a);
    vec3 light = getLight(lmcoord);
    vec3 n = normalize(worldN);
    vec3 sunDir = normalize(sunPosition);
    float ndl = max(dot(n, sunDir), 0.0);
    float skyE = smoothstep(0.55, 0.95, lmcoord.y);
    float night = getNight();
    light *= 0.88 + 0.20 * ndl * skyE * (1.0 - night) + 0.06 * skyE * night;
    c.rgb *= light;
    c.rgb = applyFogMist(c.rgb, dist, worldPos.y);
    gl_FragData[0] = c;
}
