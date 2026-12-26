#ifdef WORLD_AETHER
#endif

// Round sun and moon
float getSunMoonShape(in float skyPosZ){
    return min(1.0, exp2((WORLD_SUN_MOON_SIZE - sqrt(1.0 - skyPosZ * skyPosZ)) * 256.0));
}

// Default sun and moon
float getSunMoonShape(in vec2 skyPos){
    float agBox = max(abs(skyPos.x), abs(skyPos.y));
    return saturate(exp2((WORLD_SUN_MOON_SIZE * 0.88 - agBox) * 512.0));
}

#if CLOUD_TYPE != 0 && !defined FORCE_DISABLE_CLOUDS && defined WORLD_LIGHT
    // Depth size / cloud steps
    const uint skyBoxCloudSteps = uint(SKYBOX_CLOUD_STEPS);
    const float cloudStepSize = 1.0 / skyBoxCloudSteps;
    const float depthSize = SKYBOX_CLOUD_DEPTH * cloudStepSize;

    vec2 cloudParallaxDynamic(in vec2 start, in vec2 cameraPos){
        // Apply depth size
        vec2 end = start * depthSize;

        // Scales and moves the clouds based on world position
        start += cameraPos * 0.0625;

        vec2 cloudData = vec2(0);
        for(uint i = 1u; i <= skyBoxCloudSteps; i++){
            vec2 cloudMap = texelFetch(colortex0, ivec2(start) & 255, 0).xy;
            if(cloudMap.x > 0.5) cloudData.x = i;
            if(cloudMap.y > 0.5) cloudData.y = i;
            start -= end;
        }

        return cloudData;
    }

    // Sky clouds render
    vec3 getSkyClouds(in vec3 nEyePlayerPos, in vec3 currSkyCol){
        float cloudHeightFade = nEyePlayerPos.y - 0.1;

        #ifdef FORCE_DISABLE_WEATHER
            cloudHeightFade *= 6.0;
        #else
            cloudHeightFade -= rainStrength * 0.2;
            cloudHeightFade *= 6.0 - rainStrength * 5.0;
        #endif

        if(cloudHeightFade <= 0) return currSkyCol;
        if(cloudHeightFade > 1) cloudHeightFade = 1.0;

        vec2 planeUv = nEyePlayerPos.xz * (6.0 / nEyePlayerPos.y);

        vec2 planePos = vec2(cameraPosition.x + fragmentFrameTime, cameraPosition.z);

        vec2 cloudData = cloudParallaxDynamic(planeUv, planePos);

        #ifdef DOUBLE_LAYERED_CLOUDS
            cloudData = max(cloudParallaxDynamic(planeUv * 2.0, planePos).yx * 0.25, cloudData);
        #endif

        #ifdef DYNAMIC_CLOUDS
            float fadeTime = saturate(sin(fragmentFrameTime * FADE_SPEED) * 0.8 + 0.5);

            float clouds = mix(mix(cloudData.x, cloudData.y, fadeTime), max(cloudData.x, cloudData.y), rainStrength);
        #else
            float clouds = mix(cloudData.x, max(cloudData.x, cloudData.y), rainStrength);
        #endif

        clouds *= cloudHeightFade * cloudStepSize;

        #ifdef FORCE_DISABLE_DAY_CYCLE
            currSkyCol += lightCol * clouds;
        #else
            currSkyCol += mix(moonCol, sunCol, dayCycleAdjust) * clouds;
        #endif

        return currSkyCol;
    }

#endif

#if WORLD_ID == -1
    uniform float agNWastes;
    uniform float agNWarped;
    uniform float agNCrimson;
    uniform float agNSoul;
    uniform float agNBasalt;
#endif

vec3 getSkyBasic(in float nEyePlayerPosY, in float skyPosZ){
    // Apply ambient lighting with sky col (not realistic I know)
    #if WORLD_ID == 1
        vec3 currSkyCol = skyCol + toLinear(nightVision * 0.5);
    #elif WORLD_ID == 0 && !defined FORCE_DISABLE_DAY_CYCLE
        vec3 currSkyCol = skyCol + toLinear(AMBIENT_LIGHTING * smoothstep(0.15, 0.90, dayCycle) + nightVision * 0.5);
    #else
        vec3 currSkyCol = skyCol + toLinear(AMBIENT_LIGHTING + nightVision * 0.5);
    #endif

    #ifdef WORLD_SKY_GROUND
        // currSkyCol.rg *= smoothen(saturate(1.0 + nEyePlayerPosY * 4.0));
        // if(nEyePlayerPosY < 0) currSkyCol *= smoothen(max(1.0 + nEyePlayerPosY / max(skyCol, 0.25), vec3(0.25)));
        if(nEyePlayerPosY < 0 && isEyeInWater == 0) currSkyCol *= exp2(-(nEyePlayerPosY * nEyePlayerPosY * 8.0) / max(skyCol * skyCol, vec3(0.125)));
    #endif

    #if defined WORLD_LIGHT && WORLD_SUN_MOON == 1
        #ifdef FORCE_DISABLE_DAY_CYCLE
            if(skyPosZ > 0) currSkyCol += lightCol * pow(skyPosZ * skyPosZ, abs(nEyePlayerPosY) + 1.0);
        #else
            float lightDiffuse = pow(skyPosZ * skyPosZ, abs(nEyePlayerPosY) + 1.0);
            float diffuseCycleAdjust = dayCycleAdjust * lightDiffuse;
            currSkyCol += skyPosZ > 0 ? sunCol * diffuseCycleAdjust : moonCol * (lightDiffuse * lightDiffuse * 0.28 * (1.0 - dayCycleAdjust));
        #endif
    #endif

    #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && !defined FORCE_DISABLE_DAY_CYCLE
        float agHorizon = exp2(-abs(nEyePlayerPosY)*4.2);
        float agSunset = squared(1.0 - abs(dayCycle - 1.0));
        float agForward = saturate(skyPosZ * 0.5 + 0.5);
        float agLight = saturate(dayCycle * 0.72);
        vec3 agHaze = mix(vec3(0.006,0.011,0.025),vec3(0.64,0.79,1.00),agLight);
        agHaze = mix(agHaze,vec3(1.22,0.44,0.20),agSunset*(0.24+0.76*agForward));
        currSkyCol = mix(currSkyCol,agHaze,0.61*agHorizon);
        currSkyCol += sunCol * (squared(squared(agForward)) * agHorizon * dayCycleAdjust * 0.19);
        vec3 agCloudy = mix(vec3(0.008,0.011,0.017),vec3(0.38,0.425,0.485),agLight);
        currSkyCol = mix(currSkyCol,agCloudy*(0.67+0.42*agHorizon),rainStrength*0.81);
        float agNight = 1.0 - smoothstep(0.05, 0.85, dayCycle);
        currSkyCol *= mix(1.0, 0.36, smoothstep(0.0, 0.65, nEyePlayerPosY) * agNight);
    #elif WORLD_ID == -1
        // Vesperveil 5-biome Nether fog palette with subtle lava-below / dark-ceiling gradient.
        float agNSum = agNWastes + agNWarped + agNCrimson + agNSoul + agNBasalt;
        float agNW = agNSum > 0.001 ? agNWastes / agNSum : 1.0;
        float agNWa = agNSum > 0.001 ? agNWarped / agNSum : 0.0;
        float agNC = agNSum > 0.001 ? agNCrimson / agNSum : 0.0;
        float agNS = agNSum > 0.001 ? agNSoul / agNSum : 0.0;
        float agNB = agNSum > 0.001 ? agNBasalt / agNSum : 0.0;
        vec3 agNFogBase = agNW * vec3(0.45, 0.110, 0.020)
            + agNWa * vec3(0.028, 0.185, 0.175)
            + agNC * vec3(0.27, 0.036, 0.018)
            + agNS * vec3(0.024, 0.078, 0.100)
            + agNB * vec3(0.22, 0.215, 0.220);
        float agNVert = mix(1.20, 0.64, smoothstep(-0.35, 0.55, nEyePlayerPosY));
        currSkyCol = agNFogBase * agNVert + vec3(0.032, 0.010, 0.003) * (agNW + agNC * 0.5) * smoothstep(0.15, -0.55, nEyePlayerPosY);
    #endif
    currSkyCol += lightningFlash;

    return currSkyCol;
}

// Sky half render
vec3 getSkyHalf(in vec3 nEyePlayerPos, in vec3 skyPos, in vec3 currSkyCol){
    #if (defined WORLD_AETHER && defined WORLD_LIGHT) || defined WORLD_STARS
        // Scaled by noise resolution
        vec2 skyCoordScale = skyPos.xy * 256.0;
    #endif

    #if defined WORLD_AETHER && defined WORLD_LIGHT
        int aetherAnimationSpeed = int(fragmentFrameTime * 8.0);

        // Looks complex, but all it does is move the noise texture in 3 different directions
        ivec2 aetherTexelCoord0 = ivec2(255 - skyCoordScale - aetherAnimationSpeed) & 255;
        ivec2 aetherTexelCoord1 = ivec2(aetherTexelCoord0.x, int(skyCoordScale.y - aetherAnimationSpeed) & 255);
        ivec2 aetherTexelCoord2 = ivec2(int(skyCoordScale.x - aetherAnimationSpeed) & 255, aetherTexelCoord0.y);

        vec3 aetherNoise = vec3(texelFetch(noisetex, aetherTexelCoord0, 0).z,
            texelFetch(noisetex, aetherTexelCoord1, 0).z,
            texelFetch(noisetex, aetherTexelCoord2, 0).z);

        currSkyCol += exp2(-abs(nEyePlayerPos.y) * 8.0) * cubed(aetherNoise * lightCol + sumOf(aetherNoise) * 0.66666666) * lightCol;
    #endif

    #if defined WORLD_STARS && WORLD_ID == 1
        // Tilted indigo-violet deep-space nebula band.
        vec3 agNebAxis = vec3(0.32, 0.86, 0.39);
        float agBand = exp2(-abs(dot(nEyePlayerPos, agNebAxis)) * 4.8);
        vec2 agNUv = vec2(atan(nEyePlayerPos.z, nEyePlayerPos.x) * 0.15915494 + 0.5, nEyePlayerPos.y * 0.5 + 0.5);
        float agN0 = textureLod(noisetex, agNUv * 2.0, 0).x;
        float agN1 = textureLod(noisetex, agNUv * 4.5 + vec2(0.37, 0.19), 0).y;
        vec3 agNeb = mix(vec3(0.007, 0.006, 0.022), vec3(0.028, 0.013, 0.048), agN0) * (agBand * (0.45 + 0.55 * agN1));
        currSkyCol = max(currSkyCol, vec3(0.0012, 0.0010, 0.004)) + agNeb;
        // Seamless 3D spherical starfield with warm-gold to ice-blue temperatures.
        vec3 agSP = nEyePlayerPos * 145.0;
        vec3 agSI = floor(agSP);
        vec3 agSF = agSP - agSI - 0.5;
        vec3 agH = fract(agSI * vec3(443.897, 441.423, 437.195));
        agH += dot(agH, agH.yzx + 19.19);
        vec2 agRand = fract((agH.xx + agH.yz) * agH.zy);
        float agStarMask = smoothstep(0.986, 0.999, agRand.x);
        float agStarDot = saturate(1.0 - dot(agSF, agSF) * 9.0);
        vec3 agStarCol = mix(vec3(1.00, 0.82, 0.58), vec3(0.72, 0.86, 1.00), agRand.y);
        currSkyCol += agStarCol * (agStarMask * agStarDot * agStarDot * (0.26 + 0.70 * agRand.y));
    #elif defined WORLD_STARS
        // Star field generation
        vec2 starData = texelFetch(noisetex, ivec2(skyCoordScale / (abs(skyPos.z) + sqrt(1.0 - skyPos.z * skyPos.z))) & 255, 0).xy;
        float stars = exp(starData.x * starData.y * 64.0 - 64.0);

        #ifdef FORCE_DISABLE_WEATHER
            currSkyCol += stars * WORLD_STARS;
        #else
            currSkyCol += (1.0 - rainStrength) * stars * WORLD_STARS;
        #endif
    #endif

    return currSkyCol;
}

vec3 getSkyFogRender(in vec3 nEyePlayerPos){
    // If player is in water, return nothing if it's not the sky
    if(isEyeInWater == 1) return vec3(0);
    // If player is in lava, return fog color
    if(isEyeInWater == 2) return fogColor;

    // Get sky pos by shadow model view
    vec3 skyPos = mat3(shadowModelView) * nEyePlayerPos;

    #if defined WORLD_LIGHT && !defined FORCE_DISABLE_DAY_CYCLE
        // Flip if the sun has gone below the horizon
        if(dayCycle < 1) skyPos.xz = -skyPos.xz;
    #endif

    // Get basic sky simple color
    vec3 currSkyCol = getSkyBasic(nEyePlayerPos.y, skyPos.z);
    
    #if defined WORLD_AETHER && defined WORLD_LIGHT
        // Scaled by noise resolution
        vec2 skyCoordScale = skyPos.xy * 256.0;

        int aetherAnimationSpeed = int(fragmentFrameTime * 8.0);

        // Looks complex, but all it does is move the noise texture in 3 different directions
        ivec2 aetherTexelCoord0 = ivec2(255 - skyCoordScale - aetherAnimationSpeed) & 255;
        ivec2 aetherTexelCoord1 = ivec2(aetherTexelCoord0.x, int(skyCoordScale.y - aetherAnimationSpeed) & 255);
        ivec2 aetherTexelCoord2 = ivec2(int(skyCoordScale.x - aetherAnimationSpeed) & 255, aetherTexelCoord0.y);

        vec3 aetherNoise = vec3(texelFetch(noisetex, aetherTexelCoord0, 0).z,
            texelFetch(noisetex, aetherTexelCoord1, 0).z,
            texelFetch(noisetex, aetherTexelCoord2, 0).z);

        currSkyCol += exp2(-abs(nEyePlayerPos.y) * 8.0) * cubed(aetherNoise * lightCol + sumOf(aetherNoise) * 0.66666666) * lightCol;
    #endif

    // Do a simple void gradient calculation
    #if WORLD_ID == 0
        return currSkyCol * smoothstep(0.01,0.69,eyeBrightFact + nEyePlayerPos.y * 0.12);
    #elif WORLD_ID == 1
        return currSkyCol * smoothstep(-0.35, 0.15, nEyePlayerPos.y);
    #else
        return currSkyCol * saturate(nEyePlayerPos.y + eyeBrightFact * 3.0 - 1.0);
    #endif
}

// Fog color render
vec3 getSkyFogRender(in vec3 nEyePlayerPos, in vec3 skyPos, in vec3 currSkyCol){
    // If player is in water, return nothing if it's not the sky
    if(isEyeInWater == 1) return vec3(0);
    // If player is in lava, return fog color
    if(isEyeInWater == 2) return fogColor;

    #if defined WORLD_AETHER && defined WORLD_LIGHT
        // Scaled by noise resolution
        vec2 skyCoordScale = skyPos.xy * 256.0;

        int aetherAnimationSpeed = int(fragmentFrameTime * 8.0);

        // Looks complex, but all it does is move the noise texture in 3 different directions
        ivec2 aetherTexelCoord0 = ivec2(255 - skyCoordScale - aetherAnimationSpeed) & 255;
        ivec2 aetherTexelCoord1 = ivec2(aetherTexelCoord0.x, int(skyCoordScale.y - aetherAnimationSpeed) & 255);
        ivec2 aetherTexelCoord2 = ivec2(int(skyCoordScale.x - aetherAnimationSpeed) & 255, aetherTexelCoord0.y);

        vec3 aetherNoise = vec3(texelFetch(noisetex, aetherTexelCoord0, 0).z,
            texelFetch(noisetex, aetherTexelCoord1, 0).z,
            texelFetch(noisetex, aetherTexelCoord2, 0).z);

        currSkyCol += exp2(-abs(nEyePlayerPos.y) * 8.0) * cubed(aetherNoise * lightCol + sumOf(aetherNoise) * 0.66666666) * lightCol;
    #endif

    // Do a simple void gradient calculation
    #if WORLD_ID == 0
        return currSkyCol * smoothstep(0.01,0.69,eyeBrightFact + nEyePlayerPos.y * 0.12);
    #elif WORLD_ID == 1
        return currSkyCol * smoothstep(-0.35, 0.15, nEyePlayerPos.y);
    #else
        return currSkyCol * saturate(nEyePlayerPos.y + eyeBrightFact * 3.0 - 1.0);
    #endif
}

// Sky reflection
vec3 getSkyReflection(in vec3 reflectViewDir){
    // If player is in lava, return fog color
    if(isEyeInWater == 2) return fogColor;

    vec3 reflectPlayerDir = mat3(gbufferModelViewInverse) * reflectViewDir;

    // Rotate normalized player position to shadow space
    vec3 skyPos = mat3(shadowModelView) * reflectPlayerDir;

    #if defined WORLD_LIGHT && !defined FORCE_DISABLE_DAY_CYCLE
        // Flip if the sun has gone below the horizon
        if(dayCycle < 1) skyPos.xz = -skyPos.xz;
    #endif

    vec3 finalCol = getSkyHalf(reflectPlayerDir, skyPos, getSkyBasic(reflectPlayerDir.y, skyPos.z));

    // Skybox clouds should render in reflections when volumetrics are on
    #if CLOUD_TYPE != 0 && !defined FORCE_DISABLE_CLOUDS && defined WORLD_LIGHT
        finalCol = getSkyClouds(reflectPlayerDir, finalCol);
    #endif

    // Do a simple void gradient calculation when underwater
    if(isEyeInWater == 1) return finalCol * max(0.0, reflectPlayerDir.y + eyeBrightFact - 1.0);

    #ifdef WORLD_LIGHT
        // Fake VL reflection
        const float fakeVLBrightness = VOLUMETRIC_LIGHTING_STRENGTH * 0.5;
        float VLBrightness = fakeVLBrightness * shdFade;

        if(reflectPlayerDir.y > 0){
            float heightFade = squared(squared(squared(1.0 - squared(reflectPlayerDir.y))));

            #ifndef FORCE_DISABLE_WEATHER
                heightFade += (1.0 - heightFade) * rainStrength * 0.5;
            #endif

            VLBrightness *= heightFade;
        }
        
        finalCol += lightCol * VLBrightness;
    #endif

    return finalCol * saturate(reflectPlayerDir.y + eyeBrightFact * 3.0 - 1.0);
}

// Full sky render
vec3 getFullSkyRender(in vec3 nEyePlayerPos, in vec3 skyPos, in vec3 currSkyCol){
    // If player is in lava, return fog color
    if(isEyeInWater == 2) return fogColor;

    #ifdef WORLD_LIGHT
        #if WORLD_SUN_MOON == 1 && SUN_MOON_TYPE != 2
            // If current world uses shader sun and moon but not vanilla sun and moon
            #if SUN_MOON_TYPE == 1
                float sunMoonShape = getSunMoonShape(skyPos.z) * sunMoonIntensitySqrd;
            #else
                float sunMoonShape = getSunMoonShape(skyPos.xy) * sunMoonIntensitySqrd;
            #endif

            #ifndef FORCE_DISABLE_WEATHER
                #ifdef FORCE_DISABLE_DAY_CYCLE
                    currSkyCol += sRGBLightCol * (sunMoonShape - rainStrength * sunMoonShape);
                #else
                    currSkyCol += (skyPos.z > 0 ? sRGBSunCol : sRGBMoonCol) * (sunMoonShape - rainStrength * sunMoonShape);
                #endif
            #endif
        #elif WORLD_SUN_MOON == 2
            // Draw deep-space nebula & stars first so planet and black hole occlude them cleanly.
            currSkyCol = getSkyHalf(nEyePlayerPos, skyPos, currSkyCol);
            vec3 agBhLightDir = vec3(shadowModelView[0].z, shadowModelView[1].z, shadowModelView[2].z);

            // Analytic ringed gas giant opposite the black hole.
            vec3 agPlDir = fastNormalize(vec3(-0.58, 0.46, -0.67));
            float agPlR = 0.155;
            vec3 agRingN = fastNormalize(vec3(0.18, 0.94, 0.28));
            float agPlB = dot(nEyePlayerPos, agPlDir);
            float agPlHitT = 1e6;
            if(agPlB > 0.55){
                // Back ring plane intersection check + sphere intersection.
                float agDen = dot(nEyePlayerPos, agRingN);
                float agRingT = -1.0;
                float agRingRad = 0.0;
                if(abs(agDen) > 0.001){
                    agRingT = dot(agPlDir, agRingN) / agDen;
                    if(agRingT > 0.0){
                        vec3 agRP = nEyePlayerPos * agRingT - agPlDir;
                        agRingRad = length(agRP) / agPlR;
                    }
                }
                float agDisc = agPlB * agPlB - (1.0 - agPlR * agPlR);
                bool agHitPl = agDisc > 0.0;
                if(agHitPl){
                    agPlHitT = agPlB - sqrt(agDisc);
                }
                // Back ring behind sphere
                if(agRingT > agPlHitT && agRingRad > 1.45 && agRingRad < 2.55){
                    vec3 agRP = nEyePlayerPos * agRingT - agPlDir;
                    float agBandP = 0.55 + 0.45 * sin(agRingRad * 38.0) * sin(agRingRad * 13.0 + 0.8);
                    float agGap = smoothstep(0.03, 0.09, abs(agRingRad - 2.02));
                    float agREdge = smoothstep(1.45, 1.56, agRingRad) * smoothstep(2.55, 2.38, agRingRad);
                    float agRA = agREdge * agGap * (0.22 + 0.48 * agBandP);
                    float agProj = dot(agRP, agBhLightDir);
                    float agPerp = length(agRP - agBhLightDir * agProj);
                    float agShd = (agProj < 0.0) ? smoothstep(agPlR * 0.92, agPlR * 1.08, agPerp) : 1.0;
                    vec3 agRCol = mix(vec3(0.55, 0.46, 0.38), vec3(0.92, 0.82, 0.68), agBandP) * (0.08 + 0.92 * agShd) * 0.58;
                    currSkyCol = mix(currSkyCol, agRCol, agRA);
                }
                // Planet sphere
                if(agHitPl){
                    vec3 agPN = fastNormalize(nEyePlayerPos * agPlHitT - agPlDir);
                    float agLat = dot(agPN, agRingN);
                    float agStr = 0.5 + 0.5 * sin(agLat * 19.0 + 0.4 * sin(agLat * 7.0));
                    vec3 agPAlb = mix(vec3(0.62, 0.52, 0.42), vec3(0.90, 0.81, 0.65), agStr);
                    float agNDL = smoothstep(-0.08, 0.65, dot(agPN, agBhLightDir));
                    float agRShd = 1.0;
                    float agLDen = dot(agBhLightDir, agRingN);
                    if(abs(agLDen) > 0.001){
                        float agLT = -dot(agPN * agPlR, agRingN) / agLDen;
                        if(agLT > 0.0){
                            float agLR = length(agPN * agPlR + agBhLightDir * agLT) / agPlR;
                            if(agLR > 1.45 && agLR < 2.55) agRShd = 1.0 - 0.55 * smoothstep(1.45, 1.56, agLR) * smoothstep(2.55, 2.38, agLR);
                        }
                    }
                    float agRim = pow(1.0 - saturate(dot(agPN, -nEyePlayerPos)), 3.0);
                    vec3 agPCol = (agPAlb * (agNDL * agRShd * 0.95 + vec3(0.035, 0.030, 0.068)) + vec3(0.28, 0.25, 0.42) * (agRim * (0.20 + 0.65 * agNDL))) * 0.58;
                    currSkyCol = agPCol;
                }
                // Front ring in front of sphere
                if(agRingT > 0.0 && agRingT <= agPlHitT && agRingRad > 1.45 && agRingRad < 2.55){
                    vec3 agRP = nEyePlayerPos * agRingT - agPlDir;
                    float agBandP = 0.55 + 0.45 * sin(agRingRad * 38.0) * sin(agRingRad * 13.0 + 0.8);
                    float agGap = smoothstep(0.03, 0.09, abs(agRingRad - 2.02));
                    float agREdge = smoothstep(1.45, 1.56, agRingRad) * smoothstep(2.55, 2.38, agRingRad);
                    float agRA = agREdge * agGap * (0.24 + 0.52 * agBandP);
                    float agProj = dot(agRP, agBhLightDir);
                    float agPerp = length(agRP - agBhLightDir * agProj);
                    float agShd = (agProj < 0.0) ? smoothstep(agPlR * 0.92, agPlR * 1.08, agPerp) : 1.0;
                    vec3 agRCol = mix(vec3(0.55, 0.46, 0.38), vec3(0.95, 0.85, 0.70), agBandP) * (0.08 + 0.92 * agShd) * 0.58;
                    currSkyCol = mix(currSkyCol, agRCol, agRA);
                }
            }

            // Lightweight Gargantua gravitational-lensing black hole (12 warped steps inside tight cone).
            vec3 agBhDir = fastNormalize(skyPos);
            if(agBhDir.z > 0.78){
                vec3 agRayP = vec3(0.0, 0.0, -6.2) + agBhDir * 1.4;
                vec3 agRayV = agBhDir;
                const mat3 agDiscRot = mat3(
                     0.9659,  0.0449, -0.2549,
                     0.0000,  0.9848,  0.1736,
                     0.2588, -0.1677,  0.9513
                );
                vec3 agBhCol = vec3(0.0);
                float agBhTrans = 1.0;
                float agMinR = 10.0;
                for(uint bi = 0u; bi < 12u; bi++){
                    float agR2 = dot(agRayP, agRayP);
                    float agR = sqrt(agR2);
                    agMinR = min(agMinR, agR);
                    if(agR < 0.72){ agBhTrans = 0.0; break; }
                    if(agR > 7.8 && dot(agRayP, agRayV) > 0.0) break;
                    // Gravitational bending toward singularity
                    agRayV = fastNormalize(agRayV - (agRayP / max(agR, 0.001)) * (0.185 / (agR2 + 0.01)));
                    agRayP += agRayV * 0.50;
                    vec3 agDP = agDiscRot * agRayP;
                    float agDR = length(agDP.xz);
                    float agDH = abs(agDP.y);
                    float agThick = 0.11 + 0.09 * saturate((agDR - 1.02) * 0.45);
                    if(agDR > 1.02 && agDR < 3.35 && agDH < agThick * 2.2){
                        float agRad = saturate((agDR - 1.02) / 2.33);
                        float agAng = atan(agDP.z, agDP.x) * 0.15915494 + 0.5;
                        vec2 agDUv = vec2(agAng * 2.0 + fragmentFrameTime * 0.035 + agRad * 0.6, agRad * 1.4);
                        float agFil = textureLod(noisetex, agDUv, 0).x;
                        float agDens = (1.0 - agRad) * smoothstep(0.0, 0.10, agRad) * smoothstep(agThick * 2.2, 0.0, agDH) * (0.40 + 1.15 * agFil * agFil);
                        vec3 agPCol = mix(vec3(0.90, 1.05, 1.45), vec3(1.40, 1.08, 0.68), smoothstep(0.0, 0.28, agRad));
                        agPCol = mix(agPCol, vec3(1.35, 0.52, 0.18), smoothstep(0.28, 0.92, agRad));
                        float agStepA = saturate(agDens * 0.58);
                        agBhCol += agPCol * (agBhTrans * agDens * 0.42);
                        agBhTrans *= (1.0 - agStepA);
                    }
                }
                // Crisp blue-white photon ring hugging the shadow edge
                if(agBhTrans > 0.02){
                    float agPhoton = exp2(-max(agMinR - 0.72, 0.0) * 18.0);
                    agBhCol += vec3(0.85, 1.00, 1.40) * (agPhoton * 0.52 * agBhTrans);
                }
                currSkyCol = currSkyCol * agBhTrans + agBhCol;
            }
        #endif
    #endif

    #if WORLD_SUN_MOON != 2
        // Combine sky box color and sky half color
        currSkyCol = getSkyHalf(nEyePlayerPos, skyPos, currSkyCol);
    #endif

    #if CLOUD_TYPE == 1 && !defined FORCE_DISABLE_CLOUDS && defined WORLD_LIGHT
        currSkyCol = getSkyClouds(nEyePlayerPos, currSkyCol);
    #endif

    // Do a simple void gradient calculation when underwater
    if(isEyeInWater == 1) return currSkyCol * saturate(nEyePlayerPos.y * 1.66666667 - 0.16666667);
    #if WORLD_ID == 0
        return currSkyCol * smoothstep(0.01,0.69,eyeBrightFact + nEyePlayerPos.y * 0.12);
    #elif WORLD_ID == 1
        return currSkyCol * smoothstep(-0.35, 0.15, nEyePlayerPos.y);
    #else
        return currSkyCol * saturate(nEyePlayerPos.y + eyeBrightFact * 3.0 - 1.0);
    #endif
}