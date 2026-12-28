#version 440
// Cristal: borde con refracción (lente), centro desenfocado pero reconocible, tinte y borde de luz.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;        // tamaño del elemento en píxeles
    float radius;     // radio de esquina (px)
    float edgeDepth;  // profundidad de la zona de refracción (px)
    float refraction; // fuerza de la refracción (px)
    float blurMix;    // cuánto desenfoque en el centro (0..1)
    vec4 tint;        // color de tinte (rgb) y su fuerza (a)
    float rimWidth;   // ancho del borde de luz (px)
    float sampleBackdrop; // 1: refracta el fondo que pasa el QML; 0: solo tinte y borde (KWin desenfoca detrás)
    float coverage;       // cobertura total del cristal (0..1) en modo sin muestreo; lo que no cubre deja ver el desenfoque
} ubuf;
layout(binding = 1) uniform sampler2D src;

float sdRound(vec2 p) {
    vec2 h = ubuf.size * 0.5;
    vec2 q = abs(p - h) - (h - vec2(ubuf.radius));
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - ubuf.radius;
}

void main() {
    vec2 texel = 1.0 / ubuf.size;
    vec2 p = qt_TexCoord0 * ubuf.size;
    float d = sdRound(p);

    // Normal hacia afuera del borde (gradiente del SDF).
    vec2 g = vec2(sdRound(p + vec2(1.0, 0.0)) - sdRound(p - vec2(1.0, 0.0)),
                  sdRound(p + vec2(0.0, 1.0)) - sdRound(p - vec2(0.0, 1.0)));
    vec2 n = normalize(g + vec2(1e-6));

    // Lente: fuerte en el borde, cero en el centro.
    float e = 1.0 - smoothstep(0.0, ubuf.edgeDepth, -d);
    vec2 off = -n * ubuf.refraction * e * e * texel;
    vec2 uv = qt_TexCoord0 + off;

    // Muestra nítida y muestra desenfocada (9 puntos).
    vec3 sharp = texture(src, uv).rgb;
    vec2 step = texel * 4.0;
    vec3 blur = vec3(0.0);
    for (int i = -1; i <= 1; i++)
        for (int j = -1; j <= 1; j++)
            blur += texture(src, uv + vec2(float(i), float(j)) * step).rgb;
    blur /= 9.0;

    vec3 col = mix(sharp, blur, ubuf.blurMix);
    col = mix(col, ubuf.tint.rgb, ubuf.tint.a);

    // Borde de luz: fino, más fuerte arriba.
    float rim = exp(-pow(d / ubuf.rimWidth, 2.0));
    float top = clamp(0.5 - n.y * 0.5, 0.0, 1.0);
    vec3 rimCol = rim * (0.25 + 0.6 * top) * vec3(0.89, 0.85, 0.99);
    col += rimCol;
    // Fresnel: el borde interior del cristal se ilumina aunque el fondo sea negro.
    float fres = pow(e, 1.6);
    vec3 fresCol = fres * (0.10 + 0.12 * top) * vec3(0.60, 0.45, 0.85);
    col += fresCol;

    float a = 1.0 - smoothstep(-0.5, 0.5, d);
    if (ubuf.sampleBackdrop > 0.5) {
        fragColor = vec4(col * a, a) * ubuf.qt_Opacity;
    } else {
        // Sin muestra: centro transparente con tinte, bordes iluminados. Premultiplicado.
        vec3 glow = rimCol + fresCol;
        float al = clamp(ubuf.coverage + length(glow) * 0.9, 0.0, 1.0);
        vec3 c = min(ubuf.tint.rgb * ubuf.tint.a + glow, vec3(al));
        fragColor = vec4(c * a, al * a) * ubuf.qt_Opacity;
    }
}
