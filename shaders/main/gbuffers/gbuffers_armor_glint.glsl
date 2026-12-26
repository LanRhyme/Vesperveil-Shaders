/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// Buffer features: TAA jittering, direct shading, and world curvature

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    flat out float glintStrength;

    uniform ivec2 eyeBrightnessSmooth;
    #ifndef FORCE_DISABLE_DAY_CYCLE
        uniform float dayCycleAdjust;
    #endif

    out vec2 texCoord;

    #ifdef WORLD_CURVATURE
        uniform mat4 gbufferModelView;
        uniform mat4 gbufferModelViewInverse;

        uniform int renderStage;
    #endif

    #if ANTI_ALIASING == 2
        uniform int frameMod;

        uniform float pixelWidth;
        uniform float pixelHeight;

        #include "/lib/utility/taaJitter.glsl"
    #endif

    void main(){
        // Glint vertices lack a lightmap. Use the smoothed light at the camera.
        vec2 light = clamp(vec2(eyeBrightnessSmooth) / 240.0, 0.0, 1.0);
        float illumination = light.x * light.x * light.x;
        #ifndef FORCE_DISABLE_DAY_CYCLE
            // Open sky still reports full skylight at midnight.
            float sky = squared(light.y) * mix(0.05, 1.0, squared(dayCycleAdjust));
            illumination = max(illumination, sky);
        #endif
        glintStrength = squared(gl_Color.a) * VV_GLINT * mix(VV_GLINT_DARK, 1.0, illumination);

        // Get buffer texture coordinates
        texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;

        // Get vertex view position
        vec3 vertexViewPos = mat3(gl_ModelViewMatrix) * gl_Vertex.xyz + gl_ModelViewMatrix[3].xyz;

	    #ifdef WORLD_CURVATURE
            // This is because world curvature isn't applied to the player hand
            if(renderStage != MC_RENDER_STAGE_HAND_SOLID && renderStage != MC_RENDER_STAGE_TERRAIN_TRANSLUCENT){
                // Get vertex eye player position
                vec3 vertexEyePlayerPos = mat3(gbufferModelViewInverse) * vertexViewPos;
                
                // Get vertex feet player position
                vec2 vertexFeetPlayerPosXZ = vertexEyePlayerPos.xz + gbufferModelViewInverse[3].xz;

                // Apply curvature distortion
                vertexEyePlayerPos.y -= lengthSquared(vertexFeetPlayerPosXZ) * worldCurvatureInv;
                
                // Convert back to vertex view position
                vertexViewPos = mat3(gbufferModelView) * vertexEyePlayerPos;
            }
        #endif

        // Convert to clip position and output as final position
        // gl_Position = gl_ProjectionMatrix * vertexViewPos;
        gl_Position.xyz = getMatScale(mat3(gl_ProjectionMatrix)) * vertexViewPos;
        gl_Position.z += gl_ProjectionMatrix[3].z;

        gl_Position.w = -vertexViewPos.z;

        #if ANTI_ALIASING == 2
            gl_Position.xy += jitterPos(gl_Position.w);
        #endif
    }
#endif

/// -------------------------------- /// Fragment Shader /// -------------------------------- ///

#ifdef FRAGMENT
    /* RENDERTARGETS: 4 */
    layout(location = 0) out vec3 sceneColOut; // colortex4

    flat in float glintStrength;

    in vec2 texCoord;

    // Get albedo texture
    uniform sampler2D gtexture;

    void main(){
        // Get albedo color
        vec4 albedo = textureLod(gtexture, texCoord, 0);

        // Alpha test, discard and return immediately
        if(albedo.a < ALPHA_THRESHOLD){ discard; return; }

        // Shape the whole streak with one gain so dim threads keep their color.
        vec3 glint = toLinear(albedo.rgb);
        float peak = maxOf(glint);
        float gain = 0.21 + 0.52 * peak;

        // Only blue-violet texels shift from cool edges to lilac crests.
        float violet = smoothstep(0.0, 0.10, min(albedo.b - albedo.r, albedo.r - albedo.g));
        float crest = smoothstep(0.06, 0.55, peak);
        glint.rg += (peak * violet) * mix(vec2(0.0, 0.08), vec2(0.13, 0.045), crest);

        sceneColOut = glint * (gain * glintStrength);
    }
#endif