shader_type spatial;
// La polvere che scende (farina, zucchero, sale): un rettangolo solo, rivolto a chi guarda, con dentro un velo
// continuo e tanti granelli fini allungati nel verso della caduta. Le misure sono in metri.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 colore = vec3(0.98, 0.96, 0.9);
uniform float alto = 0.15;
uniform float largo = 0.05;
uniform float testa = 0.0; // fin dove è arrivata: 0 alla bocca, oltre 1 al fondo
uniform float coda = 0.0; // fin dove è già caduta tutta, quando si smette
uniform float grana = 0.0; // 0 farina, 1 cristalli (meno velo, grani più netti)

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 destra = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - centro));
	vec3 p = centro + destra * VERTEX.x * largo + vec3(0.0, VERTEX.y * alto, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

// numeri piccoli: regge anche sulle schede dei telefoni
float caso(vec2 p) {
	vec3 q = fract(mod(p, 97.0).xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	float t = UV.y;
	float x = (UV.x - 0.5) * largo;
	float y = t * alto;
	// il filo si allarga scendendo e serpeggia appena
	x += 0.0016 * sin(y * 90.0 - TIME * 14.0) * t;
	float mezza = mix(0.0055, 0.0145, t);
	float dentro = exp(-pow(x / mezza, 2.0) * 1.3);
	float grani = 0.0;
	float luce = 0.0;
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		vec2 cella = vec2(0.0029 + 0.0007 * f, 0.0082 + 0.0021 * f);
		vec2 p = vec2(x + 0.0011 * f, y - mod(TIME * (0.34 + 0.07 * f), cella.y * 97.0));
		vec2 id = floor(p / cella);
		float h = caso(id + f * 17.0);
		if (h < 0.76) {
			vec2 c = (id + vec2(0.25 + 0.5 * caso(id + 3.0), 0.25 + 0.5 * caso(id + 7.0))) * cella;
			float r = mix(0.0008, 0.00135, caso(id + 11.0));
			vec2 d = (p - c) / vec2(r, r * mix(2.8, 1.5, grana));
			float g = 1.0 - smoothstep(0.35, 1.0, length(d));
			if (g > grani) {
				grani = g;
				luce = h;
			}
		}
	}
	float velo = dentro * mix(0.5, 0.08, grana) * (1.0 - 0.35 * t);
	// il velo non è uniforme: sbuffi lenti che scendono
	velo *= 0.75 + 0.25 * sin(y * 160.0 - TIME * 38.0 + sin(x * 700.0));
	float a = clamp(velo + grani * dentro * mix(0.75, 0.95, grana), 0.0, 1.0);
	a *= smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.94, 1.0, t));
	a *= smoothstep(testa, testa - 0.12, t) * smoothstep(coda - 0.12, coda, t);
	if (a < 0.01) {
		discard;
	}
	ALBEDO = colore * (0.93 + 0.16 * luce * step(0.01, grani));
	ALPHA = a;
}
