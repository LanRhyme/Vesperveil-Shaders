/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// Buffer features: Temporal Anti-Aliasing (TAA)

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    noperspective out vec2 texCoord;
    #if ANTI_ALIASING >= 2
        flat out mat3 agCurToPrevRot;
        flat out vec3 agCurToPrevHand;
        flat out vec3 agCurToPrevWorld;
        uniform vec3 camPosDelta;
        uniform mat4 gbufferModelViewInverse;
        uniform mat4 gbufferPreviousModelView;
    #endif
    #if (((defined SSR || defined SSGI) && defined PREVIOUS_FRAME) || ANTI_ALIASING >= 2) && defined AUTO_EXPOSURE
        flat out float agPrevExpA;
        uniform sampler2D colortex5;
    #endif

    void main(){
        // Get buffer texture coordinates
        texCoord = gl_MultiTexCoord0.xy;
        #if ANTI_ALIASING >= 2
            mat3 prevMV3 = mat3(gbufferPreviousModelView);
            agCurToPrevRot = prevMV3 * mat3(gbufferModelViewInverse);
            agCurToPrevHand = prevMV3 * gbufferModelViewInverse[3].xyz + gbufferPreviousModelView[3].xyz;
            agCurToPrevWorld = agCurToPrevHand + prevMV3 * camPosDelta;
        #endif
        #if (((defined SSR || defined SSGI) && defined PREVIOUS_FRAME) || ANTI_ALIASING >= 2) && defined AUTO_EXPOSURE
            agPrevExpA = texelFetch(colortex5, ivec2(0), 0).a;
        #endif

        gl_Position = vec4(gl_Vertex.xy * 2.0 - 1.0, 0, 1);
    }
#endif

/// -------------------------------- /// Fragment Shader /// -------------------------------- ///

#ifdef FRAGMENT
    /* RENDERTARGETS: 4 */
    layout(location = 0) out vec3 sceneColOut; // colortex4

    #if (defined PREVIOUS_FRAME && (defined SSR || defined SSGI)) || ANTI_ALIASING >= 2
        /* RENDERTARGETS: 4,5 */
        #ifdef AUTO_EXPOSURE
            out vec4 temporalDataOut; // colortex5
        #else
            out vec3 temporalDataOut; // colortex5
        #endif
    #endif

    noperspective in vec2 texCoord;
    #if ANTI_ALIASING >= 2
        flat in mat3 agCurToPrevRot;
        flat in vec3 agCurToPrevHand;
        flat in vec3 agCurToPrevWorld;
    #endif
    #if (((defined SSR || defined SSGI) && defined PREVIOUS_FRAME) || ANTI_ALIASING >= 2) && defined AUTO_EXPOSURE
        flat in float agPrevExpA;
    #endif

    uniform sampler2D colortex4;

    #if (defined PREVIOUS_FRAME && (defined SSR || defined SSGI)) || ANTI_ALIASING >= 2
        uniform sampler2D colortex5;
    #endif

    #if ANTI_ALIASING >= 2
        uniform vec3 cameraPosition;
        uniform vec3 camPosDelta;

        uniform mat4 gbufferModelViewInverse;
        uniform mat4 gbufferPreviousModelView;

        uniform mat4 gbufferProjectionInverse;
        uniform mat4 gbufferPreviousProjection;

        uniform sampler2D depthtex0;

        #include "/lib/utility/projectionFunctions.glsl"
        #include "/lib/utility/prevProjectionFunctions.glsl"

        #include "/lib/antialiasing/taa.glsl"
    #endif

    void main(){
        #if ANTI_ALIASING >= 2
            sceneColOut = textureTAA(ivec2(gl_FragCoord.xy));
        #else
            sceneColOut = texelFetch(colortex4, ivec2(gl_FragCoord.xy), 0).rgb;
        #endif

        #if ((defined SSR || defined SSGI) && defined PREVIOUS_FRAME) || ANTI_ALIASING >= 2
            #ifdef AUTO_EXPOSURE
                temporalDataOut = vec4(sceneColOut, agPrevExpA);
            #else
                temporalDataOut = sceneColOut;
            #endif
        #endif
    }
#endif