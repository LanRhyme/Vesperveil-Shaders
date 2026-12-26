// Return emission and opacity. The sky pass samples both stars and gas
// along the same refracted ray, with no extra background texture reads.
vec4 vvOutflow(inout vec3 dir, float time){
    const vec3 axis = vec3(0.0,0.42261826,-0.90630779);
    const float radius = 0.14868 * VV_WHITE_SIZE; // tan of the core's angular radius
    const float reach = 2.75;
    const float slope = radius * reach;
    float facing = dot(dir,axis);
    if(VV_WHITE_LIGHT == 0.0 || facing <= inversesqrt(1.0 + slope*slope)) return vec4(0.0);

    vec3 radial = dir - facing*axis;
    float sinAngle = length(radial);
    float r = sinAngle / (facing * radius);
    float strength = min(VV_WHITE_LIGHT,1.0);
    float white = (8.0 - 2.0*smoothstep(0.75,1.0,r)) * strength * VV_WHITE_LIGHT;
    // Keep the silhouette independent of time and skip the undefined tangent at the pole.
    const float inner = 0.976;
    if(r <= inner) return vec4(vec3(white),1.0);
    float core = 1.0 - smoothstep(inner,1.018,r);
    float x = max(r - 1.0,0.0);
    float fade = 1.0 - smoothstep(1.95,reach,r);

    // Respond three seconds after infall with a change in lens strength and radiance.
    float age = mod(time + 12.0,20.0);
    float pulse = smoothstep(0.0,0.85,age) * (1.0 - smoothstep(0.85,4.5,age)) * VV_PULSE;
    if(VV_WHITE_WARP > 0.0){
        vec3 outward = radial / sinAngle;
        const vec3 up = vec3(0.0,0.90630779,0.42261826);
        vec2 plane = vec2(outward.x,dot(outward,up));
        // Two counter-rotating fields, evaluated without a longitude seam.
        // Both periods divide the frame clock wrap at every speed preset.
        float t = time * VV_WHITE_SPEED;
        vec2 orbit = vec2(cos(t*0.69813170),sin(t*0.69813170));
        vec2 tide = vec2(cos(t*1.04719755),-sin(t*1.04719755));
        vec2 harmonic = vec2(plane.x*plane.x - plane.y*plane.y,2.0*plane.x*plane.y);
        float drift = dot(plane,orbit);
        float fold = dot(harmonic,tide);
        float warp = strength * fade * VV_WHITE_WARP;
        float response = VV_WHITE_SPEED > 0.0 ? 0.09*pulse : 0.0;
        // Narrow the lens while keeping the core and its light falloff unchanged.
        float offset = 1.22*x;
        float bend = warp * 1.20 * exp2(-offset * (2.1 + 1.65*offset)) *
                     (1.0 + 0.21*drift + 0.105*fold + response);

        // Move the mirrored band along the limb as well as across it.
        // Differential rotation peaks just outside the glare and fades to zero.
        float shear = dot(plane,vec2(-orbit.y,orbit.x));
        float twist = warp * x * exp2(-1.65*offset*offset) * (0.62 + 0.52*shear - 0.26*fold);
        vec3 azimuth = outward*cos(twist) + cross(axis,outward)*sin(twist);
        vec2 rotation = vec2(cos(bend),sin(bend));
        dir = axis*dot(rotation,vec2(facing,-sinAngle))
            + azimuth*dot(rotation,vec2(sinAngle,facing));
    }

    float haze = 0.79*exp2(-16.0*x) + 0.168*exp2(-5.75*x);
    vec3 light = vec3(0.89,0.96,1.0) * haze * (1.0 + 0.24*pulse) * VV_WHITE_LIGHT * fade;
    float extinction = 0.22 * strength * (1.0 - smoothstep(0.45,1.52,x));
    return vec4(mix(light,vec3(white),core),mix(extinction,1.0,core));
}
