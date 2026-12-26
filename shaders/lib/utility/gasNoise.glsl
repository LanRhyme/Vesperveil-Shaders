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
