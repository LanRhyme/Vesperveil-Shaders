vec3 complexShadingDeferred(in vec3 sceneCol, in vec3 screenPos, in vec3 viewPos, in vec3 normal, in vec3 albedo, in vec3 dither, in float viewDotInvSqrt, in vec3 materialData, in bool realSky){
	float metallic = materialData.x;
	float smoothness = materialData.y;
	#if defined ROUGH_REFLECTIONS || defined SSGI
		vec3 noiseUnitVector = generateUnitVector(dither.xy);
	#endif

	// Calculate SSGI
	#ifdef SSGI
		// Get SSGI screen coordinates
		vec3 SSGIcoord = rayTraceScene(screenPos, viewPos, generateCosineVector(normal, noiseUnitVector), dither.z);

		// If sky don't do SSGI
		#ifdef PREVIOUS_FRAME
			if(SSGIcoord.z > 0.5) sceneCol += albedo * textureLod(colortex5, getPrevScreenCoord(SSGIcoord.xy), 0).rgb;
		#else
			if(SSGIcoord.z > 0.5) sceneCol += albedo * textureLod(colortex4, SSGIcoord.xy, 0).rgb;
		#endif
	#endif

	// If smoothness is 0, return immediately
	#ifdef DEFERRED1
        if(smoothness < 0.16) return sceneCol;
    #else
        if(smoothness < 0.005) return sceneCol;
    #endif

	#ifdef ROUGH_REFLECTIONS
		// Rough the normals with noise
		normal = generateCosineVector(normal, noiseUnitVector * (squared(1.0 - smoothness) * 0.5));
	#endif

	vec3 nViewPos = viewPos * viewDotInvSqrt;

	// Get reflected view direction
	// reflect(direction, normal) = direction - 2.0 * dot(normal, direction) * normal
	float NV = dot(normal, -nViewPos);
	vec3 reflectViewDir = nViewPos + (2.0 * NV) * normal;

	// Calculate SSR and sky reflections
	#ifdef SSR
		// Get SSR screen coordinates
		vec3 SSRCoord = vec3(0.0);
        #ifdef DEFERRED1
            const bool agTrace = false;
        #else
            bool agTrace = smoothness > 0.48 && viewPos.z > -96.0 && NV > 0.0;
            if(agTrace) SSRCoord = rayTraceScene(screenPos, viewPos, reflectViewDir, dither.z);
        #endif

		#ifdef DISTANT_HORIZONS
			if(realSky) SSRCoord.z = 0.0;
		#endif

		// Fake reflections, also helps with improving reflection quality
		if(agTrace && SSRCoord.z < 0.5){
			// Using the original ray direction, get the reflected ray and increase its length
			vec3 reflectDirF = viewPos + reflectViewDir * borderFar;

			// This masks only the reflections in view
			if(reflectDirF.z < viewPos.z){
				vec3 SSRDH = getScreenPos(gbufferProjection, reflectDirF);
				if(SSRDH.x >= 0 && SSRDH.y >= 0 && SSRDH.x <= 1 && SSRDH.y <= 1 && getDepthTex(SSRDH.xy) != 1) SSRCoord = vec3(SSRDH.xy, 1);
			}
		}

		#ifdef PREVIOUS_FRAME
			// Get reflections and check for sky
			vec3 reflectCol = SSRCoord.z < 0.5 ? getSkyReflection(reflectViewDir) : mix(getSkyReflection(reflectViewDir), textureLod(colortex5, getPrevScreenCoord(SSRCoord.xy), 0).rgb, smoothstep(-96.0, -64.0, viewPos.z));
		#else
			// Get reflections and check for sky
			vec3 reflectCol = SSRCoord.z < 0.5 ? getSkyReflection(reflectViewDir) : mix(getSkyReflection(reflectViewDir), textureLod(colortex4, SSRCoord.xy, 0).rgb, smoothstep(-96.0, -64.0, viewPos.z));
		#endif
	#else
		vec3 reflectCol = getSkyReflection(reflectViewDir);
	#endif

	#ifdef COMPOSITE0
		// The water tag is 0.25 in RGB8. Use Schlick Fresnel for air to water.
		if(materialData.z < 0.375){
			float grazing = 1.0 - saturate(NV);
			float fresnel = mix(metallic, 1.0, squared(squared(grazing)) * grazing);
			// Compress bright sky radiance while retaining the color of darker reflections.
			reflectCol *= 0.68 / (1.0 + 0.95 * maxOf(reflectCol));
			return mix(sceneCol, reflectCol, saturate(VV_REFLECT * fresnel));
		}
	#endif

	// Modified version of BSL's reflection PBR calculation
	// vec3 fresnel = (F0 + (1.0 - F0) * cosTheta) * smoothness
	// Fresnel calculation derived and optimized from this equation
	#ifdef DEFERRED1
        #if WORLD_ID == -1
            reflectCol *= 0.95;
        #else
            reflectCol *= 0.55;
        #endif
    #endif
    float smoothCosTheta = NV > 0 ? exp2(-9.28 * NV) * smoothness : smoothness;
	float oneMinusCosTheta = smoothness - smoothCosTheta;

	if(metallic <= 0.9) return sceneCol + reflectCol * (smoothCosTheta + metallic * oneMinusCosTheta);
	return sceneCol + reflectCol * (smoothCosTheta + albedo * oneMinusCosTheta);
}