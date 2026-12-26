/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// Buffer features: Bloom blur 2nd pass

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    #ifdef BLOOM
        noperspective out vec2 texCoord;
    #endif

    void main(){
        #ifdef BLOOM
            const vec2 agBloomBox = vec2(0.260, 0.395);
            texCoord = gl_MultiTexCoord0.xy * agBloomBox;
            gl_Position = vec4(gl_Vertex.xy * (agBloomBox * 2.0) - 1.0, 0, 1);
        #else
            gl_Position = vec4(gl_Vertex.xy * 2.0 - 1.0, 0, 1);
        #endif
    }
#endif

/// -------------------------------- /// Fragment Shader /// -------------------------------- ///

#ifdef FRAGMENT
    /* DRAWBUFFERS:0 */
    layout(location = 0) out vec3 bloomColOut; // colortex0

    #ifdef BLOOM
        noperspective in vec2 texCoord;
        uniform sampler2D colortex0;

        #include "/lib/post/bloom.glsl"
    #endif

    void main(){
        #ifdef BLOOM
            bloomColOut = filterBloom(colortex0, texCoord, vec2(0.0, pixelHeight), 0.0);
        #else
            bloomColOut = vec3(0);
        #endif
    }
#endif