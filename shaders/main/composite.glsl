/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// Buffer features: Transparent complex shading and volumetric lighting

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    flat out vec3 skyCol;

    noperspective out vec2 texCoord;

    #ifdef WORLD_LIGHT
        flat out vec3 sRGBLightCol;
        flat out vec3 lightCol;

        #ifndef FORCE_DISABLE_DAY_CYCLE
            flat out vec3 sRGBSunCol;
            flat out vec3 sunCol;
            flat out vec3 sRGBMoonCol;
            flat out vec3 moonCol;
        #endif
        #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && defined VOLUMETRIC_LIGHTING
            flat out vec2 agRayLightUV;
            flat out float agRayBaseVis;
            flat out vec3 agRayColGain;
        #endif
    #endif

    #ifndef FORCE_DISABLE_WEATHER
        uniform float rainStrength;
    #endif

    #ifndef FORCE_DISABLE_DAY_CYCLE
        uniform float dayCycle;
        uniform float twilightPhase;
    #endif

    #ifdef WORLD_VANILLA_FOG_COLOR
        uniform vec3 fogColor;
    #endif
    #if defined WORLD_LIGHT && WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && defined VOLUMETRIC_LIGHTING
        uniform mat4 shadowModelView;
        uniform mat4 gbufferModelView;
        uniform mat4 gbufferProjection;
        uniform float shdFade;
        #ifdef WORLD_CUSTOM_SKYLIGHT
            const float agVsEyeBright = WORLD_CUSTOM_SKYLIGHT;
        #else
            uniform float eyeSkylight;
            float agVsEyeBright = eyeSkylight;
        #endif
    #endif

    void main(){
        // Get buffer texture coordinates
        texCoord = gl_MultiTexCoord0.xy;

        skyCol = toLinear(SKY_COLOR_DATA_BLOCK);

        #ifdef WORLD_LIGHT
            #ifdef FORCE_DISABLE_DAY_CYCLE
                sRGBLightCol = LIGHT_COLOR_DATA_BLOCK0;
                lightCol = toLinear(sRGBLightCol);
            #else
                sRGBSunCol = SUN_COL_DATA_BLOCK;
                sunCol = toLinear(sRGBSunCol);
                sRGBMoonCol = MOON_COL_DATA_BLOCK;
                moonCol = toLinear(sRGBMoonCol);

                sRGBLightCol = LIGHT_COLOR_DATA_BLOCK1(sRGBSunCol, sRGBMoonCol);
                lightCol = toLinear(sRGBLightCol);
            #endif
            #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && defined VOLUMETRIC_LIGHTING
                vec3 agLWorld = vec3(shadowModelView[0].z, shadowModelView[1].z, shadowModelView[2].z);
                vec3 agLView = mat3(gbufferModelView) * agLWorld;
                if(agLView.z < -0.05){
                    vec4 agClip = gbufferProjection * vec4(agLView * 100.0, 1.0);
                    agRayLightUV = (agClip.xy / max(agClip.w, 0.0001)) * 0.5 + 0.5;
                    agRayBaseVis = smoothstep(0.05, 0.55, -agLView.z) * shdFade * smoothstep(0.05, 0.55, agVsEyeBright);
                } else {
                    agRayLightUV = vec2(0.0);
                    agRayBaseVis = 0.0;
                }
                agRayColGain = mix(lightCol, skyCol * 1.15, rainStrength * 0.55) * (VOLUMETRIC_LIGHTING_STRENGTH * (VV_RAYS * (0.31 - 0.16 * rainStrength)));
            #endif
        #endif

        gl_Position = vec4(gl_Vertex.xy * 2.0 - 1.0, 0, 1);
    }
#endif

/// -------------------------------- /// Fragment Shader /// -------------------------------- ///

#ifdef FRAGMENT
    /* RENDERTARGETS: 4 */
    layout(location = 0) out vec3 sceneColOut; // colortex4

    flat in vec3 skyCol;

    #ifdef WORLD_LIGHT
        flat in vec3 sRGBLightCol;
        flat in vec3 lightCol;

        #ifndef FORCE_DISABLE_DAY_CYCLE
            flat in vec3 sRGBSunCol;
            flat in vec3 sunCol;
            flat in vec3 sRGBMoonCol;
            flat in vec3 moonCol;
        #endif
        #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && defined VOLUMETRIC_LIGHTING
            flat in vec2 agRayLightUV;
            flat in float agRayBaseVis;
            flat in vec3 agRayColGain;
        #endif
    #endif

    noperspective in vec2 texCoord;

    uniform int isEyeInWater;

    uniform float borderFar;

    uniform float nightVision;
    uniform float effectFactor;
    uniform float lightningFlash;
    uniform float darknessLightFactor;

    uniform float fragmentFrameTime;

    uniform vec3 fogColor;

    uniform vec3 cameraPosition;

    uniform mat4 gbufferProjection;
    uniform mat4 gbufferProjectionInverse;

    uniform mat4 gbufferModelView;
    uniform mat4 gbufferModelViewInverse;

    uniform mat4 shadowModelView;

    // Main HDR buffer
    uniform sampler2D colortex4;
    uniform sampler2D colortex1;
    // For SSAO and material masks
    uniform sampler2D colortex2;
    uniform sampler2D colortex3;

    uniform sampler2D depthtex0;

    #if ANTI_ALIASING >= 2
        uniform float frameFract;
    #endif

    #ifndef FORCE_DISABLE_WEATHER
        uniform float rainStrength;
    #endif

    #ifndef FORCE_DISABLE_DAY_CYCLE
        uniform float dayCycle;
        uniform float dayCycleAdjust;
    #endif

    #if CLOUD_TYPE != 0 && !defined FORCE_DISABLE_CLOUDS
        uniform sampler2D colortex0;

        #if CLOUD_TYPE == 2
            uniform float volumetricCloudFar;

            #include "/lib/rayTracing/volumetricClouds.glsl"
        #endif
    #endif

    #ifdef DISTANT_HORIZONS
        uniform float near;
        uniform float dhNearPlane;

        uniform mat4 dhProjection;
        uniform mat4 dhProjectionInverse;

        uniform sampler2D dhDepthTex0;
    #endif

    #ifdef WORLD_CUSTOM_SKYLIGHT
        const float eyeBrightFact = WORLD_CUSTOM_SKYLIGHT;
    #else
        uniform float eyeSkylight;
        
        float eyeBrightFact = eyeSkylight;
    #endif

    #include "/lib/utility/projectionFunctions.glsl"

    #if (defined SSR || defined SSGI) && defined PREVIOUS_FRAME
        uniform vec3 camPosDelta;

        uniform mat4 gbufferPreviousModelView;
        uniform mat4 gbufferPreviousProjection;

        uniform sampler2D colortex5;

        #include "/lib/utility/prevProjectionFunctions.glsl"
    #endif

    #include "/lib/utility/noiseFunctions.glsl"

    #ifdef WORLD_LIGHT
        uniform float shdFade;

        #if defined VOLUMETRIC_LIGHTING && defined SHADOW_MAPPING
            uniform mat4 shadowProjection;

            #include "/lib/lighting/shdMapping.glsl"
        #endif

        #include "/lib/rayTracing/volumetricLight.glsl"
    #endif

    #include "/lib/utility/depthTex.glsl"

    #include "/lib/atmospherics/skyRender.glsl"
    #include "/lib/atmospherics/fogRender.glsl"

    #include "/lib/rayTracing/rayTracer.glsl"

    #include "/lib/lighting/complexShadingDeferred.glsl"

    void main(){
        // Screen texel coordinates
        ivec2 screenTexelCoord = ivec2(gl_FragCoord.xy);

        // Fetch mask and scene color in parallel so early-out hides memory latency.
        vec3 matRaw0 = texelFetch(colortex3, screenTexelCoord, 0).xyz;
        sceneColOut = texelFetch(colortex4, screenTexelCoord, 0).rgb;

        #if !defined WORLD_LIGHT && (defined FORCE_DISABLE_CLOUDS || CLOUD_TYPE != 2)
            if(matRaw0.z <= 0.0 || matRaw0.z >= 1.0){
                sceneColOut = max(sceneColOut * (1.0 - darknessLightFactor), vec3(0.0));
                return;
            }
        #endif

        bool realSky = false;

        float depth = texelFetch(depthtex0, screenTexelCoord, 0).x;

        // Distant Horizons apparently uses a different depth texture
        #ifdef DISTANT_HORIZONS
            realSky = depth == 1;
            if(realSky) depth = texelFetch(dhDepthTex0, screenTexelCoord, 0).x;
        #endif

        // Get screen pos
        vec3 screenPos = vec3(texCoord, depth);
        
        // Distant Horizons apparently uses a different projection matrix
        #ifdef DISTANT_HORIZONS
            vec3 viewPos = getViewPos(realSky ? dhProjectionInverse : gbufferProjectionInverse, screenPos);
        #else
            vec3 viewPos = getViewPos(gbufferProjectionInverse, screenPos);
        #endif

        // Get eye player pos
        vec3 eyePlayerPos = mat3(gbufferModelViewInverse) * viewPos;
        // Get feet player pos
        vec3 feetPlayerPos = eyePlayerPos + gbufferModelViewInverse[3].xyz;

        ivec2 agNCoord = screenTexelCoord & 255;
        #if ANTI_ALIASING >= 2
            float agDitherX = fract(texelFetch(noisetex, agNCoord, 0).x + frameFract);
        #else
            float agDitherX = texelFetch(noisetex, agNCoord, 0).x;
        #endif

        // Get view distance
        float viewDot = lengthSquared(viewPos);
        float viewDotInvSqrt = inversesqrt(viewDot);
        float viewDist = viewDot * viewDotInvSqrt;

        // Get normalized eyePlayerPos
        vec3 nEyePlayerPos = eyePlayerPos * viewDotInvSqrt;

        // Get fog factor
        float fogFactor = getFogFactor(viewDist, nEyePlayerPos.y, feetPlayerPos.y + cameraPosition.y);

        // Border fog
        #ifdef BORDER_FOG
            float borderFog = getBorderFog(viewDist);
        #else
            float borderFog = 0.0;
        #endif

        // If the object renders after deferred apply separate lighting
        if(matRaw0.z > 0 && matRaw0.z < 1){
            // Declare and get materials
            vec3 albedo = texelFetch(colortex2, screenTexelCoord, 0).rgb;
            vec3 normal = texelFetch(colortex1, screenTexelCoord, 0).xyz;
            #if defined ROUGH_REFLECTIONS || defined SSGI
                #if ANTI_ALIASING >= 2
                    vec3 dither = vec3(agDitherX, fract(texelFetch(noisetex, ivec2(255 - agNCoord.x, agNCoord.y), 0).x + frameFract), fract(texelFetch(noisetex, ivec2(agNCoord.x, 255 - agNCoord.y), 0).x + frameFract));
                #else
                    vec3 dither = vec3(agDitherX, texelFetch(noisetex, ivec2(255 - agNCoord.x, agNCoord.y), 0).x, texelFetch(noisetex, ivec2(agNCoord.x, 255 - agNCoord.y), 0).x);
                #endif
            #else
                #if ANTI_ALIASING >= 2
                    vec3 dither = vec3(agDitherX, 0.0, fract(texelFetch(noisetex, ivec2(agNCoord.x, 255 - agNCoord.y), 0).x + frameFract));
                #else
                    vec3 dither = vec3(agDitherX, 0.0, texelFetch(noisetex, ivec2(agNCoord.x, 255 - agNCoord.y), 0).x);
                #endif
            #endif

            // Apply deffered shading
            sceneColOut = complexShadingDeferred(sceneColOut, screenPos, viewPos, mat3(gbufferModelView) * normal, albedo, dither, viewDotInvSqrt, matRaw0.x, matRaw0.y, realSky);

            // Get basic sky fog color
            vec3 fogSkyCol = getSkyFogRender(nEyePlayerPos);

            // Border fog
            #ifdef BORDER_FOG
                fogFactor = (fogFactor - 1.0) * borderFog + 1.0;
            #endif

            // Apply fog and darkness fog
            sceneColOut = ((fogSkyCol - sceneColOut) * fogFactor + sceneColOut) * getFogEffectFactor(viewDist);
        }

        // Apply darkness pulsing effect
        sceneColOut *= 1.0 - darknessLightFactor;

        #if defined WORLD_LIGHT || !defined FORCE_DISABLE_CLOUDS && CLOUD_TYPE == 2
            bool isSky = depth == 1.0;

            float feetPlayerDot = lengthSquared(feetPlayerPos);
            float feetPlayerDotInvSqrt = inversesqrt(feetPlayerDot);
            float feetPlayerDist = feetPlayerDot * feetPlayerDotInvSqrt;

            vec3 nFeetPlayerPos = feetPlayerPos * feetPlayerDotInvSqrt;
        #endif

        #ifdef WORLD_LIGHT
            // Apply volumetric light
            if(VOLUMETRIC_LIGHTING_STRENGTH != 0 && isEyeInWater != 2)
                sceneColOut += getVolumetricLight(nFeetPlayerPos, feetPlayerDist, fogFactor, borderFog, agDitherX, isSky);
            #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && defined VOLUMETRIC_LIGHTING
                if(isEyeInWater == 0 && VV_RAYS > 0.0 && agRayBaseVis > 0.001){
                    // Screen-space radial godrays (frame constants hoisted to VS).
                    vec2 agToLight = texCoord - agRayLightUV;
                    float agVis = exp2(-length(agToLight) * 1.45) * agRayBaseVis;
                    if(agVis > 0.001){
                        vec2 agStep = agToLight * (0.78 * VV_REACH / 6.0);
                        float agStepLen = length(agStep);
                        if(agStepLen > 0.11) agStep *= (0.11 / agStepLen);
                        #if ANTI_ALIASING >= 2
                            float agDitherY = fract(texelFetch(noisetex, ivec2(255 - agNCoord.x, agNCoord.y), 0).x + frameFract);
                        #else
                            float agDitherY = texelFetch(noisetex, ivec2(255 - agNCoord.x, agNCoord.y), 0).x;
                        #endif
                        vec2 agUV = texCoord - agStep * agDitherY;
                        float agRays = 0.0;
                        float agDecay = 1.0;
                        for(uint gi = 0u; gi < 6u; gi++){
                            agUV -= agStep;
                            vec2 edge = min(agUV, 1.0 - agUV);
                            float margin = min(edge.x, edge.y);
                            if(margin <= 0.0) break;
                            // Ease distant silhouettes into the sky; nearby blocks stay opaque.
                            float depth = textureLod(depthtex0, agUV, 0).x;
                            float clearSky = smoothstep(0.99990, 1.0, depth);
                            agRays += clearSky * smoothstep(0.0, 0.055, margin) * agDecay;
                            agDecay *= 0.84;
                        }
                        sceneColOut += agRayColGain * (agRays * (1.0 / 6.0) * agVis);
                    }
                }
            #endif
        #endif

        #if !defined FORCE_DISABLE_CLOUDS && CLOUD_TYPE == 2
            // Get the 1st layer of volumetric clouds position
            // Note that the clouds needs to move westward just as in vanilla
            vec3 cloudStartPos0 = vec3(cameraPosition.x + fragmentFrameTime * VV_WIND, cameraPosition.y - volumetricCloudHeight, cameraPosition.z);

            // Get the volumetric clouds
            vec2 cloudData = volumetricClouds(nFeetPlayerPos, cloudStartPos0, feetPlayerDist, agDitherX, isSky);

            #ifdef DOUBLE_LAYERED_CLOUDS
                // Get the 2nd layer of volumetric clouds position by reusing the 1st layer's position
                vec3 cloudStartPos1 = vec3(cloudStartPos0.x, cloudStartPos0.y - SECOND_CLOUD_HEIGHT, cloudStartPos0.z);

                // Variate by swizzling the 2 cloud channels
                cloudData = max(volumetricClouds(nFeetPlayerPos, cloudStartPos1, feetPlayerDist, agDitherX, isSky).yx, cloudData);
            #endif

            if(cloudData.x > 0.0 || cloudData.y > 0.0){
                #ifdef DYNAMIC_CLOUDS
                    float fadeTime = saturate(sin(fragmentFrameTime * FADE_SPEED) * 0.8 + 0.5);

                    float cloudFinal = mix(mix(cloudData.x, cloudData.y, fadeTime), max(cloudData.x, cloudData.y), rainStrength) * 0.125;
                #else
                    float cloudFinal = mix(cloudData.x, max(cloudData.x, cloudData.y), rainStrength) * 0.125;
                #endif

                #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && !defined FORCE_DISABLE_DAY_CYCLE
                    float agCloudMask = saturate(cloudFinal * (8.0 / VOLUMETRIC_CLOUD_DEPTH));
                    vec3 agCloudLight = mix(moonCol * 0.32, sunCol, dayCycleAdjust);
                    vec3 agCloud = skyCol * vec3(0.84, 0.91, 1.0) + agCloudLight * (0.86 - 0.50 * agCloudMask);
                    agCloud += vec3(0.13, 0.15, 0.18) * (0.04 + 0.96 * dayCycleAdjust) * (1.0 - 0.65 * rainStrength);
                    vec3 agRainCloud = skyCol * vec3(0.76, 0.85, 0.95) + agCloudLight * 0.04;
                    float agRainLuma = dot(agRainCloud, vec3(0.2126, 0.7152, 0.0722));
                    agRainCloud = mix(agRainCloud, vec3(0.86, 0.97, 1.12) * agRainLuma, 0.70);
                    agCloud = mix(agCloud, agRainCloud, rainStrength * 0.84);
                    sceneColOut = mix(sceneColOut, agCloud + lightningFlash, agCloudMask * 0.94);
                #elif defined FORCE_DISABLE_DAY_CYCLE
                    sceneColOut = mix(sceneColOut, ((toLinear(nightVision * 0.5 + AMBIENT_LIGHTING) + lightningFlash) + lightCol + skyCol), cloudFinal);
                #else
                    sceneColOut = mix(sceneColOut, ((toLinear(nightVision * 0.5 + AMBIENT_LIGHTING) + lightningFlash) + mix(moonCol, sunCol, dayCycleAdjust) + skyCol), cloudFinal);
                #endif
            }
        #endif

        // Clamp scene color to prevent NaNs during post processing
        sceneColOut = max(sceneColOut, vec3(0));
    }
#endif