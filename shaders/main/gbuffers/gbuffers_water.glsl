/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// Buffer features: TAA jittering, complex shading, animation, water noise, PBR, and world curvature

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    flat out int blockId;

    out vec2 lmCoord;
    out vec2 texCoord;
    out vec2 waterNoiseUv;

    out vec3 vertexColor;
    out vec3 vertexFeetPlayerPos;
    out vec3 vertexWorldPos;

    out mat3 TBN;

    #if defined NORMAL_GENERATION || defined PARALLAX_OCCLUSION
        flat out vec2 vTexCoordScale;
        flat out vec2 vTexCoordPos;

        out vec2 vTexCoord;
    #endif

    uniform vec3 cameraPosition;

    uniform mat4 gbufferModelViewInverse;

    #if defined WATER_ANIMATION || defined WORLD_CURVATURE
        uniform mat4 gbufferModelView;
    #endif
    
    #if ANTI_ALIASING == 2
        #include "/lib/utility/taaJitter.glsl"
    #endif

    #ifdef WATER_ANIMATION
        #include "/lib/vertex/waveWater.glsl"
    #endif

    attribute vec3 mc_Entity;

    attribute vec4 at_tangent;

    #if defined NORMAL_GENERATION || defined PARALLAX_OCCLUSION
        attribute vec2 mc_midTexCoord;
    #endif

    void main(){
        // Get block id
        blockId = int(mc_Entity.x);
        // Get buffer texture coordinates
        texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
        // Get vertex color
        vertexColor = gl_Color.rgb;

        // Lightmap fix for mods
        #ifdef WORLD_CUSTOM_SKYLIGHT
            lmCoord = vec2(lightMapCoord(gl_MultiTexCoord1.x), WORLD_CUSTOM_SKYLIGHT);
        #else
            lmCoord = lightMapCoord(gl_MultiTexCoord1.xy);
        #endif

        // Get vertex normal
        vec3 vertexNormal = fastNormalize(gl_Normal);
        // Get vertex tangent
        vec3 vertexTangent = fastNormalize(at_tangent.xyz);

        // Get vertex view position
        vec3 vertexViewPos = mat3(gl_ModelViewMatrix) * gl_Vertex.xyz + gl_ModelViewMatrix[3].xyz;
        // Get vertex feet player position
        vertexFeetPlayerPos = mat3(gbufferModelViewInverse) * vertexViewPos + gbufferModelViewInverse[3].xyz;

        // Get world position
        vertexWorldPos = vertexFeetPlayerPos + cameraPosition;

        // Get water noise uv position
        waterNoiseUv = vertexWorldPos.xz * waterTileSizeInv;

        // Calculate TBN matrix
	    TBN = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * mat3(vertexTangent, cross(vertexTangent, vertexNormal) * sign(at_tangent.w), vertexNormal));

        #if defined NORMAL_GENERATION || defined PARALLAX_OCCLUSION
            vec2 midCoord = (gl_TextureMatrix[0] * vec4(mc_midTexCoord, 0, 0)).xy;
            vec2 texMinMidCoord = texCoord - midCoord;

            vTexCoordScale = abs(texMinMidCoord) * 2.0;
            vTexCoordPos = min(texCoord, midCoord - texMinMidCoord);
            vTexCoord = sign(texMinMidCoord) * 0.5 + 0.5;
        #endif

        #ifdef WATER_ANIMATION
            if(abs(vertexNormal.y) > 0.98 && mc_Entity.x >= 11100.0 && mc_Entity.x <= 11199.0){
                vertexFeetPlayerPos = getWaterWave(vertexFeetPlayerPos, vertexWorldPos.xz, mc_Entity.x, vertexFrameTime);
                #ifndef WORLD_CURVATURE
                    vertexViewPos = mat3(gbufferModelView) * vertexFeetPlayerPos + gbufferModelView[3].xyz;
                #endif
            }
        #endif

        #ifdef WORLD_CURVATURE
            // Apply curvature distortion
            vertexFeetPlayerPos.y -= dot(vertexFeetPlayerPos.xz, vertexFeetPlayerPos.xz) * worldCurvatureInv;
            vertexViewPos = mat3(gbufferModelView) * vertexFeetPlayerPos + gbufferModelView[3].xyz;
        #endif

        // Convert to clip position and output as final position
        // gl_Position = gl_ProjectionMatrix * vertexViewPos;
        gl_Position.xyz = getMatScale(mat3(gl_ProjectionMatrix)) * vertexViewPos;
        gl_Position.z += gl_ProjectionMatrix[3].z;

        gl_Position.w = -vertexViewPos.z;

        #if ANTI_ALIASING == 2
            gl_Position.xy += jitterPos(gl_Position.w);
        #endif
    }
#endif

/// -------------------------------- /// Fragment Shader /// -------------------------------- ///

#ifdef FRAGMENT
    /* DRAWBUFFERS:4123 */
    layout(location = 0) out vec4 sceneColOut; // colortex4
    layout(location = 1) out vec3 normalDataOut; // colortex1
    layout(location = 2) out vec3 albedoDataOut; // colortex2
    layout(location = 3) out vec3 materialDataOut; // colortex3

    flat in int blockId;

    in vec2 lmCoord;
    in vec2 texCoord;
    in vec2 waterNoiseUv;

    in vec3 vertexColor;
    in vec3 vertexFeetPlayerPos;
    in vec3 vertexWorldPos;

    in mat3 TBN;

    #if defined NORMAL_GENERATION || defined PARALLAX_OCCLUSION
        flat in vec2 vTexCoordScale;
        flat in vec2 vTexCoordPos;

        in vec2 vTexCoord;
    #endif

    uniform int isEyeInWater;

    uniform float nightVision;

    uniform float near;

    uniform sampler2D depthtex1;
    uniform sampler2D gtexture;

    #ifndef FORCE_DISABLE_WEATHER
        uniform float rainStrength;
    #endif

    #ifdef WORLD_VANILLA_FOG_COLOR
        uniform vec3 fogColor;
    #endif

    #ifdef WORLD_CUSTOM_SKYLIGHT
        const float eyeBrightFact = WORLD_CUSTOM_SKYLIGHT;
    #else
        float eyeBrightFact = eyeSkylight;
    #endif

    bool vvWaterSurface(){
        return blockId == 11102 && isEyeInWater == 0;
    }

    #ifdef WORLD_LIGHT
        uniform float shdFade;

        uniform mat4 shadowModelView;

        #ifdef SHADOW_MAPPING
            uniform mat4 shadowProjection;

            #include "/lib/lighting/shdMapping.glsl"
        #endif

        #include "/lib/lighting/GGX.glsl"
    #endif

    #include "/lib/PBR/dataStructs.glsl"

    #if PBR_MODE <= 1
        #include "/lib/PBR/integratedPBR.glsl"
    #else
        #include "/lib/PBR/labPBR.glsl"
    #endif

    #include "/lib/utility/noiseFunctions.glsl"

    #if defined WATER_NORMAL || defined WATER_NOISE
        #include "/lib/surface/water.glsl"
    #endif

    #if defined ENVIRONMENT_PBR && !defined FORCE_DISABLE_WEATHER
        uniform float isPrecipitationRain;

        #include "/lib/PBR/enviroPBR.glsl"
    #endif

    #include "/lib/lighting/complexShadingForward.glsl"

    // Smooth cubic-filtered value noise from the 256x256 noisetex.y channel.
    float agSmoothNoiseY(in vec2 p){
        vec2 i = floor(p);
        vec2 f = p - i;
        f = f * f * (3.0 - 2.0 * f);
        return textureLod(noisetex, (i + f + 0.5) * 0.00390625, 0).y;
    }
    float agWaterWave(in vec2 p, in vec2 d0, in vec2 d1, in vec4 nyq){
        float h = 0.0;
        h += agSmoothNoiseY(vec2(p.x, p.y + p.x * 0.35) * 0.28 + d0 * 0.45) * (0.44 * nyq.x);
        if(nyq.y > 0.01){
            vec2 p1 = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80);
            h += agSmoothNoiseY(p1 * 0.52 + d1 * 0.85) * (0.30 * nyq.y);
        }
        if(nyq.z > 0.01){
            vec2 p2 = vec2(p.x * 0.30 + p.y * 0.95, -p.x * 0.95 + p.y * 0.30);
            float w2 = 1.0 - abs(agSmoothNoiseY(p2 * 0.95 + d0 * 1.45) * 2.0 - 1.0);
            h += w2 * (0.17 * nyq.z);
        }
        if(nyq.w > 0.01){
            vec2 p3 = vec2(-p.x * 0.71 + p.y * 0.71, p.x * 0.71 + p.y * 0.71);
            float w3 = 1.0 - abs(agSmoothNoiseY(p3 * 1.75 + d1 * 2.20) * 2.0 - 1.0);
            h += w3 * (0.09 * nyq.w);
        }
        return h;
    }

    #include "/lib/surface/netherPortal.glsl"

    void main(){
        // The emissive portal needs neither wetness nor screen-space reflections.
        if(blockId == 12102){
            vec4 source = texture(gtexture,texCoord);
            if(source.a < ALPHA_THRESHOLD) discard;
            source.rgb *= vertexColor;
            sceneColOut = vvNetherPortal(source,vertexWorldPos,TBN[2],fragmentFrameTime);
            normalDataOut = TBN[2];
            albedoDataOut = vec3(0.0);
            materialDataOut = vec3(0.0,0.0,0.5);
            return;
        }

        // Declare materials
	    dataPBR material;
        getPBR(material, blockId);

        if(blockId == 11102 || blockId == 12100){
            // Fast depth linearization by DrDesten
            // Not great, but plausible for most scenarios
            float agBack = texelFetch(depthtex1,ivec2(gl_FragCoord.xy),0).x;
            float blockDepth = min(0.0, near / max(1.0 - gl_FragCoord.z,0.000001) - near / max(1.0-agBack,0.000001));
            // Depth outline for water and translucent mod portals
            float edgeBrightness = exp2((blockDepth + 0.0625) * 8.0);

            // Water (4-octave organic smooth-filtered noisetex.y waves + Nyquist anti-Moire)
            if(blockId == 11102){
                vec3 agFlatN = TBN[2];
                mat3 agTBN = agFlatN.y > 0.99 ? mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, 1.0), vec3(0.0, 1.0, 0.0)) : TBN;
                vec2 agWCoord = -(vertexWorldPos * agTBN).xy;
                bool agVert = abs(agFlatN.y) < 0.02;
                bool agFlowing = abs(agFlatN.y) < 0.99;

                vec2 agFlowDir = vec2(0.8660254, 0.5);
                if(agVert){
                    agFlowDir = (vec3(0.0, 1.0, 0.0) * agTBN).xy;
                } else if(agFlowing){
                    vec2 agSL = (vec3(agFlatN.x, 0.0, agFlatN.z) * agTBN).xy;
                    float agSLen = length(agSL);
                    if(agSLen > 0.001) agFlowDir = agSL / agSLen;
                }

                // Scale space and time together so ripple spacing does not change drift speed.
                const float agInvSpacing = 1.0 / VV_WAVE_SPACING;
                float agScale = agFlowing ? 1.0 : agInvSpacing;
                agWCoord *= agScale;
                float agWT = fragmentFrameTime * 0.65 * VV_FLOW * agScale;
                vec2 agD0 = agFlowing ? (-agFlowDir * (agWT * 1.85)) : (vec2(0.45, 0.28) * agWT);
                vec2 agD1 = agFlowing ? (-agFlowDir * (agWT * 2.40)) : (vec2(-0.35, 0.52) * agWT);

                // Keep the original world-space cutoffs so wider waves cost no extra samples.
                float agPix = length(fwidth(vertexWorldPos));
                vec4 agNyq = smoothstep(vec4(-1.60, -0.85, -0.45, -0.24),
                                        vec4(-0.40, -0.22, -0.11, -0.06), vec4(-agPix));

                const float agWH = 0.08;
                if(agNyq.x > 0.005){
                    // Let broad swells carry the reflections as the two ridged layers soften.
                    const vec4 agCalmWeights = vec4(1.0 + 0.75 * (1.0 - agInvSpacing),
                                                    1.0 + 0.30 * (1.0 - agInvSpacing),
                                                    agInvSpacing, agInvSpacing * agInvSpacing);
                    if(!agFlowing) agNyq *= agCalmWeights;
                    float agW0 = agWaterWave(agWCoord, agD0, agD1, agNyq);
                    float agW1 = agWaterWave(agWCoord + vec2(agWH, 0.0), agD0, agD1, agNyq);
                    float agW2 = agWaterWave(agWCoord + vec2(0.0, agWH), agD0, agD1, agNyq);
                    vec2 agSlope = vec2(agW1 - agW0, agW2 - agW0) / agWH;

                    #ifndef FORCE_DISABLE_WEATHER
                        float agWRain = rainStrength;
                    #else
                        float agWRain = 0.0;
                    #endif
                    float agNInf = agFlowing ? 0.42 : mix(0.10, 0.28 + 0.35 * agWRain, lmCoord.y * lmCoord.y);
                    agNInf *= smoothstep(0.0, 0.16, abs(dot(agFlatN, fastNormalize(vertexFeetPlayerPos)))) / (1.0 + agPix * 2.8);
                    vec3 agTanN = fastNormalize(vec3(agSlope * agNInf * VV_WAVES, 1.0));
                    material.normal = fastNormalize(agTBN * agTanN);
                } else {
                    material.normal = agFlatN;
                }
                // Above water the slider sets reflected energy independently of roughness.
                float waterGloss = agFlowing ? 0.90 : 0.96;
                material.smoothness = vvWaterSurface() && VV_REFLECT > 0.0
                    ? waterGloss : saturate(waterGloss * VV_REFLECT);
                material.metallic = 0.02;

                float depthBrightness = exp2(blockDepth * 0.35);
                // Iris 1.4.5 discovers water controls only in the vanilla passes.
                #if MC_VERSION == 11605
                    #ifndef WATER_STYLIZE_ABSORPTION
                        depthBrightness = 1.0;
                    #endif
                #endif
                vec3 agBio = mix(vec3(1.0), saturate(vertexColor * 1.15), 0.35);
                #if WORLD_ID == 0
                    material.albedo.rgb = mix(vec3(0.03, 0.14, 0.22), vec3(0.12, 0.36, 0.42), depthBrightness) * agBio;
                    if(isEyeInWater == 0){
                        material.albedo.a = saturate(VV_OPACITY * (0.14 + (1.0 - depthBrightness) * 0.66 + (agFlowing ? 0.08 : 0.0)));
                    }
                #else
                    material.albedo.rgb = mix(vec3(0.08, 0.14, 0.22), vec3(0.24, 0.36, 0.48), depthBrightness);
                    if(isEyeInWater == 0) material.albedo.a = saturate(0.24 + (1.0 - depthBrightness) * 0.56);
                #endif

                #if MC_VERSION == 11605
                    #ifdef WATER_NOISE
                        float cells = getCellNoise(agWCoord / float(WATER_TILE_SIZE));
                        material.albedo.rgb *= mix(1.0, squared(0.128 + cells * 0.5), agNyq.x);
                    #endif
                    material.albedo.rgb *= WATER_BRIGHTNESS;
                #endif

                #ifdef WATER_FOAM
                    material.albedo.rgb = mix(material.albedo.rgb, vec3(0.67, 0.80, 0.84), 0.16 * saturate(edgeBrightness));
                #endif
            }

            // Preserve the material of mod portals sharing ID 12100.
            else {
                float agPL = dot(material.albedo.rgb, vec3(0.299, 0.587, 0.114));
                float agPulse = 0.92 + 0.08 * sin(fragmentFrameTime * 2.2);
                vec3 agPCol = pow(max(material.albedo.rgb, vec3(0.001)), vec3(1.22)) * 1.05;
                agPCol += vec3(0.30, 0.05, 0.46) * smoothstep(0.35, 0.85, agPL);
                agPCol += vec3(0.45, 0.18, 0.72) * (saturate(edgeBrightness) * 0.25);
                material.albedo.rgb = saturate(agPCol);
                material.emissive = saturate((0.35 + agPL * 0.65) * agPulse);
                material.smoothness = 0.82;
                material.albedo.a = saturate(0.72 + agPL * 0.22);
            }
        }

        material.albedo.rgb = toLinear(material.albedo.rgb);

        #if defined ENVIRONMENT_PBR && !defined FORCE_DISABLE_WEATHER
            if(blockId != 11102) enviroPBR(material, TBN[2]);
        #endif

        // Write to HDR scene color
        sceneColOut = vec4(complexShadingForward(material), material.albedo.a);

        // Write buffer datas
        normalDataOut = material.normal;
        albedoDataOut = material.albedo.rgb;
        // Reserve 0.25 for water viewed from air. Other translucent surfaces use 0.5.
        materialDataOut = vec3(material.metallic, material.smoothness, vvWaterSurface() ? 0.25 : 0.5);
    }
#endif