// Home page palette and differential rotation from LanRhyme's Web-Personal.
// Map the thin disk and its lensed images analytically instead of marching
// the website's volume at full game resolution.
vec3 vvBlackHole(vec2 uv, vec3 background, float time){
    vec2 p = mat2(0.998, 0.063, -0.063, 0.998) * uv;
    if(abs(p.x) > 0.76 || abs(p.y) > 0.44) return background;

    float r = length(p);
    const float horizon = 0.158;
    float edge = r - horizon;
    if(edge < -0.002) return vec3(0.0);

    float height = abs(p.y) / r;
    // The far side wraps over the shadow, the secondary image hugs its rim.
    float arc = p.y > 0.0 ? 0.075 : 0.009;
    float ring = horizon + 0.027 + arc * height;
    float width = 0.058 - 0.015 * height;
    float plane = (r - ring) / width;
    float dust = exp2(-plane * plane * 1.9);
    float diskRadius = length(vec2(p.x, p.y * 5.9));
    float disk = smoothstep(0.17,0.26,diskRadius) * (1.0 - smoothstep(0.28,0.64,diskRadius));
    float outer = 1.0 - smoothstep(0.08, 0.42, height);
    float weight = max(dust * (0.73 - 0.40 * height), disk * outer * 0.54) * smoothstep(0.0,0.05,VV_DISK);
    vec3 color = background;
    if(weight > 0.001){
        float u = mix(0.38 + plane * 0.37, (diskRadius - 0.17) * 1.82, outer);
        float d = clamp(u,0.0,1.0);
        // Two orbital speeds, blended by radius to avoid unbounded shear.
        float angle = atan(p.y, p.x) * 0.15915494;
        float tide = sin(12.566371*angle - time*0.78539816 + 6.0*d);
        vec2 flow = vec2(angle + 0.27*d + 0.012*tide, u*0.12 + 0.007*tide);
        vec2 hot = textureLod(noisetex, flow - vec2(time * 0.075,0.0), 0).yz;
        vec2 cool = textureLod(noisetex, flow - vec2(time * 0.022222222,0.0), 0).yz;
        vec2 grain = mix(hot, cool, d);
        float fine = textureLod(noisetex, flow * vec2(2.0, 1.8) + vec2(-time * 0.055,grain.y * 0.009), 0).y;
        float filaments = 0.61 + 0.48 * grain.y + 0.08 * grain.x + 0.13 * fine;
        #if VV_SPACE_QUALITY > 0
            // Integrate a shallow slab only on pixels occupied by the disk.
            #if VV_SPACE_QUALITY == 2
                const int layers = 6;
            #else
                const int layers = 3;
            #endif
            float transmittance = 1.0;
            for(int i = 0; i < layers; ++i){
                float z = (float(i) + 0.5) / float(layers) - 0.5;
                vec2 slice = flow + vec2(z * 0.032 - time * 0.025, z * 0.026 + grain.y * 0.01);
                float cloud = textureLod(noisetex, slice + vec2(0.17,0.42), 0).z;
                float density = smoothstep(0.15,0.88,cloud) * (1.0 - 3.5 * z * z);
                transmittance *= 1.0 - density * (1.8 / float(layers));
            }
            filaments *= 0.79 + 0.85 * (1.0 - transmittance);
        #endif
        filaments *= 0.57 + grain.y * 1.32 + 0.16*tide;
        float doppler = 1.0 - 0.45 * p.x / r;
        vec3 ivory = vec3(1.25,1.12,0.96);
        vec3 amber = vec3(0.92,0.44,0.145);
        vec3 copper = vec3(0.48,0.17,0.065);
        vec3 heat = mix(ivory, amber, smoothstep(0.025,0.49,d));
        heat = mix(heat, copper, smoothstep(0.50,1.0,d));
        color = background * (1.0 - weight * min(0.86, VV_DISK)) + heat * (weight * filaments * doppler * VV_DISK);
    }
    // A warm knot spirals inward over five seconds, then vanishes at
    // the shadow. The northern outflow uses the same twenty-second clock.
    float age = mod(time,20.0);
    if(age < 5.0 && VV_PULSE > 0.0){
        float t = age*0.2;
        float phi = t*(4.0+5.0*t);
        vec2 orbit = vec2(cos(phi),sin(phi));
        float alignment = max(0.0,dot(p/r,orbit));
        float dr = edge - 0.149*(1.0-t);
        float knot = exp2(-dr*dr*4100.0 - (1.0-alignment)*31.0);
        float behind = max(0.0,dot(p/r,vec2(orbit.y,-orbit.x)));
        knot += 0.38 * behind * exp2(-squared(dr-0.026)*3400.0 - (1.0-alignment)*3.4);
        float fade = smoothstep(0.0,0.16,t)*(1.0-smoothstep(0.88,1.0,t));
        color += vec3(1.0,0.53,0.21)*knot*fade*VV_PULSE*VV_DISK*3.4;
    }
    // A compressed secondary disk image just outside the shadow.
    float arcDist = edge - (0.010 + 0.012 * height);
    float echo = exp2(-abs(arcDist) * 158.0) * (0.24 + 0.76 * height);
    color *= 1.0 - 0.53 * exp2(-edge * 55.0);
    color += vec3(1.0,0.64,0.32) * (echo * VV_DISK * VV_LENS * (0.86 - 0.36 * p.x / r));
    // A narrow, low-opacity rim, independent of the disk brightness.
    float rim = VV_RIM * exp2(-abs(edge - 0.003) * 345.0);
    color = mix(color, vec3(1.14,1.0374,0.8892), rim);
    return color * smoothstep(-0.002,0.001,edge);
}
