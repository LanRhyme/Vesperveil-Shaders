// Environment PBR calculation
void enviroPBR(inout dataPBR material, in vec3 normal){
    if(isPrecipitationRain <= 0.0001 || normal.y < 0.005) return;

    float skyLightDelta = lmCoord.y - 0.8;

    if(skyLightDelta < 0) return;

    vec2 agPuv = vertexWorldPos.xz;
    float agWet = VV_WET * saturate((1.0 - material.porosity) * skyLightDelta * isPrecipitationRain * normal.y * 5.0);
    float agPn = textureLod(noisetex, agPuv * 0.015625, 0).x * 0.62 + textureLod(noisetex, agPuv * 0.0546875, 0).y * 0.38;
    float agPuddle = smoothstep(0.56, 0.72, agPn + (VV_PUDDLES - 1.0) * 0.5) * agWet;
    material.smoothness = max(material.smoothness, agWet * 0.10);
    if(agPuddle > 0.0001){
        // Damp matte stone outside puddles; soft rippled mirror only inside puddles.
        vec2 agRip = (textureLod(noisetex, agPuv * 0.28, 0).xy - 0.5) * (0.045 * agPuddle);
        vec3 agPuddleN = fastNormalize(normal + vec3(agRip.x, 0.0, agRip.y));
        material.normal = mix(material.normal, agPuddleN, agPuddle * 0.88);
        material.metallic = max(0.02 * agPuddle, material.metallic);
        material.smoothness = mix(material.smoothness, 0.74, agPuddle);
    }
    material.albedo.rgb *= 1.0 - agWet * 0.13 - agPuddle * 0.16;
}