// I muretti a secco: la tessitura delle pietre con il rilievo vicino a chi guarda, la cima presa dall'alto, muschio
// a nord, licheni, il piede sporco di terra rossa. Il colore nei vertici porta l'ombra fra le pietre.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

uniform sampler2D pietre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pietre_n : filter_linear_mipmap_anisotropic, repeat_enable;  // normali; in A l'altezza delle pietre

varying vec3 v_mondo;
varying vec3 v_nor;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 nw = normalize(v_nor) * (FRONT_FACING ? 1.0 : -1.0);
	// la tessitura è proiettata dal mondo, di qua o di là secondo dove guarda la faccia: seguendo le coordinate del
	// modello le pietre si tiravano nelle curve e sulle testate. Fra le due proiezioni vince la pietra più alta,
	// così il passaggio segue un giunto
	vec3 faccia = normalize(cross(dFdx(v_mondo), dFdy(v_mondo)));
	vec3 peso = abs(normalize(mix(faccia * sign(dot(faccia, nw)), nw, 0.3)));
	vec2 uva = vec2(v_mondo.x, -v_mondo.y) * 0.5;
	vec2 uvb = vec2(v_mondo.z, -v_mondo.y) * 0.5 + 0.43;
	vec2 ax = dFdx(uva), ay = dFdy(uva), bx = dFdx(uvb), by = dFdy(uvb);
	bool di_qua = (peso.z - peso.x) * 3.0 + (textureLod(pietre_n, uva, 3.0).a - textureLod(pietre_n, uvb, 3.0).a) * 0.8 > 0.0;
	vec2 uv = di_qua ? uva : uvb;
	float dist = length(CAMERA_POSITION_WORLD - v_mondo);
	// più morbida solo lontano (la grana fitta luccicava); da vicino le pietre restano nette
	float morbido = mix(1.0, 1.4, smoothstep(5.0, 14.0, dist));
	vec2 g1 = (di_qua ? ax : bx) * morbido, g2 = (di_qua ? ay : by) * morbido;
#ifndef LEGGERA
	float kp = 1.0 - smoothstep(7.0, 14.0, dist);
	if (kp > 0.0) {
		vec3 q0 = dFdx(VERTEX), q1 = dFdy(VERTEX);
		vec3 nv = normalize(NORMAL);
		vec3 q1p = cross(q1, nv), q0p = cross(nv, q0);
		vec3 tv = q1p * g1.x + q0p * g2.x, bv = q1p * g1.y + q0p * g2.y;
		float det = max(dot(tv, tv), dot(bv, bv));
		float sc = det == 0.0 ? 0.0 : inversesqrt(det);
		vec3 vv = VIEW;
		vec3 vt = vec3(dot(vv, tv * sc), dot(vv, bv * sc), dot(vv, nv));
		float passi = floor(mix(14.0, 6.0, clamp(vt.z, 0.0, 1.0)));
		float strato = 1.0 / passi;
		vec2 delta = vt.xy / max(vt.z, 0.45) * (0.024 * kp) * strato;
		vec2 uc = uv;
		float prof = 0.0, hm = 1.0 - textureGrad(pietre_n, uc, g1, g2).a, pa = 0.0, ha = hm;
		for (int i = 0; i < 14; i++) {
			if (prof >= hm) break;
			pa = prof; ha = hm;
			uc -= delta;
			prof += strato;
			hm = 1.0 - textureGrad(pietre_n, uc, g1, g2).a;
		}
		float d1 = prof - hm, d0 = ha - pa;
		uv = mix(uc, uc + delta, clamp(d1 / (d1 + d0 + 0.0001), 0.0, 1.0));
	}
#endif
	vec4 nm = textureGrad(pietre_n, uv, g1, g2);
	vec3 c = textureGrad(pietre, uv, g1, g2).rgb;
	float alt = nm.a;
	// in cima la tessitura dei fianchi metteva le pietre di taglio: si prende dall'alto, con la terra fra i sassi
	float cima = smoothstep(0.55, 0.85, max(nw.y, peso.y));
	if (cima > 0.0) {
		vec2 pc = v_mondo.xz * 0.5;
		pc = vec2(pc.x * 0.8 + pc.y * 0.6, pc.y * 0.8 - pc.x * 0.6) + 0.37;
		vec3 cc = texture(pietre, pc).rgb;
		float hc = texture(pietre_n, pc).a;
		cc = mix(cc * vec3(0.78, 0.66, 0.52), cc, smoothstep(0.3, 0.6, hc));
		c = mix(c, cc, cima);
		alt = mix(alt, hc, cima);
	}
	vec4 r = texture(rumore, (v_mondo.xz + v_mondo.y * vec2(0.6, -0.4)) / 7.0);
	vec4 rf = texture(rumore, (v_mondo.xz + v_mondo.y * vec2(-0.7, 0.9)) / 1.7);
	// calcare del Salento: bianco sporco, appena caldo; le fughe scure ma mai nere
	c = c * vec3(1.02, 0.99, 0.92) + vec3(0.006, 0.005, 0.004);
	// ogni pietra ha il suo tono: grigie di pioggia accanto a quelle color miele
	c *= mix(vec3(0.9, 0.92, 0.94), vec3(1.1, 1.04, 0.94), smoothstep(0.3, 0.7, texture(rumore, uv * 0.43 + 0.17).g));
	c = mix(c, vec3(0.25, 0.2, 0.135), 0.08);
	c *= 0.7 + 0.32 * r.r;
	c *= mix(vec3(1.0), COLOR.rgb, 0.25);
	float fess = 1.0 - smoothstep(0.25, 0.5, alt);
	float nord = smoothstep(-0.1, 0.7, -nw.z) * (1.0 - cima);
	float muschio = clamp((nord * (0.3 + 0.7 * fess) + 0.3 * cima * fess) * smoothstep(0.5, 0.82, r.g * 0.6 + rf.g * 0.4) * 1.3, 0.0, 1.0);
	c = mix(c, vec3(0.04, 0.062, 0.01) * (0.4 + 3.0 * lumin(c)), muschio * 0.75);
	float licheni = smoothstep(0.82, 0.95, rf.b * 0.7 + r.a * 0.3) * smoothstep(0.45, 0.7, alt);
	c = mix(c, mix(vec3(0.36, 0.39, 0.28), vec3(0.52, 0.3, 0.05), cima * 0.7), licheni * (0.45 + 0.25 * nord + 0.2 * cima));
	// i buchi fra le pietre hanno già la loro ombra cotta: qui solo un fondo perché non diventino mai neri
	c = max(c, vec3(0.07, 0.057, 0.04));
	// il piede: ombra di contatto e terra rossa schizzata dalla pioggia
	float h = v_mondo.y - quota_suolo(v_mondo.xz) + (r.b - 0.5) * 0.12;
	c = mix(c, c * vec3(0.85, 0.74, 0.63), (1.0 - smoothstep(0.05, 0.3, h)) * 0.55);
	float piede = mix(0.6, 1.0, smoothstep(-0.05, 0.3, h));
	c *= piede;
	c *= 1.0 - 0.35 * bagnato * (1.0 - 0.4 * licheni);
	// lontano le fughe si fondono nel colore medio della pietra: il muretto non diventa una carta da parati,
	// ma restano le pietre chiare e scure e gli incavi (sennò da in alto sembrava un tubo liscio)
	float lontano = smoothstep(11.0, 36.0, dist);
	if (lontano > 0.0) {
		c = mix(c, textureLod(pietre, uv, 6.5).rgb * vec3(0.98, 0.93, 0.84) * (0.82 + 0.36 * r.r) * piede * (1.0 - 0.3 * bagnato), lontano * 0.34);
		float sasso = textureLod(rumore, uv * 0.3 + 0.29, 1.0).b;
		c *= mix(1.0, mix(0.82, 1.14, smoothstep(0.32, 0.68, sasso)) * mix(0.84, 1.05, smoothstep(0.25, 0.6, alt)), lontano);
	}

	// di taglio le pietre si schiacciano in righe: si sfuma verso il loro colore medio, come viste da lontano
	vec3 piatta = normalize(mix(faccia * sign(dot(faccia, nw)), nw, 0.5));
	float radente = 1.0 - smoothstep(0.18, 0.6, abs(dot(normalize(CAMERA_POSITION_WORLD - v_mondo), piatta)));
	if (radente > 0.0) {
		// restano solo i corsi, per il lungo
		float corsi = textureLod(rumore, vec2((v_mondo.x + v_mondo.z) * 0.09, v_mondo.y * 1.15), 0.0).g;
		c = mix(c, textureLod(pietre, uv, 7.0).rgb * vec3(0.98, 0.93, 0.84) * (0.6 + 0.3 * r.r + 0.42 * corsi) * piede, radente * 0.9);
	}

	// di notte la pietra chiara si smorza come la terra
	ALBEDO = notturno(c * mix(1.0, 0.42, ora_notte));
	ROUGHNESS = mix(0.94, 0.55, bagnato * (0.4 + cima * 0.6));
	SPECULAR = 0.2;
	AO = piede * mix(mix(0.85, 1.0, smoothstep(0.15, 0.55, alt)), 1.0, radente);
	AO_LIGHT_AFFECT = 0.15;
	// il rimbalzo caldo della terra sulle facce in piedi: senza, le fughe in ombra risultano nere
	EMISSION = c * (vec3(0.19, 0.165, 0.14) * ora_giorno * (1.0 - cima * 0.7) + vec3(0.002, 0.003, 0.006) * ora_notte);
	// il rilievo, piegato lungo gli assi della stessa proiezione
	vec2 piega = (nm.rg * 2.0 - 1.0) * 0.85 * (1.0 - cima * 0.8) * (1.0 - 0.75 * radente);
	vec3 piegata = normalize(nw + (di_qua ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0)) * piega.x + vec3(0.0, 1.0, 0.0) * piega.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(piegata, 0.0)).xyz);
}
