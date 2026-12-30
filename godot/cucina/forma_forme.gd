extends RefCounted
## I pezzi che si formano a mano oltre a orecchiette, sagne e gnocchi: palline, taralli (e ciambelle),
## cappelletti, salami. `k` va da 0 (il pezzo di partenza) a 1 (finito). Poi la forchetta e la grattugia.

const Cibo := preload("res://cucina/cibo.gd")


## La maglia del pezzo: `tipo` = pallina, tarallo, cappelletto, salame
static func maglia(tipo: StringName, k: float, seme: int, c: Color, schiacciata: bool = false) -> ArrayMesh:
	match tipo:
		&"tarallo":
			return _tarallo(k, seme, c)
		&"cappelletto":
			return _cappelletto(k, seme, c)
		&"salame":
			return _rotolino(k, seme, c)
		&"disco":
			return _disco(k)
		&"cuddhura":
			return _cuddhura(k, seme, c)
		&"rustico":
			return _rustico(k, seme, c)
	return _pallina(k, seme, c, schiacciata)


## Da pezzo storto a palla liscia (gli amaretti alla fine si schiacciano)
static func _pallina(k: float, seme: int, c: Color, schiacciata: bool) -> ArrayMesh:
	# parte da una cucchiaiata lunga e ruvida: deve vedersi subito che il dito la fa tonda
	var mezzi := Vector3(0.028, 0.009, 0.014).lerp(Vector3(0.019, 0.018, 0.019), k)
	if schiacciata:
		var giu := clampf((k - 0.65) / 0.35, 0.0, 1.0)
		mezzi = mezzi.lerp(Vector3(0.023, 0.009, 0.023), giu)
	return Cibo._palla(mezzi, c.darkened(0.14), c.lightened(0.1), lerpf(0.62, 0.05, k), 101 + seme, 16)


## Un salame che rotolandolo si allunga e da storto si fa tondo; in quello di cioccolato spuntano i biscotti, tondi
static func _rotolino(k: float, seme: int, c: Color) -> ArrayMesh:
	var lungo := lerpf(0.036, 0.068, k)
	var r := lerpf(0.027, 0.022, k)
	var forma := Cibo._rumore(111 + seme, 38.0)
	forma.fractal_octaves = 1  # bozzi larghi e morbidi: quelli fitti facevano un bordo a punte
	var velo := Cibo._rumore(131 + seme, 60.0)
	var dolce := c.v < 0.45  # scuro: è di cioccolato (gli altri rotoli sono di pasta)
	# i pezzi di biscotto (posto e raggio): di misura fissa, allungando il salame si allontanano fra loro
	var pezzi: Array[Vector4] = []
	for i in (36 if dolce else 0):
		var n := seme * 50 + i
		var t := Cibo.caso(n, 21) * 0.9
		var a := Cibo.caso(n, 22) * PI
		var rr := r * sqrt(maxf(0.004, 1.0 - pow(absf(t), 5.0)))
		pezzi.append(Vector4(t * lungo, sin(a) * rr, cos(a) * rr, 0.0056 + 0.0022 * Cibo.caso(n, 23)))
	var quanto_biscotto := func(p: Vector3) -> float:
		var q := 0.0
		for b in pezzi:
			if absf(p.x - b.x) < b.w:
				q = maxf(q, smoothstep(b.w, b.w * 0.55, p.distance_to(Vector3(b.x, b.y, b.z))))
		return q
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 48.0 * 2.0 - 1.0
		var rr := r * sqrt(maxf(0.004, 1.0 - pow(absf(t), 5.0)))
		var p := Vector3(t * lungo, sin(a) * rr, cos(a) * rr)
		var sotto: float = quanto_biscotto.call(p) * 0.07
		return p * (1.0 + forma.get_noise_3dv(p) * lerpf(0.2, 0.06, k) + sotto)
	var tinta := func(p: Vector3) -> Color:
		var n := velo.get_noise_3dv(p)
		if not dolce:
			return c.lerp(c.lightened(0.3), clampf(n * 1.6, 0.0, 1.0)).darkened(clampf(-n * 0.3, 0.0, 0.2))
		var cacao := c.lerp(c.lightened(0.2), clampf(n * 1.8, 0.0, 1.0)).darkened(clampf(-n * 0.35, 0.0, 0.2))
		var biscotto := Color("c89c60").darkened(clampf(-n * 0.5, 0.0, 0.25))
		return cacao.lerp(biscotto, quanto_biscotto.call(p / (1.0 + forma.get_noise_3dv(p) * lerpf(0.2, 0.06, k))))
	return Cibo._solido(49, 40, punto, tinta)


## Il bastoncino di pasta che si chiude ad anello: stessa lunghezza, sempre più curvo
static func _tarallo(k: float, seme: int, c: Color) -> ArrayMesh:
	const PASSI := 24
	const SPICCHI := 8
	const R := 0.022
	var lungo := TAU * R * lerpf(0.6, 1.0, k)  # il cordoncino di partenza è corto: lunghi si accavallavano
	var giro := maxf(0.001, k * TAU)
	var raggio := lungo / giro
	var bozzi := Cibo._rumore(121 + seme, 80.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PASSI + 1:
		var t := float(i) / PASSI - 0.5
		var a := t * giro
		var centro := Vector3(sin(a) * raggio, 0, raggio * (1.0 - cos(a)) - R * k)
		var fuori := Vector3(-sin(a), 0, cos(a))
		var spesso := 0.0072 * (1.0 if k > 0.95 else sqrt(maxf(0.1, 1.0 - pow(absf(t * 2.0), 8.0))))
		for j in SPICCHI:
			var b := TAU * j / SPICCHI
			var p := centro + (fuori * cos(b) + Vector3.UP * sin(b)) * spesso
			st.set_color(c.darkened(clampf(0.08 - bozzi.get_noise_3dv(p) * 0.2, 0.0, 0.2)))
			st.add_vertex(p)
	for i in PASSI:
		for j in SPICCHI:
			var q := i * SPICCHI + j
			var r := i * SPICCHI + (j + 1) % SPICCHI
			for v: int in [q, r, q + SPICCHI, r, r + SPICCHI, q + SPICCHI]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## Il disco col suo ripieno si piega a mezzaluna (fino a 0,6), poi le due punte si uniscono
static func _cappelletto(k: float, seme: int, c: Color) -> ArrayMesh:
	const ANELLI := 7
	const SPICCHI := 28
	const R := 0.028
	var piega := clampf(k / 0.6, 0.0, 1.0) * PI * 0.93
	var curva := clampf((k - 0.6) / 0.4, 0.0, 1.0) * 74.0  # radianti al metro
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ANELLI:
		var u := float(i) / (ANELLI - 1)
		for j in SPICCHI:
			var a := TAU * j / SPICCHI
			var x := cos(a) * R * u
			var z := sin(a) * R * u
			# la gobba del ripieno, al centro
			var y := 0.0022 + 0.0085 * maxf(0.0, 1.0 - u * 1.9) * clampf(k * 3.0, 0.4, 1.0)
			if z > 0.0:  # la metà davanti si rovescia sopra l'altra
				y += sin(piega) * z + (0.004 if piega > 1.6 else 0.0) * u
				z = cos(piega) * z
			var p := Vector3(x, y, z)
			if curva > 0.0:
				var raggio := 1.0 / curva
				var giro := p.x * curva
				p = Vector3(sin(giro) * (raggio + p.z), p.y, cos(giro) * (raggio + p.z) - raggio)
			st.set_color(c.darkened(0.12 * float(i == ANELLI - 1) + 0.05 * float((i + j + seme) % 6 == 0)))
			st.add_vertex(p)
	for i in ANELLI - 1:
		for j in SPICCHI:
			var q := i * SPICCHI + j
			var r := i * SPICCHI + (j + 1) % SPICCHI
			for v: int in [q, r, q + SPICCHI, r, r + SPICCHI, q + SPICCHI]:
				st.add_index(v)
	st.generate_normals()
	if k >= 0.2:
		return st.commit()
	# il ripieno: un mucchietto a briciole, verde di prezzemolo qua e là (dipinto liscio sul disco pareva un tuorlo)
	var tutto := SurfaceTool.new()
	tutto.append_from(st.commit(), 0, Transform3D.IDENTITY)
	var briciola := Cibo._palla(Vector3(0.0052, 0.0042, 0.0048), Color("6e4226"), Color("b3825a"), 0.5, 73 + seme % 3, 7)
	var verde := Cibo._palla(Vector3(0.0028, 0.0024, 0.0028), Color("4f641f"), Color("7f9438"), 0.4, 74, 6)
	for n in 7:
		var a := n * 2.4 + seme
		var r := 0.0062 * sqrt(n / 6.0)
		tutto.append_from(briciola, 0, Transform3D(Basis(Vector3.UP, a * 3.0), Vector3(cos(a) * r, 0.0092 - r * 0.3, sin(a) * r)))
	for n in 3:
		var a := n * 2.1 + seme * 0.7
		tutto.append_from(verde, 0, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.006, 0.0118, sin(a) * 0.0055)))
	return tutto.commit()


## Il disco nella sfoglia: all'inizio non si vede, il solco gli si chiude intorno e poi si alza
static func _disco(k: float) -> ArrayMesh:
	var su := 0.006 * clampf((k - 0.7) / 0.3, 0.0, 1.0)
	var chiaro := Color("eeddae") if k >= 1.0 else Color("e6d29c").lerp(Color("eeddae"), k)
	var faccia := func(i: int, a: float) -> Vector3:
		var q: float = [0.02, 0.5, 1.0][i]
		return Vector3(cos(a) * q * 0.0285, su + 0.0006, sin(a) * q * 0.0285)
	var tinta := func(_p: Vector3) -> Color: return chiaro
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(3, 36, faccia, tinta), 0, Transform3D.IDENTITY)
	var fin := k * TAU
	if fin > 0.05:  # il solco: un nastro scuro che gira quanto ha girato il dito
		var asse := func(t: float) -> Vector3: return Vector3(cos(t * fin) * 0.0298, su + 0.0009, sin(t * fin) * 0.0298)
		var traverso := func(t: float) -> Vector3: return Vector3(cos(t * fin), 0, sin(t * fin)) * 0.0016
		st.append_from(Cibo.nastro(40, asse, traverso, Color("a8864e"), Color("8f6f3c")), 0, Transform3D.IDENTITY)
	return st.commit()


## La cuddhura con l'uovo: la pasta tonda, l'uovo col guscio nel mezzo e due striscioline che lo fermano a croce
static func _cuddhura(k: float, seme: int, c: Color) -> ArrayMesh:
	const ALTA := 0.013
	var bozzi := Cibo._rumore(141 + seme, 45.0)
	var punto := func(i: int, a: float) -> Vector3:
		var q: float = [0.02, 0.6, 0.94, 1.0, 0.94, 0.6, 0.02][i]
		var r := q * (1.0 + 0.05 * sin(a * 7.0 + seme))  # l'orlo appena smerlato
		return Vector3(cos(a) * r * 0.062, [0.0, 0.0, 0.002, 0.006, 0.01, ALTA, ALTA][i], sin(a) * r * 0.056)
	var tinta := func(p: Vector3) -> Color:
		return c.darkened(clampf(0.06 - bozzi.get_noise_3dv(p) * 0.3, 0.0, 0.18))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(7, 40, punto, tinta), 0, Transform3D.IDENTITY)
	st.append_from(Cibo._palla(Vector3(0.019, 0.014, 0.024), Color("c68a58"), Color("e3b68a"), 0.0, 142, 18), 0, Transform3D(Basis.IDENTITY, Vector3(0, ALTA + 0.009, 0)))
	# ogni strisciolina scavalca l'uovo: prima una, poi l'altra
	for n in 2:
		var fin := clampf(k * 2.0 - n, 0.0, 1.0)
		if fin <= 0.02:
			continue
		var mezzo: float = 0.021 if n == 0 else 0.026  # quanto è largo l'uovo da quella parte
		var asse := func(t: float) -> Vector3:
			var x := lerpf(-0.046, -0.046 + 0.092 * fin, t)
			var u := minf(1.0, absf(x) / mezzo)
			var y := ALTA + 0.0015 + 0.0232 * sqrt(1.0 - u * u) + n * 0.0008
			return Vector3(x, y, 0) if n == 0 else Vector3(0, y, x)
		var traverso := func(_t: float) -> Vector3: return Vector3(0, 0, 0.0042) if n == 0 else Vector3(-0.0042, 0, 0)
		st.append_from(Cibo.nastro(20, asse, traverso, c.darkened(0.12), c.darkened(0.2)), 0, Transform3D.IDENTITY)
	return st.commit()


## Il rustico: il disco col suo ripieno, il disco grande che scende a coprirlo e il bordo che si chiude tutt'intorno
static func _rustico(k: float, seme: int, c: Color) -> ArrayMesh:
	var sfoglia := Color("eeddae")
	var disco := func(r: float, cupola: float) -> ArrayMesh:
		var punto := func(i: int, a: float) -> Vector3:
			var q: float = [0.02, 0.5, 0.82, 1.0][i]
			return Vector3(cos(a) * q * r, cupola * (1.0 - q * q), sin(a) * q * r)
		var tinta := func(p: Vector3) -> Color: return sfoglia.darkened(0.1 * clampf(Vector2(p.x, p.z).length() / r * 3.0 - 2.2, 0.0, 1.0))
		return Cibo._solido(4, 28, punto, tinta)
	var st := SurfaceTool.new()
	var chiude := clampf(k / 0.4, 0.0, 1.0)
	var base := func(i: int, a: float) -> Vector3:
		var q: float = [0.02, 0.8, 1.0, 0.9][i]
		return Vector3(cos(a) * q * 0.031, [0.004, 0.004, 0.002, 0.0][i], sin(a) * q * 0.031)
	var chiaro := func(_p: Vector3) -> Color: return sfoglia.darkened(0.08)
	st.append_from(Cibo._solido(4, 28, base, chiaro), 0, Transform3D.IDENTITY)
	if chiude < 0.95:
		st.append_from(Cibo._palla(Vector3(0.017, 0.007, 0.017), Color("efe6cc"), Color("fdf8e8"), 0.25, 143 + seme % 3, 14), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.008, 0)))
		for n in 4:
			var a := n * 1.7 + seme
			st.append_from(Cibo._palla(Vector3(0.0052, 0.004, 0.0052), Color("a72a16"), Color("d8482a"), 0.3, 144, 8), 0, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.008, 0.0145, sin(a) * 0.008)))
	if k > 0.0:
		var su := lerpf(0.045, 0.0045, chiude)
		st.append_from(disco.call(0.035, lerpf(0.004, 0.017, chiude)), 0, Transform3D(Basis.IDENTITY, Vector3(0, su, 0)))
	# i segni delle dita sul bordo, uno dopo l'altro
	var segni := int(clampf((k - 0.4) / 0.6, 0.0, 1.0) * 18.0)
	for n in segni:
		var a := TAU * n / 18.0 + seme
		st.append_from(Cibo._palla(Vector3(0.0038, 0.0028, 0.0038), sfoglia.darkened(0.14), sfoglia, 0.1, 145, 7), 0, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.032, 0.0065, sin(a) * 0.032)))
	return st.commit()


## Una forchetta vera: quattro rebbi appuntiti che curvano in su, il collo stretto e il manico che si allarga.
## I rebbi vanno verso -z, il manico finisce a z = 0,13.
static func forchetta() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sezioni := func(assi: Array) -> void:  # [centro, mezza larghezza, mezzo spessore] una dopo l'altra
		const N := 10
		for s in assi.size() - 1:
			for j in N:
				var a0 := TAU * j / N
				var a1 := TAU * (j + 1) / N
				var p := func(k: int, a: float) -> Vector3:
					return (assi[k][0] as Vector3) + Vector3(cos(a) * assi[k][1], sin(a) * assi[k][2], 0)
				for v: Vector3 in [p.call(s, a0), p.call(s + 1, a0), p.call(s, a1), p.call(s, a1), p.call(s + 1, a0), p.call(s + 1, a1)]:
					st.add_vertex(v)
	for k in 4:
		var x := (k - 1.5) * 0.0082
		sezioni.call([[Vector3(x * 0.92, 0.011, -0.05), 0.0004, 0.0004], [Vector3(x, 0.0065, -0.035), 0.0022, 0.0013],
			[Vector3(x, 0.0038, -0.01), 0.0028, 0.0017], [Vector3(x, 0.0042, 0.012), 0.003, 0.0018]])
	sezioni.call([[Vector3(0, 0.0042, 0.008), 0.0152, 0.0018], [Vector3(0, 0.005, 0.02), 0.011, 0.0022], [Vector3(0, 0.008, 0.038), 0.0042, 0.0026],
		[Vector3(0, 0.0085, 0.06), 0.0048, 0.0028], [Vector3(0, 0.0075, 0.1), 0.0085, 0.0034], [Vector3(0, 0.0065, 0.125), 0.009, 0.0034],
		[Vector3(0, 0.0062, 0.132), 0.001, 0.001]])
	st.generate_normals()
	return st.commit()




## La grattugia di latta col manico di legno: lamiera chiara coi due bordi rialzati, i denti lucidi col foro scuro.
## Dà [maglia, materiale] per ogni parte
static func grattugia() -> Array:
	var lamiera := SurfaceTool.new()
	lamiera.append_from(_indicizzata(Forme.lastra(0.07, 0.105, 0.004, 0.008, 0.0012)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.002, -0.008)))
	var bordo := _indicizzata(Forme.lastra(0.0065, 0.108, 0.008, 0.003, 0.0012))
	for lato: float in [-1.0, 1.0]:
		lamiera.append_from(bordo, 0, Transform3D(Basis.IDENTITY, Vector3(lato * 0.034, 0.004, -0.008)))
	lamiera.append_from(_indicizzata(Forme.lastra(0.018, 0.022, 0.005, 0.004, 0.0012)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.0035, 0.053)))
	var denti := SurfaceTool.new()
	var fori := SurfaceTool.new()
	var punta := CylinderMesh.new()
	punta.top_radius = 0.0022
	punta.bottom_radius = 0.0042
	punta.height = 0.0026
	punta.radial_segments = 7
	punta.rings = 0
	var buco := CylinderMesh.new()
	buco.top_radius = 0.0017
	buco.bottom_radius = 0.0017
	buco.height = 0.0004
	buco.radial_segments = 7
	buco.rings = 0
	for i in 8:
		for j in 4:
			var x := (j - 1.5) * 0.0135 + (0.0033 if i % 2 == 1 else -0.0033)
			var z := -0.05 + i * 0.0122
			denti.append_from(punta, 0, Transform3D(Basis.IDENTITY, Vector3(x, 0.0053, z)))
			fori.append_from(buco, 0, Transform3D(Basis.IDENTITY, Vector3(x, 0.0068, z)))
	return [[lamiera.commit(), Forme.materiale(Color("aeb6bd"), 0.36, 0.55)], [denti.commit(), Forme.materiale(Color("e4e8ea"), 0.24, 0.45)],
		[fori.commit(), Forme.materiale(Color("3c4146"), 0.6, 0.2)],
		[Forme.lastra(0.022, 0.07, 0.014, 0.01, 0.004), Forme.legno(), Vector3(0, 0.0045, 0.094)]]


## Unendo maglie con e senza indici, quelle senza sparirebbero
static func _indicizzata(m: ArrayMesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(m, 0, Transform3D.IDENTITY)
	st.index()
	return st.commit()
