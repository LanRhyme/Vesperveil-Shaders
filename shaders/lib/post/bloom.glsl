// Fold the old +/-0.75 texel reconstruction blur into the two atlas passes.
// A symmetric seven-tap fit to the combined filter, sampled with four linear
// reads. Each side weighs 0.5 so a constant HDR field retains its brightness.
vec3 filterBloom(sampler2D source, vec2 uv, vec2 axis, float lod){
    vec2 inner = axis * 0.6101;
    vec2 outer = axis * 2.1386;
    return (textureLod(source, uv - inner, lod).rgb + textureLod(source, uv + inner, lod).rgb) * 0.3815
         + (textureLod(source, uv - outer, lod).rgb + textureLod(source, uv + outer, lod).rgb) * 0.1185;
}
