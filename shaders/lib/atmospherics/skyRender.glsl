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
            currSkyCol += skyPosZ > 0 ? sunCol * diffuseCycleAdjust : moonCol * (lightDiffuse * lightDiffuse * VV_HALO * 0.28 * (1.0 - dayCycleAdjust));
        #endif
    #endif

    #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && !defined FORCE_DISABLE_DAY_CYCLE
        float agHorizon = exp2(-abs(nEyePlayerPosY)*4.2);
        float agSunset = squared(1.0 - abs(dayCycle - 1.0));
        float agForward = saturate(skyPosZ * 0.5 + 0.5);
        float agLight = saturate(dayCycle * 0.72);
        vec3 agHaze = mix(vec3(0.006,0.011,0.025),vec3(0.64,0.79,1.00),agLight);
        agHaze = mix(agHaze,vec3(1.22,0.44,0.20),agSunset*(0.24+0.76*agForward));
        agHaze *= vvSkyTint;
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
        currSkyCol = agNFogBase * agNVert + vec3(0.032, 0.010, 0.003) * (agNW + agNC * 0.5) * (1.0 - smoothstep(-0.55, 0.15, nEyePlayerPosY));
    #endif
    #if WORLD_ID == 1
        // Share the blue horizon with both transparent and opaque distance fog.
        currSkyCol += vec3(0.002,0.011,0.020) * exp2(-abs(nEyePlayerPosY) * 7.0);
    #endif
    currSkyCol += lightningFlash;

    return currSkyCol;
}

// Sky half render
#ifdef WORLD_STARS
    #include "/lib/atmospherics/starfield.glsl"
#endif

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
        float forward = dot(nEyePlayerPos, vvAxis);
        vec2 screen = vec2(-nEyePlayerPos.x, dot(nEyePlayerPos, vvUp));
        vec2 uv = screen / (max(forward, 0.001) * VV_BH);
        float radius = length(uv);
        // Skip every background and disk sample behind the event horizon.
        if(forward > 0.0 && radius < 0.156) return vec3(0.0);
        vec3 dir = nEyePlayerPos;
        if(forward > 0.0 && radius < 0.92){
            float bend = VV_LENS * (1.0 - smoothstep(0.18, 0.92, radius));
            float offset = 0.077 / max(radius - 0.086, 0.070);
            #if VV_SPACE_QUALITY == 2
                // Integrate a stronger deflection only near the photon orbit.
                float impact = radius;
                for(int stepIndex = 0; stepIndex < 4; ++stepIndex){
                    float gravity = 0.002 / (impact * impact + 0.006);
                    offset += gravity;
                    impact += 0.025 + gravity;
                }
            #endif
            float edgeFlow = exp2(-max(radius-0.158,0.0)*12.0);
            float orbit = atan(uv.y,uv.x) * 3.0 - fragmentFrameTime * 1.57079633;
            float shear = edgeFlow * sin(orbit + radius*32.0);
            float theta = (offset + 0.014*shear) * bend;
            vec3 tangent = normalize(vvAxis - forward * dir);
            tangent = normalize(tangent + cross(dir,tangent) * (0.065*shear));
            dir = dir * cos(theta) + tangent * sin(theta);
        }
        #ifdef VV_WHITE_HOLE
            vec4 outflow = vvOutflow(dir,fragmentFrameTime);
        #endif
        float cluster;
        vec3 gas = vvDeepSpace(dir, cluster);
        vec3 stars = vvStars(dir, cluster, fragmentFrameTime) * 1.55;
        #if VV_SPACE_QUALITY > 0
            stars += 0.88 * vvStars(dir * 1.57, 0.46 * cluster, fragmentFrameTime);
        #endif
        currSkyCol = max(currSkyCol, vec3(0.0007,0.0018,0.004)) + gas + stars;
        if(forward > 0.0 && radius < 0.90)
            currSkyCol = vvBlackHole(uv, currSkyCol, fragmentFrameTime);
        #ifdef VV_WHITE_HOLE
            currSkyCol = currSkyCol * (1.0-outflow.a) + outflow.rgb;
        #endif
    #elif defined WORLD_STARS && WORLD_ID == 0
        float night = (1.0 - smoothstep(0.20, 1.03, dayCycle)) * smoothstep(0.01, 0.27, nEyePlayerPos.y);
        #ifndef FORCE_DISABLE_WEATHER
            night *= 1.0 - rainStrength;
        #endif
        if(night > 0.001){
            float moon = smoothstep(-0.997, -0.88, skyPos.z);
            float belt = exp2(-abs(dot(skyPos, vec3(0.53, 0.31, 0.79))) * 10.0);
            vec2 uv = skyPos.xy + skyPos.z * vec2(0.32,-0.71);
            vec2 dust = textureLod(noisetex, uv * 0.105, 0).xy;
            float milk = belt * (0.18 + dust.x) * (1.0 - 0.74 * dust.y) * VV_GALAXY;
            vec3 stars = vvStars(skyPos, 1.0 + 1.8 * milk, fragmentFrameTime);
            currSkyCol += (stars + vec3(0.011,0.015,0.027) * milk) * (night * moon);
        }
    #elif defined WORLD_STARS
        currSkyCol += vvStars(skyPos, 1.0, fragmentFrameTime);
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
        return currSkyCol * smoothstep(-0.73, -0.06, nEyePlayerPos.y);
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
        return currSkyCol * smoothstep(-0.73, -0.06, nEyePlayerPos.y);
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
            currSkyCol = getSkyHalf(nEyePlayerPos, skyPos, currSkyCol);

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
        return currSkyCol * smoothstep(-0.73, -0.06, nEyePlayerPos.y);
    #else
        return currSkyCol * saturate(nEyePlayerPos.y + eyeBrightFact * 3.0 - 1.0);
    #endif
}