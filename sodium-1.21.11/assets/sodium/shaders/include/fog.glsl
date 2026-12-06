const int FOG_SHAPE_SPHERICAL = 0;
const int FOG_SHAPE_CYLINDRICAL = 1;

float linear_fog_value(float vertexDistance, float fogStart, float fogEnd) {
    if (vertexDistance <= fogStart) {
        return 0.0;
    } else if (vertexDistance >= fogEnd) {
        return 1.0;
    }

    return (vertexDistance - fogStart) / (fogEnd - fogStart);
}

float classic_fog_value(float vertexDistance, float density) {
    return 1.0 - clamp(exp(-density * vertexDistance), 0.0, 1.0);
}

float exponential_fog_value(float vertexDistance, float density) {
    return 1.0f - exp(-density * vertexDistance);
}

float env_fog_value(float vertexDistance, float envStart, float envEnd, float renderDistance) {
    float waterDensity = 0.0;
    if (envStart == -8 && envEnd <= 96.0) { // is water fog
        return exponential_fog_value(vertexDistance, 0.1f);
    } else if (envStart == 0.25 && envEnd <= 1.0) { // is lava fog
        return exponential_fog_value(vertexDistance, 2.f);
    } else if (envStart == 10.0 && envEnd <= 96.0) { // is nether fog
        return 0.0;
    } else if (envEnd >= 512.0) { // is nether fog
        return 0.0;
    } else {
        return linear_fog_value(vertexDistance, min(envStart, envEnd * 0.25f), envEnd);
    }
}

float total_fog_value(float sphericalVertexDistance, float cylindricalVertexDistance, float environmentalStart, float environmentalEnd, float renderDistanceStart, float renderDistanceEnd) {
    float classicStart = min(renderDistanceEnd * 0.25f, max(environmentalStart, 0.f));
    if (environmentalEnd >= 512.0) {
        classicStart = renderDistanceEnd * 0.25f;
    }
    return mix(
        env_fog_value(sphericalVertexDistance, environmentalStart, environmentalEnd, renderDistanceEnd),
        1.0,
        linear_fog_value(sphericalVertexDistance, classicStart, renderDistanceEnd)
    );
}

vec4 _linearFog(vec4 fragColor, vec2 fragDistance, vec4 fogColor, vec2 environmentFog, vec2 renderFog, float fadeFactor) {
#ifdef USE_FOG
    //fogColor.rgb = vec3(1.0);
    //fragColor.rgb = vec3(0.0);
    float fogValue = max(1.0 - fadeFactor, total_fog_value(fragDistance.y, fragDistance.x, environmentFog.x, environmentFog.y, renderFog.x, renderFog.y));
    return vec4(mix(fragColor.rgb, fogColor.rgb, fogValue * fogColor.a), fragColor.a);
#else
    return fragColor;
#endif
}

vec2 getFragDistance(vec3 position) {
    return vec2(max(length(position.xz), abs(position.y)), length(position));
}