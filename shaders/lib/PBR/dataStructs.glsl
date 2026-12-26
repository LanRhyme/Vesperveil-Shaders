// Material PBR data struct
struct dataPBR{
    // Albedo texture
    vec4 albedo;
    // Normal map
    vec3 normal;
    // Metalic map
    float metallic;
    // Emissive map
	float emissive;
    // Smoothness map
    float smoothness;
    #if defined TERRAIN && PBR_MODE == 1
        // Direct light can catch a rough surface even when the sky is fully diffuse.
        float minHighlightSmoothness;
    #endif
    // Ambient map
    float ambient;
    // Porosity
    float porosity;
    // Subsurface scattering
    float ss;
    // POM self shadows
    float parallaxShd;
};