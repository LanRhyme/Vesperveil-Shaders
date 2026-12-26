#define VOLUMETRIC_LIGHT_STEPS uint(VV_STEPS)

const float volumetricStepsInverse = 1.0 / VOLUMETRIC_LIGHT_STEPS;

vec3 getVolumetricLight(in vec3 nFeetPlayerPos, in float feetPlayerDist, in float fogFactor, in float borderFog, in float dither, in bool isSky){
	float totalFogDensity = FOG_TOTAL_DENSITY;

	#ifdef FORCE_DISABLE_WEATHER
		if(isEyeInWater != 0) totalFogDensity *= TAU;
    #else
		totalFogDensity *= isEyeInWater == 0 ? (rainStrength * PI + 1.0) : TAU;
    #endif

	float heightFade = 1.0;
    #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER
        if(isEyeInWater == 0) totalFogDensity *= (1.0 - 0.30 * rainStrength);
    #endif

	// Fade VL, but do not apply to underwater VL
	if(isEyeInWater == 0 && nFeetPlayerPos.y > 0){
		heightFade = squared(squared(1.0 - squared(nFeetPlayerPos.y)));
		if(isSky) heightFade *= heightFade;

		#ifndef WORLD_CUSTOM_SKYLIGHT
			#ifndef FORCE_DISABLE_WEATHER
				heightFade += (1.0 - heightFade) * max(1.0 - eyeBrightFact, rainStrength * 0.5);
			#else
				heightFade += (1.0 - heightFade) * (1.0 - eyeBrightFact);
			#endif
		#endif
	}

	float volumetricFogDensity = 1.0 - exp2(-feetPlayerDist * totalFogDensity);
	volumetricFogDensity = (volumetricFogDensity - fogFactor) * VOLUMETRIC_LIGHTING_STRENGTH + fogFactor;

	// Border fog
	#ifdef BORDER_FOG
		volumetricFogDensity = (volumetricFogDensity - 1.0) * borderFog + 1.0;
	#endif

	#if defined VOLUMETRIC_LIGHTING && defined SHADOW_MAPPING
		vec3 agShdDir = vec3(shadowProjection[0].x, shadowProjection[1].y, shadowProjection[2].z) * (mat3(shadowModelView) * nFeetPlayerPos);
		float agMaxD = min(min(borderFar, shadowDistance), feetPlayerDist);
		vec3 agShdCam = vec3(shadowProjection[0].x, shadowProjection[1].y, shadowProjection[2].z) * shadowModelView[3].xyz;
		agShdCam.z += shadowProjection[3].z;
		vec3 volumeData = vec3(0);
		#if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && !defined FORCE_DISABLE_DAY_CYCLE
			float agDuskW = 1.0 - abs(dayCycle - 1.0);
			float agNightW = 1.0 - smoothstep(0.10, 0.85, dayCycle);
			float agMistTime = (max(agDuskW * 1.15 * VV_DAWN + agNightW * 0.42 * VV_NIGHT, rainStrength * 1.10 * VV_RAIN_FOG) + 0.16) * VV_HAZE;
			vec2 agWind = vec2(fragmentFrameTime * 0.008, fragmentFrameTime * 0.005);
			float agMistSky = 0.0;
		#endif
		for(uint i = 0u; i < VOLUMETRIC_LIGHT_STEPS; i++){
			// Keep both ends of the ray covered as the dither rotates.
            float agT = (float(i) + mix(0.5, dither, 0.90)) * volumetricStepsInverse;
			float agDist = agT * (0.56 + 0.44 * agT) * agMaxD;
			vec3 sp = agShdCam + agShdDir * agDist;
			vec3 agShd = getShdCol(vec3(sp.xy / (length(sp.xy) * 2.0 + 0.2), sp.z * 0.1) + 0.5);
			#if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && !defined FORCE_DISABLE_DAY_CYCLE
				if(isEyeInWater == 0){
					vec3 agWP = cameraPosition + nFeetPlayerPos * agDist;
					float agH = exp2(min((92.0 - agWP.y) * 0.055, 0.25));
					float agN = textureLod(noisetex, agWP.xz * 0.010 + agWind + vec2(agWP.y * 0.005), 0).z;
					float agMist = smoothstep(0.14, 0.52, agN) * agH * agMistTime;
					volumeData += agShd * (1.0 + agMist * 0.80);
					agMistSky += agMist * (mix(0.60, 0.35 + 0.65 * agShd.x, shdFade));
				} else volumeData += agShd;
			#else
				volumeData += agShd;
			#endif
		}
		
		#if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && !defined FORCE_DISABLE_DAY_CYCLE
            if(isEyeInWater == 0){
                float agFwd = saturate(dot(nFeetPlayerPos, vec3(shadowModelView[0].z, shadowModelView[1].z, shadowModelView[2].z)));
                float agPhase = 0.78 + VV_PHASE * 1.15 * squared(agFwd) * (0.45 + 0.55 * agFwd);
                agPhase = mix(agPhase, 0.85 + 0.55 * agFwd, rainStrength * 0.70);
                // Fade directional scattering on both sides of the shadow camera flip.
                // Ambient mist remains visible even at the horizon.
                volumeData *= agPhase * shdFade * VV_SHAFT * (1.0 - rainStrength * 0.35);
                vec3 agShaft = volumeData * lightCol * (min(1.0, VOLUMETRIC_LIGHTING_STRENGTH) * squared(heightFade) * volumetricFogDensity * volumetricStepsInverse);
                return agShaft + skyCol * (agMistSky * volumetricStepsInverse * volumetricFogDensity * 0.20 * eyeBrightFact * (1.0 - agNightW * 0.55));
            }
        #elif WORLD_ID == 1
            // Keep End vacuum free of washed-out volumetric haze.
            volumeData *= 0.12;
        #endif
        return volumeData * lightCol * (min(1.0, VOLUMETRIC_LIGHTING_STRENGTH + VOLUMETRIC_LIGHTING_STRENGTH * isEyeInWater) * squared(heightFade) * volumetricFogDensity * volumetricStepsInverse);
	#else
		if(isEyeInWater == 1) return lightCol * toLinear(fogColor) * (min(1.0, VOLUMETRIC_LIGHTING_STRENGTH * 2.0) * volumetricFogDensity);
		#ifdef WORLD_CUSTOM_SKYLIGHT
			#if WORLD_ID == 1
                else return lightCol * (volumetricFogDensity * VOLUMETRIC_LIGHTING_STRENGTH * 0.12);
            #else
                else return lightCol * (volumetricFogDensity * VOLUMETRIC_LIGHTING_STRENGTH);
            #endif
		#else
			else return lightCol * (squared(eyeBrightFact) * volumetricFogDensity * VOLUMETRIC_LIGHTING_STRENGTH);
		#endif
	#endif
}