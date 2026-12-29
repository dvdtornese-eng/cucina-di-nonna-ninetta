extends RefCounted
## I cibi come arrivano in tavola: la pasta grossa e riconoscibile, la verdura cotta e scura, il ragù a grumi.
## Le usa `cibo.gd` (`maglia`); stanno qui perché quel file è già lungo.

const Cibo := preload("res://cucina/cibo.gd")

const SUGO := Color("b23418")


## La sagna 'ncannulata: un nastro largo girato stretto su se stesso, pieno come un cordone, che nel piatto fa un
## arco. Gli orli chiari disegnano la spirale. `seme` cambia la curva
static func sagna(seme: int) -> ArrayMesh:
	var raggio := 0.05 + 0.016 * seme
	var arco := 2.8 - 0.65 * seme
	const PASSI := 90
	const LATI := 12
	var lunga := raggio * arco
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PASSI + 1:
		var t := float(i) / PASSI
		var g := (t - 0.5) * arco
		var mosso := 1.0 + 0.14 * sin(t * TAU + seme * 2.0)
		var mezzo := Vector3(sin(g) * raggio * mosso, 0.0085 + 0.004 * sin(t * PI * (1 + seme)), cos(g) * raggio * mosso - raggio * 0.82)
		var fuori := Vector3(sin(g), 0, cos(g))
		var giro := t * lunga / 0.031 * TAU + seme * 1.3  # un giro ogni tre centimetri
		var uno := fuori * cos(giro) + Vector3.UP * sin(giro)
		var due := Vector3.UP * cos(giro) - fuori * sin(giro)
		var capo := 0.55 + 0.45 * minf(1.0, sin(PI * t) * 4.0)
		for j in LATI:
			var a := TAU * j / LATI
			st.set_color(Color("d6a040").lerp(Color("fbe29c"), pow(absf(cos(a)), 3.0)))
			st.add_vertex(mezzo + (uno * cos(a) * 0.0098 + due * sin(a) * 0.0038) * capo)
	for i in PASSI:
		for j in LATI:
			var a := i * LATI + j
			var b := i * LATI + (j + 1) % LATI
			for v: int in [a, b, a + LATI, b, b + LATI, a + LATI]:
				st.add_index(v)
	st.generate_normals()
	return _vela(st.commit(), 41 + seme, 0.16)


## Il maccherone: un tubetto rigato, bucato, appena curvo
static func maccherone() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LUNGO := 8
	const SPICCHI := 28
	for dentro in 2:
		for i in LUNGO + 1:
			var t := float(i) / LUNGO
			for j in SPICCHI:
				var a := TAU * j / SPICCHI
				var r := 0.0055 if dentro == 1 else 0.0092 * (1.0 + (0.07 if j % 2 == 0 else -0.04))
				st.set_color(Color("b9822e") if dentro == 1 else (Color("efc766") if j % 2 == 0 else Color("dca845")))
				st.add_vertex(Vector3((t - 0.5) * 0.034 + sin(a) * r * 0.35 * (t * 2.0 - 1.0), cos(a) * r + 0.009 + sin(t * PI) * 0.0028, sin(a) * r))
	var riga := (LUNGO + 1) * SPICCHI
	for dentro in 2:
		for i in LUNGO:
			for j in SPICCHI:
				var a := dentro * riga + i * SPICCHI + j
				var b := dentro * riga + i * SPICCHI + (j + 1) % SPICCHI
				for v: int in [a, b, a + SPICCHI, b, b + SPICCHI, a + SPICCHI]:
					st.add_index(v)
	for capo in [0, LUNGO]:  # gli orli chiari del taglio
		for j in SPICCHI:
			var a: int = capo * SPICCHI + j
			var b: int = capo * SPICCHI + (j + 1) % SPICCHI
			for v: int in [a, b, a + riga, b, b + riga, a + riga]:
				st.add_index(v)
	st.generate_normals()
	return _vela(st.commit(), 53, 0.2)


## La cima di rapa cotta: il fiore a grappolo di boccioli, il gambo chiaro e una fogliolina appassita
static func cima() -> ArrayMesh:
	var st := SurfaceTool.new()
	var bocciolo := Cibo._palla(Vector3(0.0046, 0.0044, 0.0046), Color("1f3a0c"), Color("4d701c"), 0.3, 71, 9)
	for i in 14:
		var k := sqrt((i + 0.5) / 14.0)
		var a := i * 2.39996
		var dove := Vector3(cos(a) * 0.012 * k, 0.012 - 0.006 * k * k + 0.0012 * (i % 3), sin(a) * 0.012 * k - 0.008)
		st.append_from(bocciolo, 0, Transform3D(Basis(Vector3.UP, i * 1.9).scaled_local(Cibo.misura(i)), dove))
	var asse := func(t: float) -> Vector3: return Vector3(sin(t * 3.0) * 0.003, 0.008 - 0.004 * t, -0.006 + t * 0.03)
	var traverso := func(t: float) -> Vector3: return Vector3(0.0036 * (1.0 - 0.4 * t), 0, 0)
	st.append_from(Cibo.nastro(8, asse, traverso, Color("8a9c4c"), Color("5c7426"), 0.8), 0, Transform3D.IDENTITY)
	for lato: float in [-1.0, 1.0]:
		var giro := Basis(Vector3.UP, lato * 0.8)
		st.append_from(foglia_cotta(int(lato) + 2), 0, Transform3D(giro.scaled_local(Vector3.ONE * 0.45), Vector3(lato * 0.011, 0.004, 0.006)))
	return st.commit()


## La foglia di rapa o di cicoria dopo la pentola: scura, morbida, stropicciata
static func foglia_cotta(seme: int) -> ArrayMesh:
	var maglia := Cibo.foglia(0.066, 0.038, Color("213d0d"), Color("5d7a2b"), 0.2, seme)
	var r := Cibo._rumore(83 + seme, 46.0)
	var dati := maglia.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	for i in punti.size():
		var p := punti[i]
		punti[i] = p + Vector3(r.get_noise_3dv(p * 1.3) * 0.006, r.get_noise_3dv(p + Vector3(1, 2, 3)) * 0.013 + absf(p.x) * 0.25, r.get_noise_3dv(p - Vector3(3, 1, 2)) * 0.004)
	dati[Mesh.ARRAY_VERTEX] = punti
	var st := SurfaceTool.new()
	var grezza := ArrayMesh.new()
	grezza.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	st.create_from(grezza, 0)
	st.generate_normals()
	return st.commit()


## Il ragù: un grumo di carne e pomodoro, scuro
static func ragu() -> ArrayMesh:
	return Cibo._palla(Vector3(0.0115, 0.0068, 0.0095), Color("4e0e06"), Color("a52a10"), 0.55, 91, 14)


## Il peperoncino a pezzetti
static func peperoncino() -> ArrayMesh:
	return Cibo._palla(Vector3(0.0052, 0.0018, 0.003), Color("8f1008"), Color("d92b16"), 0.25, 97, 8)


## Il sugo che vela la pasta: a chiazze, dove il rumore passa la soglia
static func _vela(maglia: ArrayMesh, seme: int, soglia: float) -> ArrayMesh:
	var r := Cibo._rumore(seme, 36.0)
	var dati := maglia.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var tinte: PackedColorArray = dati[Mesh.ARRAY_COLOR]
	for i in punti.size():
		tinte[i] = tinte[i].lerp(SUGO, clampf((r.get_noise_3dv(punti[i]) - soglia) * 3.0, 0.0, 0.85))
	dati[Mesh.ARRAY_COLOR] = tinte
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return m
