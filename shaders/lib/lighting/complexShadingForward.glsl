uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
#if WORLD_ID == -1
    uniform float agNWastes;
    uniform float agNWarped;
    uniform float agNCrimson;
    uniform float agNSoul;
    uniform float agNBasalt;
#endif

vec3 complexShadingForward(in dataPBR material){
	// Get block light squared
	float blockLightSquared = squared(lmCoord.x);
	// Get sky light squared
	float skyLightSquared = squared(lmCoord.y);

	// Calculate sky diffusion first, begining with the sky itself
	// Occlude the appled sky and thunder flash calculation by sky light amount
	vec3 agSky = toLinear(SKY_COLOR_DATA_BLOCK);
    #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER
        float agUp = saturate(material.normal.y * 0.5 + 0.5);
        float agFace = 0.33 + 0.40 * agUp;
        vec3 agFill = agSky * agFace * vec3(1.03, 1.00, 0.90);
        // Subtle reflected ground colour for vertical and overhanging faces.
        agFill += dot(agSky,vec3(0.22,0.65,0.13)) * vec3(0.16,0.096,0.045) * (1.0 - agUp);
        agFill = mix(agFill, (agFill * vec3(0.50,0.55,0.60) + dot(agFill,vec3(.10,.17,.06)) * vec3(.88,.93,0.98)),rainStrength);
        // Keep a subtle moonlit floor so a darker night sky never crushes night terrain to pitch black.
        agFill = max(agFill, vec3(0.007, 0.011, 0.020) * (0.65 + 0.35 * agUp) * (1.0 - rainStrength * 0.25));
        agSky = mix(agSky, agFill, VV_FILL) * vvSkyTint;
    #elif WORLD_ID == -1
        // Vesperveil 5-biome Nether ambient tuned for crisp Fortresses & Bastions.
        float agNSum = agNWastes + agNWarped + agNCrimson + agNSoul + agNBasalt;
        float agNW = agNSum > 0.001 ? agNWastes / agNSum : 1.0;
        float agNWa = agNSum > 0.001 ? agNWarped / agNSum : 0.0;
        float agNC = agNSum > 0.001 ? agNCrimson / agNSum : 0.0;
        float agNS = agNSum > 0.001 ? agNSoul / agNSum : 0.0;
        float agNB = agNSum > 0.001 ? agNBasalt / agNSum : 0.0;
        vec3 agNLight = agNW * vec3(0.86, 0.34, 0.12)
            + agNWa * vec3(0.46, 0.58, 0.66)
            + agNC * vec3(0.88, 0.70, 0.50)
            + agNS * vec3(0.40, 0.52, 0.66)
            + agNB * vec3(1.10, 0.90, 0.74);
        float agNDir = dot(material.normal, vec3(0.45, 0.72, 0.52));
        float agNShade = 0.72 + 0.56 * saturate(agNDir * 0.5 + 0.5);
        float agNUp = saturate(material.normal.y * 0.5 + 0.5);
        vec3 agNFill = agNLight * (0.32 * agNShade) + vec3(0.052, 0.050, 0.060) + vec3(0.052, 0.018, 0.005) * (1.0 - agNUp) * (agNW + agNC * 0.5 + agNB * 0.6);
        agSky = mix(agSky * 0.45, agNFill, max(VV_FILL, 0.65));
    #elif WORLD_ID == 1
        // Restrained marine End fill for clear island silhouettes without glare.
        float agEUp = saturate(material.normal.y * 0.5 + 0.5);
        vec3 agEFill = max(agSky, vec3(0.006, 0.013, 0.021)) * (0.58 + 0.48 * agEUp);
        agEFill += vec3(0.003, 0.008, 0.014) * (1.0 - agEUp);
        // A copper horizon on south-facing stone, cool reflected light opposite.
        float facingDisk = dot(material.normal, vvAxis);
        agEFill += vec3(0.044,0.019,0.008) * max(facingDisk,0.0) * min(1.0, VV_DISK * 4.0);
        agEFill += vec3(0.005,0.022,0.031) * (0.42 + 0.58 * max(-facingDisk,0.0)) * VV_NEB_LIGHT;
        agSky = mix(agSky, agEFill, VV_FILL);
    #endif
    vec3 totalIllumination = (agSky + lightningFlash) * skyLightSquared;

	// Calculate ambient lightning
	#if WORLD_ID == 0
        totalIllumination += toLinear(AMBIENT_LIGHTING * mix(VV_CAVE, 1.0, skyLightSquared) + nightVision * 0.5) * vvSkyTint;
    #else
        totalIllumination += toLinear(AMBIENT_LIGHTING + nightVision * 0.5);
    #endif

	#if defined DIRECTIONAL_LIGHTMAPS && (defined TERRAIN || defined WATER)
		vec3 dirLightMapPos = fastNormalize(dFdx(vertexFeetPlayerPos) * dFdx(lmCoord.x) + dFdy(vertexFeetPlayerPos) * dFdy(lmCoord.x));
		float dirLightMap = min(1.0, max(0.0, dot(dirLightMapPos, material.normal)) * blockLightSquared * DIRECTIONAL_LIGHTMAP_STRENGTH + lmCoord.x);

		// Calculate block light
		totalIllumination += toLinear((float(material.emissive == 0) * 0.25 + 1.0) * squared(dirLightMap) * blockLightColor);
	#else
		// Calculate block light
		totalIllumination += toLinear((float(material.emissive == 0) * 0.25 + 1.0) * blockLightSquared * blockLightColor);
	#endif

	// Apply baked ambient occlussion
	#if WORLD_ID == 0
        // A broader, warm penumbra from the existing block light level.
        float agSpill = blockLightSquared * (1.0 - blockLightSquared);
        totalIllumination += toLinear(blockLightColor) * (agSpill * VV_LAMPS * (0.68 - 0.28 * skyLightSquared));
    #elif WORLD_ID == -1
        float agBL = 1.0 / squared(16.0 - 15.0 * lmCoord.x) + blockLightSquared * 0.05;
        agBL = saturate((agBL - 0.00390625) / 0.99609375);
        float agSpill = blockLightSquared * (1.0 - blockLightSquared);
        totalIllumination += toLinear(blockLightColor) * ((agBL * 2.60 + agSpill * 1.25) * VV_LAMPS);
    #endif
    #if !defined HAND && !defined HAND_WATER
        int agHeldLv = max(heldBlockLightValue, heldBlockLightValue2);
        if(agHeldLv > 0){
            vec3 agHeldVec = vertexFeetPlayerPos - vec3(0.0, 1.35, 0.0);
            float agHeldDist2 = dot(agHeldVec, agHeldVec);
            float agHeldRange = float(agHeldLv) * 1.15;
            float agHeldFade = saturate(1.0 - agHeldDist2 / (agHeldRange * agHeldRange));
            float agHeldFall = (agHeldFade * agHeldFade) / (agHeldDist2 * 0.16 + 1.0);
            vec3 agHeldDir = agHeldVec * inversesqrt(max(agHeldDist2, 0.0001));
            float agHeldN = 0.35 + 0.65 * saturate(dot(material.normal, -agHeldDir));
            float agHeldStr = (float(agHeldLv) * 0.06666667) * agHeldFall * agHeldN * VV_LAMPS;
            #if WORLD_ID == -1
                totalIllumination += toLinear(blockLightColor) * (agHeldStr * 2.10);
            #else
                totalIllumination += toLinear(blockLightColor) * (agHeldStr * 1.45);
            #endif
        }
    #endif
    #if WORLD_ID == -1
        totalIllumination *= mix(0.35, 1.0, material.ambient);
    #else
        totalIllumination *= material.ambient;
    #endif

	#ifdef WORLD_LIGHT
		// Get sRGB light color
		vec3 sRGBLightCol = LIGHT_COLOR_DATA_BLOCK0;

		float NLZ = dot(material.normal, vec3(shadowModelView[0].z, shadowModelView[1].z, shadowModelView[2].z));
		// also equivalent to:
		// vec3(0, 0, 1) * mat3(shadowModelView) = vec3(shadowModelView[0].z, shadowModelView[1].z, shadowModelView[2].z)
    	// shadowLightPosition is broken in other dimensions. The current is equivalent to:
    	// (mat3(gbufferModelViewInverse) * shadowLightPosition + gbufferModelViewInverse[3].xyz) * 0.01

		bool isShadow = NLZ > 0;
		bool isSubSurface = material.ss > 0;

		#if defined SHADOW_MAPPING && !defined DH_GBUFFERS
			vec3 shdCol = vec3(0);

			// If the area isn't shaded, apply shadow mapping
			if(isShadow || isSubSurface){
				// Cave light leak fix — compute factor first to skip shadow map lookups when zero.
				float shdFactor = shdFade;

				#if defined PARALLAX_OCCLUSION && defined PARALLAX_SHADOW
					shdFactor *= material.parallaxShd;
				#endif

				#if defined TERRAIN || defined WATER
					if(isEyeInWater == 0) shdFactor *= min(1.0, (lmCoord.y + eyeBrightFact) * 4.0);
				#endif

				if(shdFactor > 0.0001){
					vec3 feetPlayerPos = vertexFeetPlayerPos;

					#if WORLD_ID == 0 && (defined TERRAIN || defined WATER)
						float agDistRatio = dot(feetPlayerPos.xz, feetPlayerPos.xz) / (shadowDistance * shadowDistance);
						if(agDistRatio >= 1.0){
							shdCol = vec3(smoothstep(0.74, 1.0, lmCoord.y) * 0.88) * shdFactor;
						} else {
					#endif

					#ifdef ENTITIES
						// Fixes boats having water shadows inside them
						// Not the best fix for a water leak in a boat
						if(entityId == 10133) feetPlayerPos.y += 0.2;
					#endif

					// Get shadow pos
					vec3 shdPos = vec3(shadowProjection[0].x, shadowProjection[1].y, shadowProjection[2].z) * (mat3(shadowModelView) * feetPlayerPos + shadowModelView[3].xyz);
					shdPos.z += shadowProjection[3].z;

					// Apply shadow distortion and transform to shadow screen space
					shdPos = vec3(shdPos.xy / (length(shdPos.xy) * 2.0 + 0.2), shdPos.z * 0.1) + 0.5;

					// Items that are not subject to depth do not need a bias
					#if !defined HAND && !defined HAND_WATER
						const vec3 biasAdjustFactor = vec3(shadowMapPixelSize * 2.0, shadowMapPixelSize * 2.0, -0.00006103515625);

						float NLX = dot(material.normal, vec3(shadowModelView[0].x, shadowModelView[1].x, shadowModelView[2].x));
						float NLY = dot(material.normal, vec3(shadowModelView[0].y, shadowModelView[1].y, shadowModelView[2].y));

						shdPos += vec3(NLX, NLY, NLZ) * biasAdjustFactor;
					#endif

					// Sample shadows
					#ifdef SHADOW_FILTER
						#if ANTI_ALIASING >= 2
							float dither = fract(texelFetch(noisetex, ivec2(gl_FragCoord.xy) & 255, 0).x + frameFract);
						#else
							float dither = texelFetch(noisetex, ivec2(gl_FragCoord.xy) & 255, 0).x;
						#endif

						shdCol = getShdCol(shdPos, dither * TAU);
					#else
						shdCol = getShdCol(shdPos);
					#endif

					#if WORLD_ID == 0 && (defined TERRAIN || defined WATER)
						float agEdge = smoothstep(0.76, 1.0, agDistRatio);
						shdCol = mix(shdCol, vec3(smoothstep(0.74, 1.0, lmCoord.y) * 0.88), agEdge);
					#endif
					shdCol *= shdFactor;
					#if WORLD_ID == 0 && (defined TERRAIN || defined WATER)
						}
					#endif
				}
			}
		#else
			// Calculate fake shadows
			float shdCol = saturate(hermiteMix(0.9, 1.0, lmCoord.y)) * shdFade;

			#if defined PARALLAX_OCCLUSION && defined PARALLAX_SHADOW
				shdCol *= material.parallaxShd;
			#endif
		#endif

		float dirLight = isShadow ? NLZ : 0.0;

		#ifdef SUBSURFACE_SCATTERING
			// Diffuse with simple SS approximation
			if(isSubSurface) dirLight += (1.0 - dirLight) * material.ambient * material.ss * 0.5;
		#endif

		shdCol *= dirLight;

		#ifndef FORCE_DISABLE_WEATHER
			// Approximate rain diffusing light shadow
			#if WORLD_ID == 0
                float rainDiffuseAmount = rainStrength * 0.78;
                sRGBLightCol *= mix(vec3(1.0),vec3(.69,.76,.88),rainStrength);
            #else
                float rainDiffuseAmount = rainStrength * 0.5;
            #endif
			shdCol *= 1.0 - rainDiffuseAmount;

			shdCol += rainDiffuseAmount * material.ambient * skyLightSquared * (1.0 - shdFade);
		#endif

		// Calculate and add shadow diffuse
		totalIllumination += toLinear(sRGBLightCol) * shdCol;
	#endif

	// Get view direction
	vec3 viewDir = -fastNormalize(vertexFeetPlayerPos);

	// Modified version of BSL's reflection PBR calculation
	// vec3 fresnel = (F0 + (1.0 - F0) * cosTheta) * smoothness
	// Fresnel calculation derived and optimized from this equation
	float NV = dot(material.normal, viewDir);
	float envSmoothness = material.smoothness;
	#ifdef WATER
		// Water mixes the transmitted scene and reflection once, after alpha blending.
		if(vvWaterSurface()) envSmoothness = 0.0;
	#endif
	float smoothCosTheta = NV > 0 ? exp2(-9.28 * NV) * envSmoothness : envSmoothness;
	float oneMinusCosTheta = envSmoothness - smoothCosTheta;

	if(material.metallic <= 0.9) totalIllumination *= 1.0 - (smoothCosTheta + material.metallic * oneMinusCosTheta);
	else totalIllumination *= 1.0 - envSmoothness;

	// Apply emissives
	#if WORLD_ID == 0
        vec3 agEmission = vec3(1.0);
        // Preserve stained, redstone and cyan light sources. Warm only pale highlights.
        float agWarm = smoothstep(0.2,0.9,material.albedo.r) * saturate(material.albedo.g * 2.5);
        agEmission += vec3(0.14, -0.065,-0.23) * (agWarm * VV_LAMPS);
        totalIllumination += agEmission * (material.emissive * EMISSIVE_INTENSITY);
    #elif WORLD_ID == -1
        // Tame Nether lava/glowstone emission so orange-red texture stays rich instead of blowing out white.
        totalIllumination += material.emissive * min(float(EMISSIVE_INTENSITY), 1.75);
    #else
        totalIllumination += material.emissive * EMISSIVE_INTENSITY;
    #endif

	vec3 totalLighting = material.albedo.rgb * totalIllumination;

	#if defined WORLD_LIGHT && defined SPECULAR_HIGHLIGHTS
		#ifndef FORCE_DISABLE_WEATHER
			if(isShadow && rainStrength < 0.999 && sumOf(vec3(shdCol)) > 0.0001){
		#else
			if(isShadow && sumOf(vec3(shdCol)) > 0.0001){
		#endif
			// Get specular GGX
			float highlightSmoothness = material.smoothness;
			#if defined TERRAIN && PBR_MODE == 1
				highlightSmoothness = max(highlightSmoothness, material.minHighlightSmoothness);
			#endif
			#ifdef WATER
				if(vvWaterSurface()) highlightSmoothness *= 0.86;
			#endif
			vec3 specCol = getSpecularBRDF(viewDir, material.normal, material.albedo.rgb, NLZ, NV, material.metallic, highlightSmoothness);
			#ifdef WATER
				// Roll off the sun's peak without clipping individual color channels.
				if(vvWaterSurface()) specCol *= VV_REFLECT / (1.0 + 0.70 * maxOf(specCol));
			#endif
			totalLighting += specCol * shdCol * sRGBLightCol;
		}
	#endif

	return totalLighting;
}