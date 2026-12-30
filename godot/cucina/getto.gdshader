// Il filo che scende dalla brocca: ondeggia, si ingrossa e si assottiglia, è più denso ai lati che in mezzo
// e porta giù con sé i riflessi. Il cilindro è alto 1 e viene allungato dal nodo.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_always;

uniform vec4 colore : source_color = vec4(0.7, 0.23, 0.11, 1.0);
uniform float chiaro = 0.0; // l'acqua: quasi trasparente in mezzo, bianca solo nei riflessi
uniform float mosso = 1.0;

varying float y_mondo;
varying float quota;

void vertex() {
	float t = TIME * mosso;
	y_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	quota = VERTEX.y + 0.5; // 0 in basso, 1 alla bocca
	float grosso = 1.0 + 0.1 * sin(y_mondo * 120.0 + t * 17.0) + 0.07 * sin(y_mondo * 53.0 + t * 11.0);
	VERTEX.xz *= grosso * mix(0.8, 1.25, quota);
	float libero = sin(quota * PI); // fermo alla bocca e dove tocca
	VERTEX.x += sin(y_mondo * 38.0 + t * 9.0) * 0.0012 * libero;
	VERTEX.z += cos(y_mondo * 29.0 + t * 7.0) * 0.001 * libero;
}

void fragment() {
	float t = TIME * mosso;
	float taglio = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float lato = 1.0 - taglio;
	float corre = 0.5 + 0.5 * sin(y_mondo * 130.0 + t * 23.0 + sin(UV.x * TAU * 2.0) * 1.3);
	float lampo = smoothstep(0.75, 1.0, corre) * smoothstep(0.35, 0.75, taglio);
	ALBEDO = mix(colore.rgb * (0.92 + 0.16 * corre), vec3(1.0), lampo * (0.15 + 0.5 * chiaro));
	ALPHA = clamp(colore.a * mix(1.0, 0.35 + 0.75 * lato, chiaro) + lampo * 0.3, 0.0, 1.0);
	EMISSION = vec3(lampo * 0.12);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}
