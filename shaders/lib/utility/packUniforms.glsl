// Iris 1.4.5 on Minecraft 1.16.5 does not evaluate the pack's custom
// uniforms in shaders.properties. Keep the same interface for every pass.
#if MC_VERSION == 11605
    // No custom biome variables are available on this path.
    #undef VV_BIOMES

    uniform int frameCounter;
    uniform float frameTimeCounter;
    uniform float sunAngle;
    uniform vec4 lightningBoltPosition;
    uniform vec3 previousCameraPosition;

    #if defined COMPOSITE1 && defined VERTEX
        uniform vec3 cameraPosition;
    #endif
    #if defined DEFERRED1 || defined COMPOSITE0
        uniform float far;
        uniform float blindness;
    #endif
    #if !defined COMPOSITE3 && !defined FINAL
        uniform float viewWidth;
        uniform float viewHeight;
    #endif
    #ifndef ARMOR_GLINT
        uniform ivec2 eyeBrightnessSmooth;
    #endif

    #define camPosDelta (cameraPosition - previousCameraPosition)
    #define borderFar max(far, 1.0)
    #define volumetricCloudFar (borderFar * 8.0 * (1.0 - rainStrength * 0.5))
    #define effectFactor blindness
    #define eyeSkylight (float(eyeBrightnessSmooth.y) / 240.0)
    #define lightningFlash lightningBoltPosition.w

    #define pixelWidth (1.0 / viewWidth)
    #define pixelHeight (1.0 / viewHeight)
    #define frameMod (frameCounter % 8)
    #define frameFract (float(frameMod) * 0.20225425)

    #if TIMELAPSE_MODE != 0
        uniform int worldTime;
        #define fragmentFrameTime (float(worldTime) / 24.0)
    #else
        #define fragmentFrameTime frameTimeCounter
    #endif
    #if TIMELAPSE_MODE == 2
        #define vertexFrameTime (fragmentFrameTime)
    #else
        #define vertexFrameTime (frameTimeCounter)
    #endif

    #define vvSunHeight sin(sunAngle * TAU)
    #define dayCycle (1.0 + vvSunHeight)
    #define dayCycleAdjust clamp(dayCycle - 0.5, 0.0, 1.0)
    #define twilightPhase smoothstep(0.0, 1.0, abs(vvSunHeight))

    // No darkness effect or interpolated Nether biome weights in this loader.
    const float darknessLightFactor = 0.0;
    const float darknessFactor = 0.0;
    const float agNWastes = 1.0;
    const float agNWarped = 0.0;
    const float agNCrimson = 0.0;
    const float agNSoul = 0.0;
    const float agNBasalt = 0.0;
#else
    uniform vec3 camPosDelta;
    uniform float borderFar;
    uniform float volumetricCloudFar;
    uniform float effectFactor;
    uniform float eyeSkylight;
    uniform float lightningFlash;
    uniform float pixelWidth;
    uniform float pixelHeight;
    uniform int frameMod;
    uniform float frameFract;
    uniform float vertexFrameTime;
    uniform float fragmentFrameTime;
    uniform float dayCycle;
    uniform float dayCycleAdjust;
    uniform float twilightPhase;
    uniform float darknessLightFactor;
    uniform float darknessFactor;
    uniform float agNWastes;
    uniform float agNWarped;
    uniform float agNCrimson;
    uniform float agNSoul;
    uniform float agNBasalt;
#endif
