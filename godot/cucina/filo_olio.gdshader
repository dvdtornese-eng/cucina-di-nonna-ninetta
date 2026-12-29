// L'olio a crudo nel piatto: una superficie sola, quindi dove filo e chiazze si toccano diventano una macchia unica
// e la tinta non si somma. La maschera dice quanto si è dentro l'orlo: lì l'olio fa il menisco (più denso, lucido),
// al centro è quasi trasparente.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D maschera : filter_linear, repeat_disable;
uniform vec3 tinta : source_color = vec3(0.79, 0.63, 0.03);

const float SFUMA = 0.004; // m, come in filo_olio.gd
const float PASSO = 1.0 / 192.0;

// m dentro l'orlo (negativo: fuori); la media dei vicini arrotonda gli incontri fra due macchie
float dentro(vec2 uv) {
	float v = texture(maschera, uv).r * 0.36;
	v += (texture(maschera, uv + vec2(PASSO * 1.4, 0.0)).r + texture(maschera, uv - vec2(PASSO * 1.4, 0.0)).r
		+ texture(maschera, uv + vec2(0.0, PASSO * 1.4)).r + texture(maschera, uv - vec2(0.0, PASSO * 1.4)).r) * 0.16;
	return (v - 0.5) * 2.0 * SFUMA;
}

void fragment() {
	float s = dentro(UV);
	float a = smoothstep(-0.0004, 0.0003, s);
	if (a < 0.02) {
		discard;
	}
	float cuore = smoothstep(0.0001, 0.0024, s);
	ALBEDO = tinta * mix(0.9, 1.12, cuore);
	ALPHA = a * mix(0.76, 0.34, cuore);
	// la pendenza del menisco: m per due punti della maschera
	float dx = (texture(maschera, UV + vec2(PASSO, 0.0)).r - texture(maschera, UV - vec2(PASSO, 0.0)).r) * 2.0 * SFUMA;
	float dz = (texture(maschera, UV + vec2(0.0, PASSO)).r - texture(maschera, UV - vec2(0.0, PASSO)).r) * 2.0 * SFUMA;
	float orlo = 1.0 - cuore;
	vec3 n = normalize(vec3(-dx * orlo, 0.0022, -dz * orlo));
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * n, 0.0)).xyz);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
}
