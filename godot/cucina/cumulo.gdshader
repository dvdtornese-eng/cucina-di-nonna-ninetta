// Ciò che si sparge e si posa (farina, zucchero, sale, spezie): un piano fitto sollevato dalla mappa delle altezze.
// Dove lo strato è sottile si vedono i granelli e il fondo; dove è alto è opaco, con le ombre nelle pieghe. Misure in metri.
shader_type spatial;
render_mode depth_draw_always;

uniform sampler2D altezze : filter_linear, repeat_disable;
uniform vec3 tinta : source_color = vec3(0.86, 0.83, 0.77);
uniform float largo = 0.2;  // il lato del piano
uniform float celle = 40.0;
uniform float grumo = 1.0;  // la farina fa i grumi, sale e zucchero scorrono lisci
uniform float copre = 0.0016;  // lo spessore che nasconde il fondo
uniform float bagnato = 0.0;  // il raggio della parte bagnata al centro (il pozzo della fontana)

varying vec3 p;

float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float alto(vec2 uv) {
	float h = texture(altezze, uv).r;
	vec2 q = uv * largo;
	float g = (rumore(q * 95.0) - 0.5) * 0.0065 + (rumore(q * 260.0 + 7.0) - 0.5) * 0.0026;
	return h + g * grumo * smoothstep(0.0015, 0.012, h);
}

void vertex() {
	vec2 passo = vec2(1.0 / celle, 0.0);
	float quanto = largo * passo.x * 2.0;
	VERTEX.y += alto(UV);
	NORMAL = normalize(vec3(alto(UV - passo.xy) - alto(UV + passo.xy), quanto, alto(UV - passo.yx) - alto(UV + passo.yx)));
	p = VERTEX;
}

void fragment() {
	float h = texture(altezze, UV).r;
	float fine = hash(floor(UV * largo * 2600.0));
	float sciolta = rumore(UV * largo * 520.0) * 0.65 + fine * 0.35;
	ALPHA = smoothstep(0.0, 1.0, (h / copre - sciolta * 0.9) * 1.6);
	// nelle conche e ai piedi del mucchio la luce entra meno
	float d = 2.2 / celle;
	float intorno = 0.25 * (texture(altezze, UV + vec2(d, 0.0)).r + texture(altezze, UV - vec2(d, 0.0)).r
		+ texture(altezze, UV + vec2(0.0, d)).r + texture(altezze, UV - vec2(0.0, d)).r);
	float chiuso = clamp((intorno - h) * 95.0, -0.25, 0.4);
	float ruvida = rumore(UV * largo * 900.0) * 0.6 + fine * 0.4;
	float molle = smoothstep(bagnato + 0.004, bagnato - 0.004, length(p.xz) + (sciolta - 0.5) * 0.012) * step(0.001, bagnato);
	ALBEDO = tinta * (0.93 + 0.12 * ruvida) * (1.0 - chiuso) * mix(vec3(1.0), vec3(0.74, 0.7, 0.62), molle);
	ROUGHNESS = mix(0.96, 0.4, molle);
	SPECULAR = 0.15;
}
