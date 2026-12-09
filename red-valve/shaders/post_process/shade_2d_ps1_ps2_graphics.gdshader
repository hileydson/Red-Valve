shader_type canvas_item;

// Em shader 2D, não precisamos de render_mode spatial
// A textura da tela é acessada via 'SCREEN_TEXTURE' automaticamente em canvas_item

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

group_uniforms Retro_Settings;
uniform float pixel_size : hint_range(0.001, 0.05) = 0.01;
uniform int color_depth : hint_range(1, 256) = 16;
uniform float jitter_intensity : hint_range(0.0, 0.005) = 0.001;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.3;
uniform float scanline_intensity : hint_range(0.0, 0.5) = 0.1;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);

void fragment() {
    vec2 screen_uv = SCREEN_UV;
    
    // 1. Redução de Resolução
    // (2026-12-09) A célula é QUADRADA e tem um número INTEIRO de pixels,
    // amostrada no centro. Antes ela era `pixel_size` em UV: com 0,001 dava
    // 1,92 px de largura e 1,08 px de altura em 1080p, a amostra caía cada
    // hora num ponto diferente do texel e a nitidez oscilava a cada ~24 px —
    // listras verticais pelo jogo todo.
    float celula = max(1.0, floor(pixel_size / SCREEN_PIXEL_SIZE.y + 0.5));
    vec2 pixelated_uv = (floor(FRAGCOORD.xy / celula) + 0.5) * celula * SCREEN_PIXEL_SIZE;
    
    // 2. Efeito Jitter
    vec2 jitter_offset = vec2(
        fract(sin(dot(pixelated_uv, vec2(12.9898, 78.233))) * 43758.5453 + TIME * 10.0),
        fract(cos(dot(pixelated_uv, vec2(53.123, 23.456))) * 51234.7890 + TIME * 10.0)
    ) * jitter_intensity;
    
    screen_uv = pixelated_uv + jitter_offset;

    // 3. Amostragem da textura
    vec4 color = texture(SCREEN_TEXTURE, screen_uv);
    
    // 4. Quantização suave (preserva detalhes nas baixas-luzes noturnas sem esmagar para 0)
    vec3 quant = floor(color.rgb * float(color_depth) + 0.5) / float(color_depth);
    color.rgb = mix(color.rgb, quant, 0.65);
    
    // 5. Vinheta
    vec2 center = vec2(0.5, 0.5);
    float dist = distance(screen_uv, center);
    float vignette = smoothstep(0.42, 0.85, dist);
    color.rgb *= (1.0 - vignette * max(vignette_strength, 0.12));
    
    // 6. Scanlines
    float scanline = sin(screen_uv.y * 800.0) * 0.5 + 0.5;
    color.rgb = mix(color.rgb, color.rgb * (1.0 - scanline * scanline_intensity), 0.10);
    
    // 7. Saída Final
    color.rgb *= tint_color;
    
    COLOR = vec4(color.rgb, 1.0);
}