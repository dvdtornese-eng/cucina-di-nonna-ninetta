// Il mucchio di farina su cui si versa: con `umido` da 0 a 1 si abbassa, al centro si apre la conca, e la parte
// bagnata si allarga dal centro col bordo irregolare. Le misure sono in metri.
shader_type spatial;

uniform sampler2D grana : source_color, repeat_enable, filter_linear_mipmap;
uniform float umido : hint_range(0.0, 1.0) = 0.0;
uniform vec3 asciutta : source_color = vec3(0.95, 0.93, 0.88);
uniform vec3 pastella : source_color = vec3(0.80, 0.70, 0.52);

varying vec3 p;

float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	p = VERTEX;
	float r = length(VERTEX.xz);
	float largo = 0.016 + 0.012 * umido;
	float fossa = 0.024 * umido * exp(-r * r / (largo * largo));
	vec2 pende = VERTEX.xz * 2.0 / (largo * largo) * fossa;
	VERTEX.y = max(min(VERTEX.y, 0.005), VERTEX.y * (1.0 - 0.3 * umido) - fossa); // sul fondo della conca resta pastella
	NORMAL = normalize(vec3(NORMAL.xz / max(NORMAL.y, 0.2) - pende, 1.0).xzy);
}

void fragment() {
	float r = length(p.xz);
	float grumo = rumore(p.xz * 420.0) * 0.6 + rumore(p.xz * 1300.0) * 0.4;
	float fronte = 0.058 * umido + (rumore(p.xz * 130.0) - 0.5) * 0.022 * smoothstep(0.0, 0.2, umido);
	float bagnata = smoothstep(fronte + 0.005, fronte - 0.004, r) * smoothstep(0.0, 0.06, umido);
	vec3 secca = asciutta * texture(grana, p.xz * 9.0).rgb * (0.9 + 0.14 * grumo);
	ALBEDO = mix(secca, pastella * (0.82 + 0.3 * grumo), bagnata);
	ROUGHNESS = mix(0.95, 0.42 + 0.3 * grumo, bagnata);
	SPECULAR = mix(0.2, 0.45, bagnata);
}
