// Modified Complementary border fog calculation, thanks Emin!
float getBorderFog(in float playerPosLength){
    return exp2(-exp2(playerPosLength / borderFar * 21.0 - 18.0));
}

// Ground fog calculation from this Stack Exchange post, variables has been renamed for their respective purpose
// https://www.bing.com/search?q=ground+fog+shader&qs=n&form=QBRE&sp=-1&lq=0&pq=&sc=0-0&sk=&cvid=CEF589A66F844D48A5D56923DDBF4540&ghsh=0&ghacc=0&ghpl=&ntref=1
float getAtmosphericFog(in float nPlayerPosY, in float worldPosY, in float playerPosLength, in float totalDensity, in float verticalFogDensity){
    if(abs(nPlayerPosY * playerPosLength * verticalFogDensity) < 0.0005)
        return 0.69314718 * totalDensity * playerPosLength * exp2(-worldPosY * verticalFogDensity);
    return (totalDensity / verticalFogDensity) * exp2(-worldPosY * verticalFogDensity) * (1.0 - exp2(-playerPosLength * nPlayerPosY * verticalFogDensity)) / nPlayerPosY;
}

float getFogFactor(in float viewDist, in float nEyePlayerPosY, in float worldPosY){
    #if WORLD_ID == 0 && !defined FORCE_DISABLE_WEATHER && !defined FORCE_DISABLE_DAY_CYCLE
    if(isEyeInWater == 0){
        float agD = max(viewDist-3.0,0.0);
        float agMid = worldPosY - 0.5 * viewDist * nEyePlayerPosY;
        float agLow = exp2(-max(agMid - 76.0, 0.0) * FOG_VERTICAL_DENSITY * 0.74);
        float agDusk = 1.0 - abs(dayCycle - 1.0);
        float agAir = (0.35 + 0.65 * agLow) * (0.63 + 0.30 * agDusk * VV_DAWN + 0.66 * rainStrength * VV_RAIN_FOG);
        agAir *= (1.0 + (VV_NIGHT - 1.0) * saturate(1.0 - dayCycle)) * vvFogGain;
        agAir *= (0.38 + 0.62 * eyeBrightFact) * GROUND_FOG_STRENGTH * 2.0 * VV_HAZE;
        return (1.0 - exp2(-agD * agAir * FOG_TOTAL_DENSITY)) * (0.64 + 0.15 * rainStrength);
    }
    #elif WORLD_ID == -1
    if(isEyeInWater == 0){
        float agND = max(viewDist - 3.0, 0.0);
        float agNLow = 1.0 + 0.35 * exp2(-max(worldPosY - 32.0, 0.0) * 0.05);
        float agNE = 1.0 - exp(-agND * 0.0105 * agNLow * VV_HAZE);
        return saturate(agNE * agNE * 0.92);
    }
    #endif
    #ifdef FORCE_DISABLE_WEATHER
        float verticalFogDensity = isEyeInWater == 0 ? FOG_VERTICAL_DENSITY : FOG_VERTICAL_DENSITY * 0.2;
        float totalFogDensity = isEyeInWater == 0 ? FOG_TOTAL_DENSITY : FOG_TOTAL_DENSITY * TAU;
    #else
        float verticalFogDensity = isEyeInWater == 0 ? FOG_VERTICAL_DENSITY - FOG_VERTICAL_DENSITY * rainStrength * 0.8 : FOG_VERTICAL_DENSITY * 0.2;
        float totalFogDensity = isEyeInWater == 0 ? FOG_TOTAL_DENSITY * (rainStrength * eyeBrightFact * PI + 1.0) : FOG_TOTAL_DENSITY * TAU;
    #endif

    // Return fog, need to cap world position to prevent further fogging
    return min(1.0, getAtmosphericFog(nEyePlayerPosY, max(0.0, worldPosY), viewDist, totalFogDensity, verticalFogDensity)) * min(1.0, GROUND_FOG_STRENGTH + GROUND_FOG_STRENGTH * isEyeInWater);
}

float getFogEffectFactor(in float viewDist){
    // Blindness fog
    return exp2(-viewDist * effectFactor);
}