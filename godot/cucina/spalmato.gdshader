// Quello che si spalma: spesso dove il dito è passato, con le righe della spatola, il bordo irregolare
// e, per la marmellata, i pezzetti di frutta.
shader_type spatial;
render_mode cull_back;

uniform sampler2D maschera : filter_linear, repeat_disable; // r: coperto, g: direzione della passata (0..1 = mezzo giro)
uniform float lato = 0.32;
uniform float raggio = 0.14;
uniform vec3 colore : source_color;
uniform float ruvido = 0.15;
uniform float spesso = 0.004;
uniform float pezzetti = 0.0;
uniform float chiazze = 0.4;

varying vec2 q;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float alto(vec2 p) {
	vec2 m = textureLod(maschera, p / lato + 0.5, 0.0).rg;
	float c = smoothstep(0.3, 0.85, m.r + (rumore(p * 90.0) - 0.5) * 0.3);
	float a = m.g * PI;
	float righe = sin(dot(p, vec2(-sin(a), cos(a))) * 400.0 + rumore(p * 40.0) * 6.0) * 0.12 * rumore(p * 25.0 + 3.0) * 2.0;
	float onde = (rumore(p * 45.0) - 0.5) * 0.8 + (rumore(p * 90.0) - 0.5) * 0.2;
	return c * (1.0 + righe + onde);
}

void vertex() {
	q = VERTEX.xz;
	VERTEX.y += alto(q) * spesso;
}

void fragment() {
	float c = textureLod(maschera, q / lato + 0.5, 0.0).r + (rumore(q * 90.0) - 0.5) * 0.3;
	if (c < 0.45 || length(q) > raggio * (0.96 + (rumore(q * 60.0) - 0.5) * 0.06)) {
		discard;
	}
	float e = 0.0025;
	float h = alto(q);
	vec3 n = normalize(vec3((h - alto(q + vec2(e, 0.0))) * spesso * 0.5, e, (h - alto(q + vec2(0.0, e))) * spesso * 0.5));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	// storto e girato: senza, chiazze e pezzetti venivano a quadretti
	vec2 s = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (q + (vec2(rumore(q * 58.0), rumore(q * 58.0 + 9.0)) - 0.5) * 0.018);
	float v = rumore(s * 28.0) * 0.6 + rumore(s * 71.0) * 0.4;
	vec3 tinta = colore * (1.0 + (v - 0.5) * chiazze);
	tinta *= mix(1.25, 0.85, smoothstep(0.3, 1.4, h)); // dove è sottile traspare il chiaro di sotto
	float pezzo = smoothstep(0.6, 0.85, rumore(s * 75.0 + 17.0)) * pezzetti;
	tinta = mix(tinta, colore * 0.6, pezzo * 0.5);
	ALBEDO = tinta;
	ROUGHNESS = max(ruvido, 0.3) + (1.0 - smoothstep(0.45, 0.65, c)) * 0.12;
	SPECULAR = 0.45;
}
