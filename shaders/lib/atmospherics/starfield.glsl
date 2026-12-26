// A thin spherical slice through a hashed lattice. Each star fades to zero
// inside its cell, so there is no longitude seam or polar stretching.
vec3 vvStars(vec3 dir, float population, float time){
    vec3 p = dir * 192.0;
    vec3 cell = floor(p);
    vec3 h = fract(cell * vec3(0.1031, 0.1030, 0.0973));
    h += dot(h, h.yzx + 33.33);
    vec3 rnd = fract((h.xxy + h.yzz) * h.zyx);
    float prob = 0.021 * VV_DENSITY * population;
    float mask = prob > 0.0 ? smoothstep(1.0 - prob, 1.0, rnd.x) : 0.0;
    vec3 offset = p - cell - 0.5;
    float radius = min(0.49, (0.245 + 0.13 * rnd.z) * VV_SIZE);
    float spot = max(0.0, 1.0 - dot(offset, offset) / (radius * radius));
    float bright = rnd.z * rnd.z;
    float flash = 1.0 + 0.14 * VV_TWINKLE * bright * sin(time * (0.8 + rnd.y) + rnd.z * 69.0);
    vec3 tint = mix(vec3(1.0, 0.84, 0.67), vec3(0.64, 0.82, 1.0), rnd.y);
    return tint * (spot * spot * mask * (0.13 + 0.72 * bright) * flash * VV_STARS);
}

#if WORLD_ID == 1
    #include "/lib/atmospherics/blackHole.glsl"
    #ifdef VV_WHITE_HOLE
        #include "/lib/atmospherics/whiteHole.glsl"
    #endif
// Two bilinear slices through the repeating noise texture per volume lookup.
float vvGasNoise(vec3 p){
    vec3 f = fract(p);
    f = f*f*(3.0-2.0*f);
    vec3 cell = floor(p);
    vec2 uv = cell.xy + cell.z * vec2(37.0,17.0) + f.xy + 0.5;
    float lo = textureLod(noisetex, uv / 256.0, 0).y;
    float hi = textureLod(noisetex, (uv + vec2(37.0,17.0)) / 256.0, 0).y;
    return mix(lo,hi,f.z);
}

vec3 vvDeepSpace(vec3 dir, out float cluster){
    cluster = 1.0;
    #if VV_NEBULA > 0
        // Independent closed orbits for the diffuse envelope and the dust lanes.
        // Keep star directions fixed while the denser gas passes in front.
        float t = fragmentFrameTime * VV_DRIFT;
        vec3 slow = sin(t*vec3(0.06981317,0.05235988,0.10471976));
        vec3 eddy = sin(t*vec3(0.20943951,0.15707963,0.26179939));
        vec3 p = dir * 4.2 + cross(slow,dir)*0.18;
        float flow = vvGasNoise(p) - 0.5;
        float lat = dot(dir, vec3(0.48,0.86,-0.16)) + 0.24 * flow;
        float band = exp2(-abs(lat) * 5.9);
        vec3 q = dir.yzx * 13.02 + vec3(flow, -flow, flow) * 2.1;
        q += 0.36 * cross(eddy,dir.zxy) + slow.zxy * flow;
        float cloud = vvGasNoise(q);
        vec3 wisps = dir.xyz * 42.966 + vec3(-flow,flow,flow)*6.93 + cloud*1.45;
        wisps += (0.78+flow)*eddy.yzx - 0.42*slow;
        float detail = vvGasNoise(wisps);
        #if VV_NEBULA >= 2
            detail = mix(detail, vvGasNoise(wisps.zxy * 2.94 + detail * 1.6), 0.31);
        #endif
        float gas = 0.43 * cloud + 0.37 * detail + 0.20 * (flow + 0.5);
        float lane = lat + 0.17 * (cloud - 0.5) + 0.08 * (detail - 0.5);
        float dust = 1.0 - smoothstep(0.012, 0.10, abs(lane));
        float ridge = exp2(-abs(lane - 0.079) * 33.0);
        float knots = ridge * squared(gas) * (0.5 + detail);
        float glow = band * smoothstep(0.24,0.86,gas) * (1.0 - 0.92 * dust) + 0.25 * knots;
        cluster += VV_CLUSTER * glow * 4.2;
        #if VV_PALETTE == 1
            const vec3 base = vec3(0.013,0.061,0.18);
            const vec3 veil = vec3(0.056,0.19,0.31);
            const vec3 glint = vec3(0.37,0.62,0.74);
        #elif VV_PALETTE == 2
            const vec3 base = vec3(0.003,0.051,0.091);
            const vec3 veil = vec3(0.029,0.195,0.120);
            const vec3 glint = vec3(0.51,0.36,0.138);
        #else
            const vec3 base = vec3(0.009,0.050,0.184);
            const vec3 veil = vec3(0.006,0.224,0.212);
            const vec3 glint = vec3(0.65,0.300,0.047);
        #endif
        vec3 pigment = mix(base,veil,smoothstep(-0.29,0.32,flow));
        vec3 light = vec3(0.002,0.006,0.016) * band + pigment * glow
                   + glint * knots * smoothstep(0.28,0.66,gas)
                   + vec3(0.28,0.43,0.47) * squared(glow) * smoothstep(0.49,0.84,gas);
        float lum = dot(light, vec3(0.2126,0.7152,0.0722));
        return VV_NEB_LIGHT * max(vec3(0.0), mix(vec3(lum),light,VV_CHROMA));
    #else
        return vec3(0.0);
    #endif
}
#endif
