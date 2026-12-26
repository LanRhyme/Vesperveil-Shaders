#include "/lib/utility/gasNoise.glsl"

// Samples on two virtual shells. The nearer star layer moves farther across
// the portal as the eye translates. No block-local coordinates or pole seams.
float vvPortalStars(vec3 p){
    // Filter each layer with its own projected footprint, including parallax.
    float footprint = max(length(dFdx(p)),length(dFdy(p)));
    vec3 cell = floor(p);
    vec3 h = fract(cell * vec3(0.1031,0.1030,0.0973));
    h += dot(h,h.yzx + 33.33);
    vec2 rnd = fract((h.xx + h.yz) * h.zy);
    vec3 d = p - cell - 0.5;
    float r2 = 0.056 + 0.042*rnd.y;
    float filtered = min(0.24,r2 + 0.2*footprint*footprint);
    float spot = max(0.0,1.0 - dot(d,d)/filtered);
    return smoothstep(0.944,0.997,rnd.x) * spot*spot * (r2/filtered) *
           (1.0 - smoothstep(0.6,1.5,footprint));
}

vec3 vvEndPortal(vec3 ray, vec3 pos, float time){
    // Keep the opening dark and let the moving viewpoint reveal depth.
    float tint = 0.5 + 0.5*dot(ray,vec3(0.48,-0.64,0.60));
    vec3 background = mix(vec3(0.0010,0.0020,0.0065),vec3(0.0015,0.0072,0.012),tint);
    vec3 drift = sin(time*vec3(0.10471976,0.15707963,0.07853982));
    float nearStars = vvPortalStars(ray*84.0 + pos*0.90 + drift*0.24);
    float farStars = vvPortalStars(ray*148.0 + pos*0.25 - drift.zxy*0.10);
    if(VV_END_DUST > 0.0){
        // A narrow, broken dust lane behind the stars, continuous across faces.
        vec3 p = ray*6.4 + pos*0.0625 + drift*0.54;
        float gas = vvGasNoise(p) - 0.5;
        // Tilt the fine noise lattice away from the portal axes.
        const mat3 tilt = mat3(2.0,-2.0,1.0, 1.0,2.0,2.0, 2.0,1.0,-2.0) / 3.0;
        float grain = vvGasNoise(tilt*p*7.35 + gas*3.2 - drift.zxy*0.7) - 0.5;
        float lane = abs(dot(ray,vec3(0.83,0.31,0.46))) - 0.42 + 0.245*gas + 0.059*grain;
        float density = smoothstep(-0.28,0.39,gas + 0.66*grain);
        float veil = exp2(-abs(lane)*12.5);
        vec3 dust = mix(vec3(0.013,0.034,0.125),vec3(0.010,0.104,0.145),density);
        float knots = smoothstep(0.04,0.40,grain) * density * veil;
        farStars *= 1.0 + 3.0*veil*density*VV_END_DUST;
        background += VV_END_DUST * (dust * veil * (0.11 + 0.89*density)
                    + vec3(0.036,0.082,0.115)*knots*knots);
    }
    return background + vec3(0.44,1.03,1.12)*nearStars
                      + vec3(0.32,0.48,0.90)*farStars;
}
