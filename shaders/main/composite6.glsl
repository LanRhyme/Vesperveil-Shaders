/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// Buffer features: Lens flare, applied bloom, auto exposure, tonemapping, vignette and postColOut grading

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    #if defined LENS_FLARE && defined WORLD_LIGHT
        flat out vec3 sRGBLightCol;
        flat out vec3 shdLightDirScreenSpace;
    #endif

    noperspective out vec2 texCoord;
    #ifdef AUTO_EXPOSURE
        flat out float agAutoExp;
        flat out float agTempLum;
        uniform float frameTime;
        uniform sampler2D colortex4;
        uniform sampler2D colortex5;
    #endif
    #if defined BLOOM && WORLD_ID == 0
        flat out float agOFogScale;
        #if !defined FORCE_DISABLE_DAY_CYCLE && !defined FORCE_DISABLE_WEATHER && !defined LENS_FLARE
            uniform float dayCycle;
            uniform float rainStrength;
        #endif
    #endif

    #if defined LENS_FLARE && defined WORLD_LIGHT
        uniform mat4 gbufferProjection;

        uniform mat4 gbufferModelView;

        uniform mat4 shadowModelView;

        #ifndef FORCE_DISABLE_WEATHER
            uniform float rainStrength;
        #endif

        #ifndef FORCE_DISABLE_DAY_CYCLE
            uniform float dayCycle;
            uniform float twilightPhase;
        #endif

        #include "/lib/utility/projectionFunctions.glsl"
    #endif

    void main(){
        texCoord = gl_MultiTexCoord0.xy;

        #if defined LENS_FLARE && defined WORLD_LIGHT
            // Get sRGB light postColOut
            sRGBLightCol = LIGHT_COLOR_DATA_BLOCK0;

            // Get shadow light view direction in screen space
            shdLightDirScreenSpace = vec3(getScreenCoord(gbufferProjection, mat3(gbufferModelView) * vec3(shadowModelView[0].z, shadowModelView[1].z, shadowModelView[2].z)), gbufferProjection[1].y * 0.72794047);
        #endif

        #ifdef AUTO_EXPOSURE
            #if WORLD_ID == -1
                // Vesperveil rational-power Nether auto exposure: lifts dark structures, tames bright lava lakes.
                vec3 vvNM = (textureLod(colortex4, vec2(0.30, 0.30), 7).rgb
                           + textureLod(colortex4, vec2(0.70, 0.30), 7).rgb
                           + textureLod(colortex4, vec2(0.30, 0.70), 7).rgb
                           + textureLod(colortex4, vec2(0.70, 0.70), 7).rgb) * 0.25;
                float vvNLum = clamp(dot(vvNM, vec3(0.2126, 0.7152, 0.0722)), 0.002, 2.5);
                float vvNTargetExp = clamp(0.20 / (0.040 + pow(vvNLum, 0.78) * 0.42), 0.85, 4.75);
                float vvNPrevExp = texelFetch(colortex5, ivec2(1), 0).a;
                if(vvNPrevExp < 0.1 || vvNPrevExp > 8.0) vvNPrevExp = vvNTargetExp;
                float vvNSpeed = vvNTargetExp < vvNPrevExp ? 1.5 : 0.9;
                agTempLum = mix(vvNTargetExp, vvNPrevExp, exp(-vvNSpeed * min(frameTime, 0.1) * AUTO_EXPOSURE_SPEED));
                agAutoExp = agTempLum;
            #else
                float centerPixLuminance = sumOf(textureLod(colortex4, vec2(0.5), 8).rgb);
                float agOld = max(texelFetch(colortex5, ivec2(1), 0).a, 0.0);
                centerPixLuminance = clamp(centerPixLuminance, 0.024, 3.0);
                float frameTimeExposure = AUTO_EXPOSURE_SPEED * min(frameTime, 0.1) * (centerPixLuminance > agOld ? 1.45 : 0.75);
                agTempLum = mix(agOld, centerPixLuminance, frameTimeExposure / (1.0 + frameTimeExposure));
                const float invMinimumExposure = 1.0 / MINIMUM_EXPOSURE;
                #if WORLD_ID == 1
                    agAutoExp = clamp(inversesqrt(0.45 + 0.72 * agTempLum), 0.82, min(invMinimumExposure, 1.15));
                #else
                    agAutoExp = clamp(inversesqrt(0.38 + 0.78 * agTempLum), 0.80, max(0.80, min(invMinimumExposure, VV_MAX_EXP)));
                #endif
            #endif
        #endif
        #if defined BLOOM && WORLD_ID == 0
            #if !defined FORCE_DISABLE_DAY_CYCLE && !defined FORCE_DISABLE_WEATHER
                float agODusk = 1.0 - abs(dayCycle - 1.0);
                float agOAir = (0.14 + 0.42 * agODusk + 0.48 * rainStrength) * smoothstep(0.08, 0.55, dayCycle);
            #else
                float agOAir = 0.20;
            #endif
            agOFogScale = agOAir * 0.24 * VV_HAZE;
        #endif

        gl_Position = vec4(gl_Vertex.xy * 2.0 - 1.0, 0, 1);
    }
#endif

/// -------------------------------- /// Fragment Shader /// -------------------------------- ///

#ifdef FRAGMENT
    /* RENDERTARGETS: 3 */
    layout(location = 0) out vec3 postColOut; // colortex3

    #ifdef AUTO_EXPOSURE
        /* RENDERTARGETS: 3,5 */
        layout(location = 1) out vec4 temporalDataOut; // colortex5
    #endif

    #if defined LENS_FLARE && defined WORLD_LIGHT
        flat in vec3 sRGBLightCol;
        flat in vec3 shdLightDirScreenSpace;
    #endif

    noperspective in vec2 texCoord;
    #ifdef AUTO_EXPOSURE
        const bool colortex4MipmapEnabled = true;
        flat in float agAutoExp;
        flat in float agTempLum;
    #endif
    #if defined BLOOM && WORLD_ID == 0
        flat in float agOFogScale;
    #endif

    uniform sampler2D colortex4;

    #ifdef AUTO_EXPOSURE
        uniform float frameTime;

        uniform sampler2D colortex5;
    #endif

    #ifdef BLOOM
        uniform float pixelWidth;
        uniform float pixelHeight;

        uniform sampler2D colortex0;
        #if WORLD_ID == -1 || WORLD_ID == 0
            uniform float far;
            uniform mat4 gbufferProjectionInverse;
            #if !(defined LENS_FLARE && defined WORLD_LIGHT)
                uniform sampler2D depthtex0;
            #endif
        #endif

        vec3 getBloomTile(in vec2 coords, in float invScale){
            // Remap to bloom tile texture coordinates
            vec2 baseCoord = texCoord * invScale + coords;

            // Pixel size
            vec2 pixelSize = vec2(pixelWidth, pixelHeight);

            vec2 tap = pixelSize * 0.75;
            return textureLod(colortex0, baseCoord - tap, 0).rgb + textureLod(colortex0, baseCoord + tap, 0).rgb +
                textureLod(colortex0, vec2(baseCoord.x - tap.x, baseCoord.y + tap.y), 0).rgb + textureLod(colortex0, vec2(baseCoord.x + tap.x, baseCoord.y - tap.y), 0).rgb;
        }
    #endif

    #if defined LENS_FLARE && defined WORLD_LIGHT
        uniform float blindness;
        uniform float darknessFactor;

        uniform float aspectRatio;

        uniform sampler2D depthtex0;

        #ifdef DISTANT_HORIZONS
            uniform sampler2D dhDepthTex1;
        #endif

        #ifndef FORCE_DISABLE_WEATHER
            uniform float rainStrength;
        #endif

        #include "/lib/post/lensFlare.glsl"
    #endif

    #include "/lib/utility/noiseFunctions.glsl"

    #include "/lib/post/tonemap.glsl"

    void main(){
        // Screen texel coordinates
        ivec2 screenTexelCoord = ivec2(gl_FragCoord.xy);

        // Get scene color
        postColOut = texelFetch(colortex4, screenTexelCoord, 0).rgb;

        #ifdef BLOOM
            // Uncompress the HDR colors and upscale
            vec3 bloomCol = getBloomTile(vec2(0), 0.25);
            bloomCol += getBloomTile(vec2(0, 0.2578125), 0.125);
            bloomCol += getBloomTile(vec2(0.12890625, 0.2578125), 0.0625);
            bloomCol += getBloomTile(vec2(0.1953125, 0.2578125), 0.03125);
            bloomCol += getBloomTile(vec2(0.12890625, 0.328125), 0.015625);

            // Average the total samples (1 / 5 bloom tiles multiplied by 1 / 4 samples used for the box blur)
            bloomCol *= 0.05;

            float bloomLuma = sumOf(bloomCol);
            // Apply bloom by tonemapped luma and BLOOM_STRENGTH
            float agHalo = smoothstep(0.75, 2.40, bloomLuma);
            vec3 agGlow = max(bloomCol - postColOut * 0.88 - vec3(0.18), vec3(0.0));
            #if WORLD_ID == -1
                float agBloomDim = 0.55;
            #elif WORLD_ID == 1
                float agBloomDim = 0.48;
            #else
                float agBloomDim = 1.0;
            #endif
            #if WORLD_ID == -1
                float agND = texelFetch(depthtex0, screenTexelCoord, 0).x;
                float agNZ = min(abs(1.0 / ((agND * 2.0 - 1.0) * gbufferProjectionInverse[2][3] + gbufferProjectionInverse[3][3])), far * 1.2);
                vec3 agNBloomSoft = bloomCol / (1.0 + bloomCol * 0.35);
                float agNVis = exp(-max(agNZ - 4.0, 0.0) * 0.0075);
                float agNBloomFog = saturate(max(0.055, (1.0 - agNVis) * 0.72)) * VV_HAZE;
                postColOut = mix(postColOut, agNBloomSoft, agNBloomFog * 0.72);
                postColOut += agGlow * (BLOOM_STRENGTH * agBloomDim * (0.08 + 0.34 * agHalo) / (1.0 + bloomLuma * 0.25));
            #elif WORLD_ID == 0
                postColOut += agGlow * (BLOOM_STRENGTH * (0.08 + 0.34 * agHalo) / (1.0 + bloomLuma * 0.25));
                if(agOFogScale > 0.0001){
                    float agOD = texelFetch(depthtex0, screenTexelCoord, 0).x;
                    if(agOD < 1.0){
                        float agOZ = min(abs(1.0 / ((agOD * 2.0 - 1.0) * gbufferProjectionInverse[2][3] + gbufferProjectionInverse[3][3])), far);
                        float agOBloomFog = saturate(1.0 - exp(-max(agOZ - 22.0, 0.0) * 0.0032)) * agOFogScale;
                        vec3 agOBloomSoft = bloomCol / (1.0 + bloomCol * 0.45);
                        postColOut = mix(postColOut, agOBloomSoft, agOBloomFog);
                    }
                }
            #else
                postColOut += agGlow * (BLOOM_STRENGTH * agBloomDim * (0.08 + 0.34 * agHalo) / (1.0 + bloomLuma * 0.25));
            #endif
        #endif

        #if defined LENS_FLARE && defined WORLD_LIGHT
            #ifdef DISTANT_HORIZONS
                bool isSky = textureLod(dhDepthTex1, shdLightDirScreenSpace.xy, 0).x == 1 && textureLod(depthtex0, shdLightDirScreenSpace.xy, 0).x == 1;
            #else
                bool isSky = textureLod(depthtex0, shdLightDirScreenSpace.xy, 0).x == 1;
            #endif

            #ifdef FORCE_DISABLE_WEATHER
                if(isSky) postColOut += getLensFlare(texCoord - 0.5, shdLightDirScreenSpace.xy - 0.5) * (1.0 - blindness) * (1.0 - darknessFactor);
            #else
                if(isSky) postColOut += getLensFlare(texCoord - 0.5, shdLightDirScreenSpace.xy - 0.5) * (1.0 - blindness) * (1.0 - darknessFactor) * (1.0 - rainStrength);
            #endif
        #endif

        #ifdef AUTO_EXPOSURE
            postColOut *= agAutoExp;
            float tempPixLuminance = agTempLum;

            #if (defined PREVIOUS_FRAME && (defined SSR || defined SSGI)) || ANTI_ALIASING >= 2
                temporalDataOut = vec4(texelFetch(colortex5, screenTexelCoord, 0).rgb, tempPixLuminance);
            #else
                temporalDataOut = vec4(0, 0, 0, tempPixLuminance);
            #endif
        #endif

        #ifdef VIGNETTE
            postColOut *= max(0.0, 1.0 - lengthSquared(texCoord - 0.5) * VIGNETTE_STRENGTH);
        #endif

        // Color tinting, exposure, and tonemapping
        const vec3 exposureTint = vec3(TINT_R, TINT_G, TINT_B) * (EXPOSURE * 0.00392156863);
        vec3 agScene = max(postColOut * exposureTint,vec3(0.0));
        vec3 vvBaseTone = modifiedReinhardExtended(agScene);
        #if WORLD_ID == -1
            // Nether shadow cool balance + soft Uchimura filmic tonemap.
            const float uM = 1.20;
            const float uA = 0.76;
            const float uM0 = 0.14;
            const float uL = 0.02;
            const float uC = 1.32;
            const float uL0 = ((uM - uM0) * uL) / uA;
            const float uS0 = uM0 + uL0;
            const float uS1 = uM0 + uA * uL0;
            const float uC2 = (uA * uM) / (uM - uS1);
            const float uCP = -uC2 / uM;
            vec3 uX = max(agScene * vec3(1.00, 1.06, 1.18), vec3(0.00001));
            vec3 uW0 = 1.0 - smoothstep(0.0, uM0, uX);
            vec3 uW2 = step(uS0, uX);
            vec3 uW1 = 1.0 - uW0 - uW2;
            vec3 uT = uM0 * pow(uX / vec3(uM0), vec3(uC));
            vec3 uS = uM - (uM - uS1) * exp(uCP * (uX - uS0));
            vec3 uLin = uM0 + uA * (uX - uM0);
            vec3 agUchi = saturate(uT * uW0 + uLin * uW1 + uS * uW2);
            postColOut = mix(vvBaseTone, agUchi, min(1.0, VV_FILM));
        #elif WORLD_ID == 0 || WORLD_ID == 1
            // A soft toe and per-channel shoulder, with neutral eye-comfortable midtones.
            float agY = getLuminance(agScene);
            vec3 agShoulder = agScene * (1.06 * agScene + 0.245) / (agScene * (agScene + 0.68) + 0.23);
            vec3 agFilm = mix(agScene / (agY + 0.92),agShoulder,0.64+0.31*smoothstep(0.1,1.5,agY));
            agFilm *= mix(vec3(0.985,0.995,1.015),vec3(1.008,1.00,0.990),smoothstep(0.03,0.55,agY));
            postColOut = mix(vvBaseTone,agFilm, min(1.0,VV_FILM));
            postColOut = mix(postColOut,agShoulder,max(0.0,VV_FILM-1.0));
        #else
            postColOut = vvBaseTone;
        #endif

        // Gamma correction
        postColOut = toSRGB(clamp(postColOut,vec3(0.000001),vec3(1.0)));

        // Contrast and saturation (compile-time no-op when 1.00)
        if(CONTRAST != 1.0) postColOut = contrast(postColOut, CONTRAST);
        if(SATURATION != 1.0) postColOut = saturation(postColOut, SATURATION);

        // Apply dithering to break postColOut banding
        postColOut += (texelFetch(noisetex, screenTexelCoord & 255, 0).x - 0.5) * 0.00392156863;
    }
#endif