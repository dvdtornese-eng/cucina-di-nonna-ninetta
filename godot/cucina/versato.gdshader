// Il sugo, il latte, l'olio e il vino che si raccolgono: mai una tinta piatta. Il colore si muove, la polpa
// affiora, i cerchi partono da dove cade il filo e il bordo sale lungo la parete.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_always;

uniform vec4 colore : source_color = vec4(0.7, 0.23, 0.11, 1.0);
uniform vec2 dove = vec2(0.0); // dove cade il filo, sul disco di raggio 1
uniform float forza = 0.0;
uniform float mosso = 1.0;
uniform float polpa = 0.0; // pezzetti che affiorano (pomodoro, uova)
uniform float ruvido = 0.12;

varying vec3 p;
varying vec2 w;

float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float pelo(vec2 q, float t) {
	return rumore(q * 46.0 + vec2(t * 0.35, -t * 0.2)) * 0.7 + rumore(q * 105.0 - vec2(t * 0.25, t * 0.3)) * 0.3;
}

void vertex() {
	p = VERTEX;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float t = TIME * mosso;
	float r = length(p.xz);
	vec2 via = p.xz - dove;
	float d = length(via);
	float onda = sin(d * 22.0 - t * 10.0) * exp(-d * 2.6) * forza;
	vec2 q = w + (vec2(rumore(w * 31.0), rumore(w * 31.0 + 7.0)) - 0.5) * 0.022; // storto: senza, la grana pareva a quadretti
	float n = pelo(q, t);
	vec3 c = colore.rgb * (0.92 + 0.16 * n);
	// chiazze più chiare e più scure che girano piano
	c *= 0.95 + 0.1 * rumore(w * 21.0 + vec2(-t * 0.12, t * 0.1));
	mat2 storta = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float su = smoothstep(0.55, 0.85, rumore(storta * q * 78.0 + 5.0)) * polpa;
	c = mix(c, colore.rgb * 1.3 + vec3(0.05, 0.05, 0.0), su * 0.28);
	c = mix(c, colore.rgb * 0.7, smoothstep(0.6, 0.85, rumore(q * storta * 96.0 + 31.0)) * polpa * 0.22);
	float orlo = smoothstep(0.82, 0.99, r);
	c = mix(c, colore.rgb * 0.7, orlo * 0.5);
	float riga = 1.0 - smoothstep(0.0, 0.028, abs(r - 0.962));
	c += riga * 0.1 + max(onda, 0.0) * 0.16;
	ALBEDO = c;
	ALPHA = clamp(colore.a + riga * 0.2 + su * 0.2, 0.0, 1.0);
	float e = 0.003;
	vec2 piega = vec2(n - pelo(w + vec2(e, 0.0), t), n - pelo(w + vec2(0.0, e), t)) * 0.4
		+ via / max(d, 0.001) * onda * 0.28;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(piega.x, 0.0, piega.y, 0.0)).xyz);
	ROUGHNESS = ruvido;
	SPECULAR = 0.55;
}
