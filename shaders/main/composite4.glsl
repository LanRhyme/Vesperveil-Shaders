/*
================================ /// Vesperveil Shaders /// ================================

    Modified by LanRhyme | Based on Eldeston's work (FlameRender Studios).

    Original Copyright (C) 2023 Eldeston | FlameRender (C) Studios License

    By downloading this content you have agreed to the license and its terms of use.

================================ /// Vesperveil Shaders /// ================================
*/

/// Buffer features: Bloom blur 1st pass

/// -------------------------------- /// Vertex Shader /// -------------------------------- ///

#ifdef VERTEX
    #ifdef BLOOM
        noperspective out vec2 texCoord;
    #endif

    void main(){
        #ifdef BLOOM
            const vec2 agBloomBox = vec2(0.265, 0.40);
            texCoord = gl_MultiTexCoord0.xy * agBloomBox;
            gl_Position = vec4(gl_Vertex.xy * (agBloomBox * 2.0) - 1.0, 0, 1);
        #else
            gl_Position = vec4(gl_Vertex.xy * 2.0 - 1.0, 0, 1);
        #endif
    }
#endif

/// -------------------------------- /// Fragment Shader /// -------------------------------- ///

#ifdef FRAGMENT
    /* RENDERTARGETS: 0 */
    layout(location = 0) out vec3 bloomColOut; // colortex0

    #ifdef BLOOM
        // Needs to be enabled by force to be able to use LOD fully even with textureLod
        const bool colortex4MipmapEnabled = true;

        noperspective in vec2 texCoord;

        uniform float pixelWidth;

        uniform sampler2D colortex4;

        vec3 agBloomH(in vec2 bloomUv, in int scale, in int LOD){
            float off = scale * pixelWidth * 1.2;
            return textureLod(colortex4, bloomUv, LOD).rgb * 0.375 +
                (textureLod(colortex4, vec2(bloomUv.x - off, bloomUv.y), LOD).rgb +
                 textureLod(colortex4, vec2(bloomUv.x + off, bloomUv.y), LOD).rgb) * 0.3125;
        }
    #endif

    void main(){
        #ifdef BLOOM
            bloomColOut = vec3(0.0);
            if(texCoord.y <= 0.25){
                if(texCoord.x <= 0.25) bloomColOut = agBloomH(texCoord * 4.0, 4, 2);
            } else if(texCoord.y >= 0.2578125){
                if(texCoord.x <= 0.125){
                    float ty = (texCoord.y - 0.2578125) * 8.0;
                    if(ty <= 1.0) bloomColOut = agBloomH(vec2(texCoord.x * 8.0, ty), 8, 3);
                } else if(texCoord.x >= 0.12890625){
                    if(texCoord.y <= 0.3203125){
                        if(texCoord.x <= 0.19140625){
                            bloomColOut = agBloomH(vec2(texCoord.x - 0.12890625, texCoord.y - 0.2578125) * 16.0, 16, 4);
                        } else if(texCoord.x >= 0.1953125 && texCoord.x <= 0.2265625 && texCoord.y <= 0.2890625){
                            bloomColOut = agBloomH(vec2(texCoord.x - 0.1953125, texCoord.y - 0.2578125) * 32.0, 32, 5);
                        }
                    } else if(texCoord.y >= 0.328125 && texCoord.y <= 0.34375 && texCoord.x <= 0.14453125){
                        bloomColOut = agBloomH(vec2(texCoord.x - 0.12890625, texCoord.y - 0.328125) * 64.0, 64, 6);
                    }
                }
            }
        #else
            bloomColOut = vec3(0);
        #endif
    }
#endif