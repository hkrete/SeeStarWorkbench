cbuffer ShaderParams : register(b0)
{
    float2 resolution;
    float time;
};

struct PSIn
{
    float4 pos : SV_POSITION;
    float2 uv : TEXCOORD0;
};

float hash21(float2 value)
{
    value = frac(value * float2(123.34, 456.21));
    value += dot(value, value + 45.32);
    return frac(value.x * value.y);
}

float2 hash22(float2 value)
{
    float first = hash21(value);
    return float2(first, hash21(value + first + 19.19));
}

float noise21(float2 uv)
{
    float2 cell = floor(uv);
    float2 blend = frac(uv);
    blend = blend * blend * (3.0 - 2.0 * blend);
    float lower = lerp(hash21(cell), hash21(cell + float2(1.0, 0.0)), blend.x);
    float upper = lerp(hash21(cell + float2(0.0, 1.0)), hash21(cell + 1.0), blend.x);
    return lerp(lower, upper, blend.y);
}

float fbm(float2 uv)
{
    float sum = 0.0;
    float amplitude = 0.5;
    [unroll]
    for (int octave = 0; octave < 5; ++octave)
    {
        sum += noise21(uv) * amplitude;
        uv = uv * 2.03 + float2(17.1, 9.7);
        amplitude *= 0.5;
    }
    return sum;
}

float starLayer(float2 uv, float cellPixels, float speed, float threshold)
{
    float2 cellCount = resolution / cellPixels;
    float2 scaled = uv * cellCount;
    scaled.y += time * speed / cellPixels;
    float2 cell = floor(scaled);
    float2 local = frac(scaled) - 0.5;
    float2 offset = (hash22(cell) - 0.5) * 0.82;
    float brightness = hash21(cell + 7.31);
    float distancePixels = length((local - offset) * cellPixels);
    float radiusPixels = lerp(0.30, 0.72, brightness);
    float star = 1.0 - smoothstep(radiusPixels, radiusPixels + 0.75, distancePixels);
    float twinkle = 0.72 + 0.28 * sin(time * 1.8 + brightness * 19.0);
    return star * smoothstep(threshold, 1.0, brightness) * twinkle;
}

float galaxy(float2 uv, float2 center, float size, float angle, float phase)
{
    float2 delta = uv - center;
    float cosineAngle = cos(angle);
    float sineAngle = sin(angle);
    delta = float2(delta.x * cosineAngle - delta.y * sineAngle,
                   delta.x * sineAngle + delta.y * cosineAngle);
    delta /= size;
    float radius = length(delta);
    float theta = atan2(delta.y, delta.x);
    float arms = 0.5 + 0.5 * cos(theta * 2.0 - radius * 11.0 + phase);
    float core = exp(-radius * 5.5);
    float disk = exp(-radius * 2.6) * smoothstep(1.15, 0.05, radius);
    return core * 0.7 + disk * arms * 0.32;
}

float meteorLayer(float2 uv)
{
    float clock = time * 0.0285;
    float cycle = floor(clock);
    float progress = frac(clock);
    float lane = hash21(float2(cycle, 31.7));
    float active = smoothstep(0.035, 0.060, progress) * (1.0 - smoothstep(0.115, 0.145, progress));
    float travel = saturate((progress - 0.035) / 0.11);
    float2 head = float2(frac(lane * 0.72 + travel * 1.25), frac(hash21(float2(cycle, 9.2)) * 0.55 + travel * 0.78));
    float2 direction = normalize(float2(1.0, 0.62));
    float2 delta = uv - head;
    float along = dot(delta, direction);
    float across = abs(delta.x * direction.y - delta.y * direction.x);
    float trail = smoothstep(0.26, 0.015, -along) * smoothstep(0.008, -0.006, along);
    float streak = 1.0 - smoothstep(0.0008, 0.0032, across);
    return streak * trail * active;
}

float satellite(float2 uv, float phase, float speed, float altitude, float incline)
{
    float progress = frac(time * speed + phase);
    float xPosition = progress * 1.12 - 0.06;
    float yPosition = altitude + sin((progress + phase) * 6.2831853) * incline;
    float2 pixelDelta = (uv - float2(xPosition, yPosition)) * resolution;
    float distancePixels = length(pixelDelta);
    float core = 1.0 - smoothstep(0.40, 1.25, distancePixels);
    float halo = (1.0 - smoothstep(0.8, 3.2, distancePixels)) * 0.22;
    float glintWave = sin(time * 0.72 + phase * 23.0);
    float glint = 0.62 + 0.38 * smoothstep(0.72, 0.98, glintWave);
    return (core + halo) * glint;
}

float4 main(PSIn input) : SV_Target
{
    float aspect = resolution.x / max(resolution.y, 1.0);
    float2 uv = input.uv;
    float2 spaceUv = float2((uv.x - 0.5) * aspect + 0.5, uv.y);

    float vignette = saturate(1.0 - length((uv - 0.5) * float2(1.0, 0.82)) * 1.05);
    float3 color = lerp(float3(0.003, 0.008, 0.020), float3(0.010, 0.030, 0.050), uv.y * 0.65 + vignette * 0.18);

    float cloudA = fbm(spaceUv * float2(2.1, 3.4) + float2(time * 0.006, 0.0));
    float cloudB = fbm(spaceUv * float2(3.7, 2.2) - float2(time * 0.004, 0.0));
    float diagonalBand = exp(-abs((spaceUv.y - 0.5) + (spaceUv.x - 0.5) * 0.38) * 5.2);
    float nebulaMask = smoothstep(0.43, 0.76, cloudA * 0.64 + cloudB * 0.52) * (0.38 + diagonalBand * 0.82);
    color += nebulaMask * lerp(float3(0.018, 0.105, 0.125), float3(0.105, 0.035, 0.120), cloudB) * 0.95;
    color += diagonalBand * cloudA * float3(0.018, 0.038, 0.052);

    float galaxyA = galaxy(spaceUv, float2(0.09, 0.22), 0.105, 0.35, time * 0.025);
    float galaxyB = galaxy(spaceUv, float2(0.91, 0.76), 0.090, -0.62, 2.4 - time * 0.018);
    float galaxyC = galaxy(spaceUv, float2(0.72, 0.10), 0.065, 1.05, 4.1);
    color += galaxyA * float3(0.140, 0.260, 0.290);
    color += galaxyB * float3(0.240, 0.115, 0.260);
    color += galaxyC * float3(0.095, 0.230, 0.190);

    float dimStars = starLayer(uv, 18.0, 2.4, 0.68);
    float brightStars = starLayer(uv + 0.17, 31.0, 4.0, 0.88);
    color += dimStars * float3(0.32, 0.50, 0.58);
    color += brightStars * float3(0.82, 0.94, 1.0);

    float meteor = meteorLayer(uv);
    color += meteor * float3(0.62, 0.92, 1.0);
    float satellites = satellite(uv, 0.12, 0.010, 0.24, 0.035);
    satellites += satellite(uv, 0.57, 0.0065, 0.58, -0.055);
    satellites += satellite(uv, 0.84, 0.0045, 0.82, 0.025);
    color += satellites * float3(0.72, 0.84, 0.86);
    color *= 0.72 + vignette * 0.28;
    return float4(saturate(color), 1.0);
}
