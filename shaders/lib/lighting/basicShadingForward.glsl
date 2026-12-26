vec3 basicShadingForward(in vec3 albedo){
	// Get sky light squared
	float skyLightSquared = squared(lmCoord.y);

	// Calculate sky diffusion first, begining with the sky itself
	// Occlude the appled sky and thunder flash calculation by sky light amount
	vec3 agBSky = toLinear(SKY_COLOR_DATA_BLOCK);
    #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER
        vec3 agBFill = agBSky * 0.56 * vec3(1.02, 1.00, 0.92);
        agBFill = mix(agBFill, agBFill * vec3(0.50, 0.55, 0.60) + dot(agBFill, vec3(.10, .17, .06)) * vec3(.88, .93, .98), rainStrength);
        agBSky = mix(agBSky, agBFill, VV_FILL);
    #endif
    vec3 totalDiffuse = (agBSky + lightningFlash) * skyLightSquared;

	// Calculate block light
	totalDiffuse += toLinear(squared(lmCoord.x) * blockLightColor * 1.25);

	// Calculate ambient lightning
	totalDiffuse += toLinear(nightVision * 0.5 + AMBIENT_LIGHTING);

	#ifdef WORLD_LIGHT
		#ifdef SHADOW_MAPPING
			// Apply shadow distortion and transform to shadow screen space
			vec3 shdPos = vec3(vertexShdPos.xy / (length(vertexShdPos.xy) * 2.0 + 0.2) + 0.5, vertexShdPos.z);

			// Sample shadows
			#ifdef SHADOW_FILTER
				#if ANTI_ALIASING >= 2
					float dither = fract(texelFetch(noisetex, ivec2(gl_FragCoord.xy) & 255, 0).x + frameFract);
				#else
					float dither = texelFetch(noisetex, ivec2(gl_FragCoord.xy) & 255, 0).x;
				#endif

				vec3 shdCol = getShdCol(shdPos, dither * TAU);
			#else
				vec3 shdCol = getShdCol(shdPos);
			#endif

			shdCol *= shdFade;
		#else
			// Sample fake shadows
			float shdCol = saturate(hermiteMix(0.9, 1.0, lmCoord.y)) * shdFade;
		#endif

		#ifndef FORCE_DISABLE_WEATHER
			// Approximate rain diffusing light shadow
			#if WORLD_ID == 0
                float rainDiffuseAmount = rainStrength * 0.78;
                shdCol *= 1.0 - rainDiffuseAmount;
                shdCol += rainStrength * 0.12 * skyLightSquared;
            #else
                float rainDiffuseAmount = rainStrength * 0.5;
                shdCol *= 1.0 - rainDiffuseAmount;
                shdCol += rainDiffuseAmount * skyLightSquared;
            #endif
		#endif

		// Calculate and add shadow diffuse
		#if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER
            totalDiffuse += shdCol * toLinear(LIGHT_COLOR_DATA_BLOCK0 * mix(vec3(1.0), vec3(.69, .76, .88), rainStrength));
        #else
            totalDiffuse += shdCol * toLinear(LIGHT_COLOR_DATA_BLOCK0);
        #endif
	#endif

	// Return final result
	return albedo.rgb * totalDiffuse;
}