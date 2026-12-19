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

float classic_fog_value(float vertexDistance, float envStart, float envEnd, float renderStart, float renderEnd) {
    float rainfactor = (linear_fog_value(0.0, envStart, envEnd)) / (44.f / 255.f);
    float fogThickness = 0.0;
    if (envEnd > 512.f) {
        fogThickness = 1.0;
    }
    float classicEnd = min(envEnd, renderEnd);
    float fogStart = mix(classicEnd * 0.25f, 0.0, rainfactor);
    float classicStart = min(mix(min(envStart, fogStart), fogStart, fogThickness), renderStart);
    return linear_fog_value(vertexDistance, classicStart, classicEnd);
}

float total_fog_value(float sphericalVertexDistance, float cylindricalVertexDistance, float environmentalStart, float environmentalEnd, float renderDistanceStart, float renderDistanceEnd) {
    float waterDensity = 0.1f;
    float lavaDensity = 2.f;
    if (environmentalStart == 0.25 && environmentalEnd == 1.0) { // lava fog
        return exponential_fog_value(sphericalVertexDistance, lavaDensity);
    }
    if (environmentalStart == -8 && 24.0 <= environmentalEnd && environmentalEnd <= 96.0) { // water fog
        if (renderDistanceEnd < 96.0) {
            return pow(exponential_fog_value(sphericalVertexDistance, waterDensity), 1.f - linear_fog_value(sphericalVertexDistance, 0.0, min(renderDistanceEnd, 96.0)));
        } else {
            return exponential_fog_value(sphericalVertexDistance, waterDensity);
        }
    }
    if (environmentalStart == 0.0 && environmentalEnd == 5.0) { // if Fire Resistance is active, lava density is divided by 3
        return exponential_fog_value(sphericalVertexDistance, lavaDensity / 3.f);
    }
    if (environmentalStart == -8 && environmentalEnd == renderDistanceEnd / 2.f) { // thick fog
        return exponential_fog_value(sphericalVertexDistance, waterDensity * (96.0 / environmentalEnd));
    }
    if (environmentalStart == 10.0 && environmentalEnd == 96.0) {
        environmentalEnd = renderDistanceEnd;
    }
    return classic_fog_value(sphericalVertexDistance, environmentalStart, environmentalEnd, renderDistanceStart, renderDistanceEnd);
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