shader_type spatial;
render_mode specular_disabled;
// Le sagome della campagna lontana: il colore sta nei vertici. Trasparenza zero = finestra, che di notte si accende.

global uniform float ora_giorno;
global uniform float ora_notte;

void fragment() {
	vec3 c = COLOR.rgb;
	float finestra = step(COLOR.a, 0.5);
	ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.82, 0.92, 1.1), ora_notte * 0.75) * mix(1.0, 0.55, ora_notte);
	ROUGHNESS = 1.0;
	// il rimbalzo della terra: le facce in ombra non diventano buchi neri
	EMISSION = c * vec3(0.13, 0.11, 0.092) * ora_giorno + finestra * vec3(1.0, 0.55, 0.18) * smoothstep(0.35, 0.9, ora_notte) * 1.6;
}
