// Preserve animation, hue and transparency from the active resource pack.
vec4 vvNetherPortal(vec4 source, vec3 pos, vec3 normal, float time){
    float highlight = smoothstep(0.35,0.95,maxOf(source.rgb));
    vec3 color = toLinear(source.rgb) * (1.0 + 0.24*highlight);
    if(VV_PORTAL_FLOW > 0.0){
        // Both faces share the same field across the block seams. Each octave
        // moves by whole 256-texel periods over the frame clock cycle.
        vec2 uv = vec2(abs(normal.x) > 0.5 ? pos.z : pos.x,pos.y);
        float t = time * (256.0 / 3600.0);
        float drift = agSmoothNoiseY(uv*vec2(1.4,0.85) + vec2(t,-3.0*t));
        float streak = agSmoothNoiseY(uv*vec2(3.1,1.8) + vec2(1.6*drift,-6.0*t));
        float flow = smoothstep(0.34,0.85,mix(drift,streak,0.60));
        // Only the brighter pixels in the animated source can catch the light.
        float mask = smoothstep(0.24,0.60,dot(source.rgb,vec3(0.36,0.36,0.28)));
        color += (color*0.55 + vec3(0.21,0.145,0.28)) * (flow*mask*VV_PORTAL_FLOW);
    }
    return vec4(color,source.a);
}
