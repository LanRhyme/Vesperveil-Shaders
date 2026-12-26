// Wave animation movements for shadow
vec3 getWaterWave(in vec3 vertexEyePlayerPos, in vec2 vertexWorldPosXZ, in float id, in float currTime){
    // Current affected blocks
    if(CURRENT_SPEED > 0 && id >= 11100.0 && id <= 11199.0){
        vertexEyePlayerPos.y += cos(-sumOf(vertexWorldPosXZ) * CURRENT_FREQUENCY + currTime * CURRENT_SPEED) * 0.05;
    }

    return vertexEyePlayerPos;
}