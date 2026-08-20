cbuffer ShaderParams : register(b0)
{
    float2 outputResolution;
    float2 sourceResolution;
};

Texture2D InputTexture : register(t0);
SamplerState InputSampler : register(s0);

struct PSIn
{
    float4 pos : SV_POSITION;
    float2 uv : TEXCOORD0;
};

float2 mirrorUv(float2 uv)
{
    return 1.0 - abs(frac(uv * 0.5) * 2.0 - 1.0);
}

float3 sampleSource(float2 uv)
{
    return InputTexture.Sample(InputSampler, mirrorUv(uv)).rgb;
}

float3 ambientBlur(float2 uv)
{
    const float2 offsets[20] =
    {
        float2(-0.110, -0.055), float2( 0.110,  0.055),
        float2(-0.072,  0.096), float2( 0.072, -0.096),
        float2(-0.035, -0.118), float2( 0.035,  0.118),
        float2(-0.122,  0.018), float2( 0.122, -0.018),
        float2(-0.060, -0.030), float2( 0.060,  0.030),
        float2(-0.040,  0.052), float2( 0.040, -0.052),
        float2(-0.018, -0.064), float2( 0.018,  0.064),
        float2(-0.066,  0.010), float2( 0.066, -0.010),
        float2(-0.025, -0.012), float2( 0.025,  0.012),
        float2(-0.014,  0.022), float2( 0.014, -0.022)
    };

    float3 color = sampleSource(uv) * 4.0;
    [unroll]
    for (int sampleIndex = 0; sampleIndex < 20; ++sampleIndex)
    {
        color += sampleSource(uv + offsets[sampleIndex]);
    }
    return color / 24.0;
}

float4 main(PSIn input) : SV_Target
{
    float outputAspect = outputResolution.x / max(outputResolution.y, 1.0);
    float sourceAspect = sourceResolution.x / max(sourceResolution.y, 1.0);
    float2 sourceUv = input.uv - 0.5;

    if (outputAspect > sourceAspect)
        sourceUv.y *= sourceAspect / outputAspect;
    else
        sourceUv.x *= outputAspect / sourceAspect;

    sourceUv += 0.5;

    float3 color = ambientBlur(sourceUv);
    float luminance = dot(color, float3(0.2126, 0.7152, 0.0722));
    color = lerp(luminance.xxx, color, 1.20);
    color *= float3(0.78, 0.91, 1.02);

    float highlight = smoothstep(0.10, 0.72, luminance);
    color += highlight * float3(0.045, 0.025, 0.008);

    float2 centered = input.uv * 2.0 - 1.0;
    centered.x *= outputAspect / max(sourceAspect, 0.01);
    float vignette = 1.0 - smoothstep(0.35, 1.55, length(centered));
    color *= lerp(0.28, 1.0, vignette);
    color = color / (1.0 + color);
    color *= 0.62;

    return float4(saturate(color), 0.68);
}
