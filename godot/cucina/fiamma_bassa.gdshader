// Le lingue sotto la pentola e le loro faville, tutte in una mesh: ogni carta guarda la camera, ha il suo passo e il
// suo guizzo; chiara alla radice, arancio e poi rossa in punta, coi bordi che sfumano.
// VERTEX = il piede della lingua, NORMAL = verso il centro del fuoco, UV2 = (seme, altezza; negativa = favilla).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float mosso = 1.0;
uniform float altezza = 1.0;

varying float tempo;
varying float seme;
varying float eta; // di una favilla, da 0 a 1; negativa per le lingue

void vertex() {
	seme = UV2.x;
	tempo = TIME * mosso * (0.75 + fract(seme * 7.13) * 0.6) + seme * 17.0;
	vec3 centro = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 alla = normalize(INV_VIEW_MATRIX[3].xyz - centro);
	// viste dall'alto le carte dritte si schiacciavano in triangoli: si piegano un poco verso lo sguardo
	vec3 su = normalize(mix(vec3(0.0, 1.0, 0.0), normalize(INV_VIEW_MATRIX[1].xyz), 0.45));
	vec3 dx = normalize(cross(su, alla));
	vec3 dentro = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 w;
	if (UV2.y < 0.0) {
		eta = fract(TIME * mosso * (0.22 + fract(seme * 3.7) * 0.18) + seme);
		float lato = 0.0065 * (1.0 - eta * 0.6) * mosso;
		w = centro + vec3(0.0, eta * 0.34, 0.0) + dentro * eta * 0.03 + dx * sin(eta * 11.0 + seme * 20.0) * 0.016
			+ dx * (UV.x - 0.5) * lato + su * (0.5 - UV.y) * lato * 2.0;
	} else {
		eta = -1.0;
		float h = 1.0 - UV.y;
		float alta = UV2.y * altezza * (1.0 + 0.2 * sin(tempo * 7.3) * sin(tempo * 3.1 + 1.0) + 0.1 * sin(tempo * 12.7));
		float piega = sin(tempo * 4.7 + h * 4.0) * 0.16 * UV2.y * h * h;
		w = centro + dx * ((UV.x - 0.5) * UV2.y * 0.66 + piega) + su * h * alta + dentro * h * h * 0.022;
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	if (eta >= 0.0) {
		float d = length((UV - 0.5) * 2.0);
		// si vede solo nella prima parte del volo: faville rare
		ALBEDO = vec3(1.0, 0.6, 0.18) * (1.0 - smoothstep(0.2, 1.0, d)) * (1.0 - smoothstep(0.3, 0.55, eta)) * mosso;
	} else {
		float h = 1.0 - UV.y;
		float n = rumore(vec2(UV.x * 2.6 + seme * 11.0, h * 2.4 - tempo * 1.9)) * 0.65
			+ rumore(vec2(UV.x * 6.0 - seme * 3.0, h * 5.0 - tempo * 3.4)) * 0.35;
		float x = abs((UV.x - 0.5) * 2.0 + (n - 0.5) * 1.2 * h);
		float largo = 0.72 * pow(max(0.0, 1.0 - h), 0.55) * smoothstep(0.0, 0.2, h) + 0.02;
		float corpo = exp(-pow(x / largo, 2.0) * 2.0) * (1.0 - smoothstep(0.45, 0.95, h + (n - 0.5) * 0.4)) * smoothstep(0.0, 0.18, h);
		corpo *= 1.0 - smoothstep(0.75, 1.0, abs((UV.x - 0.5) * 2.0));
		vec3 c = mix(vec3(1.0, 0.8, 0.36), vec3(1.0, 0.38, 0.04), smoothstep(0.12, 0.45, h));
		c = mix(c, vec3(0.72, 0.11, 0.015), smoothstep(0.45, 0.8, h));
		c += vec3(0.02, 0.06, 0.34) * (1.0 - smoothstep(0.06, 0.22, h));
		ALBEDO = c * corpo * 0.72;
	}
	ALPHA = 1.0;
}
