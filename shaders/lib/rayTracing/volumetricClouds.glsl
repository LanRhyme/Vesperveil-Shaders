const uint volumetricCloudSteps = uint(VOLUMETRIC_CLOUD_STEPS);

const float volumetricCenterDepth = VOLUMETRIC_CLOUD_DEPTH * 0.5;
const float volumetricCloudHeight = VV_CLOUD_Y + volumetricCenterDepth;

// This took me a while to finally understand how this all works
vec2 volumetricClouds(in vec3 nFeetPlayerPos, in vec3 cameraPos, in float feetPlayerDist, in float dither, in bool isSky){
    // Early-out rays pointing away from the cloud layer before any divisions.
    if(abs(nFeetPlayerPos.y) < 0.00001) return vec2(0.0);
    if(cameraPos.y < -VOLUMETRIC_CLOUD_DEPTH && nFeetPlayerPos.y < 0.0) return vec2(0.0);
    if(cameraPos.y > 0.0 && nFeetPlayerPos.y > 0.0) return vec2(0.0);

    // Minimum cloud distance, if terrain, caps distance to the minimum cloud distance
    float cloudFar = isSky ? volumetricCloudFar : min(volumetricCloudFar, feetPlayerDist);
    float invCloudFarSqrd = 1.0 / squared(volumetricCloudFar);

    float invRayY = 1.0 / nFeetPlayerPos.y;
    float lowerBoundDist = (-VOLUMETRIC_CLOUD_DEPTH - cameraPos.y) * invRayY;
    float higherBoundDist = -cameraPos.y * invRayY;

    // Finds the nearest and furthest plane
    float nearestPlane = max(min(lowerBoundDist, higherBoundDist), 0.0);
    float furthestPlane = min(cloudFar, max(lowerBoundDist, higherBoundDist));

    // If the clouds are outside the bounding box, return nothing
    if(furthestPlane < 0.0) return vec2(0.0);

    // Get distance inside the cloud
    float distInsideCloud = furthestPlane - nearestPlane;

    // Calculate cloud steps that dynamically increase with distance
    if(distInsideCloud <= 0.0001) return vec2(0.0);
    uint agSteps = clamp(uint(ceil(distInsideCloud * 0.76)), 1u, volumetricCloudSteps);
    float stepDist = distInsideCloud / float(agSteps);

    vec3 endPos = nFeetPlayerPos * stepDist;
    float agT = nearestPlane + stepDist * dither;
    vec3 startPos = cameraPos + nFeetPlayerPos * agT;

    // To store the cloud data for 2 cloud layers
    vec2 clouds = vec2(0.0);

    for(uint i = 0u; i < agSteps; i++){
        vec2 cloudData = texelFetch(colortex0, ivec2(startPos.xz * 0.0625) & 255, 0).xy;

        if(cloudData.x > 0.5 || cloudData.y > 0.5){
            // |startPos - cameraPos|^2 == agT^2 since nFeetPlayerPos is unit length.
            float cloudFog = 1.0 - (agT * agT) * invCloudFarSqrd;
            if(cloudData.x > 0.5) clouds.x = max(clouds.x, -startPos.y * cloudFog);
            if(cloudData.y > 0.5) clouds.y = max(clouds.y, -startPos.y * cloudFog);
        }

        startPos += endPos;
        agT += stepDist;
    }

    // Otherwise, return nothing
    return clouds;
}