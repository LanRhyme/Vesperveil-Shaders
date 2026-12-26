/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    #ifdef WORLD_LIGHT
        // Solid shadow pass renders strictly opaque RenderType.solid geometry (no alpha cutout).

        #if defined TERRAIN_ANIMATION || defined WORLD_CURVATURE
            uniform mat4 shadowModelView;
            uniform mat4 shadowModelViewInverse;
        #endif

        #ifdef TERRAIN_ANIMATION
            uniform float vertexFrameTime;

            uniform vec3 cameraPosition;

            attribute vec3 at_midBlock;

            #include "/lib/vertex/waveTerrain.glsl"
        #endif

        attribute vec3 mc_Entity;

        void main(){
            // Get vertex view position
            vec3 vertexShdViewPos = mat3(gl_ModelViewMatrix) * gl_Vertex.xyz + gl_ModelViewMatrix[3].xyz;

            #if defined TERRAIN_ANIMATION && !defined WORLD_CURVATURE
                if(mc_Entity.x >= 10000.0 && mc_Entity.x <= 11799.0){
                    vec3 vertexShdEyePlayerPos = mat3(shadowModelViewInverse) * vertexShdViewPos;
                    vec2 vertexShdFeetPlayerPosXZ = vertexShdEyePlayerPos.xz + shadowModelViewInverse[3].xz;
                    vertexShdEyePlayerPos = getTerrainWave(vertexShdEyePlayerPos, vertexShdFeetPlayerPosXZ + cameraPosition.xz, at_midBlock.y * 0.015625, mc_Entity.x, lightMapCoord(gl_MultiTexCoord1.y), vertexFrameTime);
                    vertexShdViewPos = mat3(shadowModelView) * vertexShdEyePlayerPos;
                }
            #elif defined WORLD_CURVATURE
                vec3 vertexShdEyePlayerPos = mat3(shadowModelViewInverse) * vertexShdViewPos;
                vec2 vertexShdFeetPlayerPosXZ = vertexShdEyePlayerPos.xz + shadowModelViewInverse[3].xz;
                #ifdef TERRAIN_ANIMATION
                    vertexShdEyePlayerPos = getTerrainWave(vertexShdEyePlayerPos, vertexShdFeetPlayerPosXZ + cameraPosition.xz, at_midBlock.y * 0.015625, mc_Entity.x, lightMapCoord(gl_MultiTexCoord1.y), vertexFrameTime);
                #endif
                vertexShdEyePlayerPos.y -= dot(vertexShdFeetPlayerPosXZ, vertexShdFeetPlayerPosXZ) * worldCurvatureInv;
                vertexShdViewPos = mat3(shadowModelView) * vertexShdEyePlayerPos;
            #endif

            // Convert to clip position and output as final position
            // gl_Position = gl_ProjectionMatrix * vertexShdViewPos;
            gl_Position.xyz = getMatScale(mat3(gl_ProjectionMatrix)) * vertexShdViewPos;
            gl_Position.z += gl_ProjectionMatrix[3].z;

            gl_Position.w = 1.0;

            // Apply shadow distortion
            gl_Position.xyz = vec3(gl_Position.xy / (length(gl_Position.xy) + 0.1), gl_Position.z * 0.2);
        }
    #else
        void main(){
            gl_Position = vec4(-10);
        }
    #endif
#endif

/// -------------------------------- /// Fragment Shader /// -------------------------------- ///

#ifdef FRAGMENT
    #ifdef WORLD_LIGHT
        /* RENDERTARGETS: 0 */
        layout(location = 0) out vec3 shadowColOut; // colortex0

        void main(){
            // Opaque solid shadow pass: no discard keeps hardware Early-Z active.
            shadowColOut = vec3(0);
        }
    #else
        void main(){
            discard; return;
        }
    #endif
#endif