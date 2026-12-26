// Return emission and opacity. The sky pass samples both stars and gas
// along the same refracted ray, with no extra background texture reads.
vec4 vvOutflow(inout vec3 dir, float time){
    const vec3 axis = vec3(0.0,0.42261826,-0.90630779);
    const float radius = 0.14868 * VV_WHITE_SIZE; // tan of the core's angular radius
    const float reach = 2.8;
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
    float fade = 1.0 - smoothstep(2.1,reach,r);

    // Respond three seconds after infall with a change in lens strength and radiance.
    float age = mod(time + 12.0,20.0);
    float pulse = smoothstep(0.0,0.85,age) * (1.0 - smoothstep(0.85,4.5,age)) * VV_PULSE;
    vec3 outward = radial / sinAngle;
    float phase = time * 0.31415927;
    float drift = dot(outward.xy,vec2(sin(phase),cos(phase)));

    // A steep deflection near the core reverses the radial order of the sky.
    // Rotate in the ray/axis plane and taper back to the original direction.
    float bend = 1.36 * exp2(-x * (2.85 + 2.40*x));
    float angle = bend * strength * fade *
                  (1.0 + 0.086*drift + 0.035*sin(time*0.52359878) + 0.074*pulse);
    vec3 tangent = facing*outward - sinAngle*axis;
    dir = dir*cos(angle) + tangent*sin(angle);

    float haze = 0.79*exp2(-16.0*x) + 0.168*exp2(-5.75*x);
    vec3 light = vec3(0.89,0.96,1.0) * haze * (1.0 + 0.24*pulse) * VV_WHITE_LIGHT * fade;
    float extinction = 0.36 * strength * (1.0 - smoothstep(0.45,1.52,x));
    return vec4(mix(light,vec3(white),core),mix(extinction,1.0,core));
}
