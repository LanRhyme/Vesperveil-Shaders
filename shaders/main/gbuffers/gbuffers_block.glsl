/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// Buffer features: TAA jittering, complex shading, End portal, PBR, and world curvature

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    flat out mat3 TBN;

    out vec2 lmCoord;
    out vec2 texCoord;

    out vec3 vertexColor;
    out vec3 vertexFeetPlayerPos;
    out vec3 vertexWorldPos;

    #if defined NORMAL_GENERATION || defined PARALLAX_OCCLUSION
        flat out vec2 vTexCoordScale;
        flat out vec2 vTexCoordPos;

        out vec2 vTexCoord;
    #endif

    uniform vec3 cameraPosition;

    uniform mat4 gbufferModelViewInverse;

    #ifdef WORLD_CURVATURE
        uniform mat4 gbufferModelView;
    #endif

    #if ANTI_ALIASING == 2
        uniform int frameMod;

        uniform float pixelWidth;
        uniform float pixelHeight;

        #include "/lib/utility/taaJitter.glsl"
    #endif

    attribute vec4 at_tangent;

    #if defined NORMAL_GENERATION || defined PARALLAX_OCCLUSION
        attribute vec2 mc_midTexCoord;
    #endif

    void main(){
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

        // Calculate TBN matrix
	    TBN = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * mat3(vertexTangent, cross(vertexTangent, vertexNormal) * sign(at_tangent.w), vertexNormal));

        #if defined NORMAL_GENERATION || defined PARALLAX_OCCLUSION
            vec2 midCoord = (gl_TextureMatrix[0] * vec4(mc_midTexCoord, 0, 0)).xy;
            vec2 texMinMidCoord = texCoord - midCoord;

            vTexCoordScale = abs(texMinMidCoord) * 2.0;
            vTexCoordPos = min(texCoord, midCoord - texMinMidCoord);
            vTexCoord = sign(texMinMidCoord) * 0.5 + 0.5;
        #endif

        #ifdef WORLD_CURVATURE
            // Apply curvature distortion
            vertexFeetPlayerPos.y -= dot(vertexFeetPlayerPos.xz, vertexFeetPlayerPos.xz) * worldCurvatureInv;

            // Convert back to vertex view position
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
    /* RENDERTARGETS: 4,1,2,3 */
    layout(location = 0) out vec4 sceneColOut; // colortex4
    layout(location = 1) out vec3 normalDataOut; // colortex1
    layout(location = 2) out vec3 albedoDataOut; // colortex2
    layout(location = 3) out vec3 materialDataOut; // colortex3
    
    flat in mat3 TBN;

    in vec2 lmCoord;
    in vec2 texCoord;

    in vec3 vertexColor;
    in vec3 vertexFeetPlayerPos;
    in vec3 vertexWorldPos;

    #if defined NORMAL_GENERATION || defined PARALLAX_OCCLUSION
        flat in vec2 vTexCoordScale;
        flat in vec2 vTexCoordPos;

        in vec2 vTexCoord;
    #endif

    uniform int blockEntityId;

    uniform int isEyeInWater;

    uniform float nightVision;
    uniform float lightningFlash;

    uniform float fragmentFrameTime;

    uniform float near;

    uniform sampler2D depthtex0;
    uniform sampler2D gtexture;

    #ifndef FORCE_DISABLE_WEATHER
        uniform float rainStrength;
    #endif

    #if defined SHADOW_FILTER && ANTI_ALIASING >= 2
        uniform float frameFract;
    #endif

    #ifndef FORCE_DISABLE_DAY_CYCLE
        uniform float dayCycle;
        uniform float twilightPhase;
    #endif

    #ifdef WORLD_VANILLA_FOG_COLOR
        uniform vec3 fogColor;
    #endif

    #ifdef WORLD_CUSTOM_SKYLIGHT
        const float eyeBrightFact = WORLD_CUSTOM_SKYLIGHT;
    #else
        uniform float eyeSkylight;
        
        float eyeBrightFact = eyeSkylight;
    #endif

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

    #include "/lib/lighting/complexShadingForward.glsl"

    const vec3 AG_EP_PAL[5] = vec3[](
        vec3(0.05, 0.34, 0.42),
        vec3(0.10, 0.26, 0.58),
        vec3(0.08, 0.50, 0.46),
        vec3(0.36, 0.24, 0.68),
        vec3(0.28, 0.62, 0.92)
    );
    float agEndStarLayer(in vec3 dir, in float scale, in float seed){
        vec3 p = dir * scale;
        vec3 i = floor(p);
        vec3 f = p - i - 0.5;
        vec3 h = fract((i + seed) * vec3(443.897, 441.423, 437.195));
        h += dot(h, h.yzx + 19.19);
        vec2 r = fract((h.xx + h.yz) * h.zy);
        float m = smoothstep(0.968, 0.996, r.x);
        float d = saturate(1.0 - dot(f, f) * 14.0);
        return m * d * d * (0.45 + 0.55 * r.y);
    }

    void main(){
        // True 3D view-ray deep-space End portal (zero texture dependency).
        if(blockEntityId == 12000){
            float agEPBack = texelFetch(depthtex0, ivec2(gl_FragCoord.xy), 0).x;
            float blockDepth = near / max(1.0 - gl_FragCoord.z, 0.000001) - near / max(1.0 - agEPBack, 0.000001);
            vec3 agEDir = fastNormalize(vertexFeetPlayerPos);
            float agET = fragmentFrameTime * 0.035;
            // Smooth drifting cyan/teal/indigo nebula veil.
            float agNeb1 = sin(agEDir.x * 5.2 + agET * 1.1) * cos(agEDir.z * 4.8 - agET * 0.8);
            float agNeb2 = sin((agEDir.x - agEDir.z) * 7.5 - agET * 0.7 + agEDir.y * 3.0);
            float agNebM = saturate(agNeb1 * 0.45 + agNeb2 * 0.40 + 0.30);
            vec3 agEPCol = vec3(0.002, 0.007, 0.012);
            agEPCol += mix(vec3(0.005, 0.028, 0.042), vec3(0.024, 0.018, 0.058), saturate(agNeb2 * 0.5 + 0.5)) * (agNebM * 0.85);
            // 5 true 3D spherical parallax star layers slowly rotating at different depths.
            for(int li = 0; li < 5; li++){
                float lf = float(li);
                float ang = agET * (0.45 + lf * 0.32) + lf * 1.17;
                float c = cos(ang), si = sin(ang);
                vec3 rDir = vec3(agEDir.x * c - agEDir.z * si, agEDir.y, agEDir.x * si + agEDir.z * c);
                float st = agEndStarLayer(rDir, 42.0 + lf * 26.0, lf * 13.7);
                agEPCol += AG_EP_PAL[li] * (st * (0.85 + lf * 0.25));
            }
            float agEPEdge = exp2(min(blockDepth + 0.0625, 0.0) * 8.0);
            agEPCol += vec3(0.015, 0.09, 0.14) * (agEPEdge * 0.35);
            sceneColOut = vec4(agEPCol, 1.0);
            normalDataOut = vec3(0);
            materialDataOut = vec3(0, 0, 0.5);
            return;
        }

	    // Declare materials
	    dataPBR material;
        getPBR(material, blockEntityId);

        // Convert to linear space
        material.albedo.rgb = toLinear(material.albedo.rgb);

        // Write to HDR scene color
        sceneColOut = vec4(complexShadingForward(material), material.albedo.a);

        // Write buffer datas
        normalDataOut = material.normal;
        albedoDataOut = material.albedo.rgb;
        materialDataOut = vec3(material.metallic, material.smoothness, 0.5);
    }
#endif