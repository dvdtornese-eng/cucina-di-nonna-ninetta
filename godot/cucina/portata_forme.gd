extends RefCounted
## I piatti finiti che un mucchio di pezzi non sa mostrare: torte, dolci al cucchiaio, biscotti, salse, vasetti,
## liquori. Una riga di Portata.PIATTI li chiede col sesto campo: [tipo, …]. Il piatto sotto lo mette Portata.

const Cibo := preload("res://cucina/cibo.gd")
const Forme := preload("res://cucina/forme.gd")


static func metti(padre: Node3D, f: Array) -> void:
	match str(f[0]):
		"torta": _torta(padre, Color(str(f[1])), Color(str(f[2])), Color(str(f[3])), str(f[4]) if f.size() > 4 else "")
		"anello": _anello(padre, Vector3.ZERO, 0.052, 0.024, Color(str(f[1])), str(f[2]) if f.size() > 2 else "")
		"cupola": _cupola(padre, Color(str(f[1])), Color(str(f[2])), Color(str(f[3])))
		"coppa": _coppa(padre, f.slice(1))
		"ciotola": _ciotola(padre, Color(str(f[1])), StringName(str(f[2])) if f.size() > 2 else &"")
		"mucchio": _mucchio(padre, str(f[1]), int(f[2]), Color(str(f[3])))
		"vasetto": _vasetto(padre, Color(str(f[1])))
		"liquore": _liquore(padre, Color(str(f[1])))
		"frittata": _frittata(padre, StringName(str(f[1])), int(f[2]))
		"ossobuco": _ossobuco(padre)
		"tonnato": _tonnato(padre)
		"cuddhura": _cuddhura(padre)
		"cappelletti": _cappelletti(padre)


static func _tinta(c: Color) -> StandardMaterial3D:
	return Forme.materiale(c, 0.55)


# ---------------------------------------------------------------- torte


## Una torta col suo spicchio tirato fuori: si vedono la crosta di fianco e il dentro
static func _torta(padre: Node3D, sopra: Color, crosta: Color, dentro: Color, sopra_che: String) -> void:
	const R := 0.074
	const H := 0.032
	Forme.pezzo(padre, _settore(R, H, 0.62, TAU, Vector3.ZERO, sopra, crosta, dentro), Cibo.materiale(0.7), Vector3(0, 0.007, 0))
	var via := Vector3(cos(0.31), 0, sin(0.31)) * 0.022
	Forme.pezzo(padre, _settore(R, H, 0.04, 0.58, via, sopra, crosta, dentro), Cibo.materiale(0.7), Vector3(0, 0.007, 0))
	if sopra_che == "grata":  # le strisce di frolla della crostata
		var frolla := _tinta(crosta.lightened(0.12))
		for k: int in [-2, -1, 0, 1, 2]:
			for giro: float in [0.785, -0.785]:
				var mezzo := sqrt(maxf(0.0, R * R * 0.72 - pow(k * 0.022, 2.0)))
				var s := Forme.pezzo(padre, Forme.lastra(mezzo * 2.0, 0.006, 0.0035, 0.002, 0.001), frolla)
				s.rotation.y = giro
				s.position = Basis(Vector3.UP, giro) * Vector3(0, 0.0075 + H + (0.0014 if giro > 0.0 else 0.0), k * 0.022)
	elif sopra_che == "zucchero":
		_granelli(padre, Color.WHITE, 110, R * 0.8, 0.008 + H, 0.0026)
	elif sopra_che == "pinoli":
		_granelli(padre, Color("e8d3a0"), 34, R * 0.75, 0.009 + H, 0.0052)


static func _settore(r: float, h: float, a0: float, a1: float, via: Vector3, sopra: Color, crosta: Color, dentro: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := maxi(4, int((a1 - a0) / TAU * 72))
	var p := func(a: float, k: float, y: float) -> Vector3:
		var smerlo := 1.0 + 0.022 * cos(a * 26.0) * k
		return via + Vector3(cos(a) * r * k * smerlo, y, sin(a) * r * k * smerlo)
	for j in n:
		var a := lerpf(a0, a1, float(j) / n)
		var b := lerpf(a0, a1, float(j + 1) / n)
		var chiaro := sopra.lightened(0.04 * sin(j * 2.7))
		_tri(st, Vector3.UP, chiaro, via + Vector3(0, h, 0), p.call(b, 0.86, h), p.call(a, 0.86, h))
		_quadro(st, Vector3.UP, crosta.lightened(0.08), p.call(a, 0.86, h), p.call(b, 0.86, h), p.call(b, 0.98, h * 0.93), p.call(a, 0.98, h * 0.93))
		var fuori := Vector3(cos((a + b) / 2.0), 0, sin((a + b) / 2.0))
		_quadro(st, fuori, crosta, p.call(a, 0.98, h * 0.93), p.call(b, 0.98, h * 0.93), p.call(b, 1.0, 0.0), p.call(a, 1.0, 0.0))
	if a1 - a0 < TAU - 0.01:  # le due facce del taglio: fondo di pasta, dentro, pelle di sopra
		for faccia: Array in [[a0, -1.0], [a1, 1.0]]:
			var a: float = faccia[0]
			var normale := Vector3(-sin(a), 0, cos(a)) * float(faccia[1])
			var quote := [0.0, h * 0.22, h * 0.86, h]
			var tinte := [crosta, dentro, sopra]
			for q in 3:
				_quadro(st, normale, tinte[q], p.call(a, 0.0, quote[q + 1]), p.call(a, 0.97, quote[q + 1]), p.call(a, 0.98, quote[q]), p.call(a, 0.0, quote[q]))
	return st.commit()


static func _tri(st: SurfaceTool, n: Vector3, c: Color, a: Vector3, b: Vector3, d: Vector3) -> void:
	# il davanti è il giro orario visto da fuori: al rovescio la luce arrivava da sotto e la torta pareva grigia
	for v: Vector3 in ([a, d, b] if (b - a).cross(d - a).dot(n) > 0.0 else [a, b, d]):
		st.set_normal(n)
		st.set_color(c)
		st.add_vertex(v)


static func _quadro(st: SurfaceTool, n: Vector3, c: Color, a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
	_tri(st, n, c, a, b, d)
	_tri(st, n, c, a, d, e)


static func _anello(padre: Node3D, dove: Vector3, raggio: float, grosso: float, colore: Color, sopra_che: String) -> void:
	var t := TorusMesh.new()
	t.inner_radius = raggio - grosso
	t.outer_radius = raggio + grosso
	t.rings = 40
	t.ring_segments = 14
	Forme.pezzo(padre, Forme.grumi(_maglia(t), grosso * 0.08), _tinta(colore), dove + Vector3(0, 0.007 + grosso * 0.8, 0)).scale.y = 0.85
	if sopra_che == "zucchero":
		var granelli := _granelli(padre, Color.WHITE, 90, grosso * 0.6, 0.0, 0.0028)
		var mm := granelli.multimesh
		for i in mm.instance_count:
			var a := i * 2.39996
			var qui := raggio + Cibo.caso(i, 31) * grosso * 0.6
			mm.set_instance_transform(i, Transform3D(mm.get_instance_transform(i).basis, dove + Vector3(cos(a) * qui, 0.006 + grosso * 1.62, sin(a) * qui)))


static func _maglia(p: PrimitiveMesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p.get_mesh_arrays())
	return m


static func _granelli(padre: Node3D, colore: Color, quanti: int, raggio: float, quota: float, grandi: float) -> MultiMeshInstance3D:
	var s := SphereMesh.new()
	s.radius = grandi / 2.0
	s.height = grandi * 0.6
	s.radial_segments = 6
	s.rings = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s
	mm.instance_count = quanti
	for i in quanti:
		var k := sqrt((i + 0.5) / quanti) * raggio
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.3), Vector3(cos(i * 2.39996) * k, quota, sin(i * 2.39996) * k)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Forme.materiale(colore, 0.6)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(n)
	return n


# ---------------------------------------------------------------- al cucchiaio


## Il dolce sformato: fianco, calotta caramellata e la salsa attorno
static func _cupola(padre: Node3D, corpo: Color, sopra: Color, salsa: Color) -> void:
	Forme.pezzo(padre, Forme.tornio([Vector2(0.092, 0.0), Vector2(0.086, 0.003), Vector2(0.001, 0.0035)], 44), Forme.materiale(salsa, 0.12), Vector3(0, 0.0065, 0))
	var profilo := [Vector2(0.064, 0.0), Vector2(0.062, 0.012), Vector2(0.055, 0.032), Vector2(0.049, 0.041), Vector2(0.036, 0.046), Vector2(0.001, 0.047)]
	var tinta := func(i: int, a: float) -> Color:
		return sopra if i >= 3 else corpo.darkened(0.05 * absf(sin(a * 9.0)))
	Forme.pezzo(padre, Forme.tornio(profilo, 44, tinta), Cibo.materiale(0.25), Vector3(0, 0.008, 0))


## La coppa di vetro con gli strati, dal fondo in su; l'ultimo colore è la guarnizione
static func _coppa(padre: Node3D, strati: Array) -> void:
	var vetro := ShaderMaterial.new()
	vetro.shader = preload("res://cucina/vetro.gdshader")
	vetro.render_priority = 1
	Forme.pezzo(padre, Forme.tornio([Vector2(0.001, 0.0), Vector2(0.04, 0.002), Vector2(0.01, 0.009), Vector2(0.009, 0.024), Vector2(0.038, 0.032),
		Vector2(0.063, 0.052), Vector2(0.07, 0.08), Vector2(0.072, 0.09)], 40), vetro, Vector3(0, 0.007, 0))
	var orlo := [Vector2(0.038, 0.035), Vector2(0.051, 0.044), Vector2(0.061, 0.055), Vector2(0.065, 0.066), Vector2(0.067, 0.075)]
	var quanti := strati.size() - 1
	var sotto := Vector2(0.012, 0.032)
	for s in quanti:
		var su: Vector2 = orlo[clampi(int(float(s + 1) / quanti * orlo.size()) - 1, 0, orlo.size() - 1)]
		var m := Forme.materiale(Color(str(strati[s])), 0.4)
		Forme.pezzo(padre, Forme.tornio([Vector2(sotto.x, sotto.y), Vector2(su.x * 0.985, su.y), Vector2(0.001, su.y + 0.001)], 40), m, Vector3(0, 0.007, 0))
		sotto = su
	var cima := Color(str(strati[quanti]))
	Forme.pezzo(padre, Cibo._palla(Vector3(0.014, 0.012, 0.014), cima.darkened(0.15), cima, 0.08, 7, 14), Cibo.materiale(0.3), Vector3(0.008, 0.007 + sotto.y + 0.008, 0.004))


## La ciotola di maiolica con la salsa, e il ciuffo di ciò che la nomina
static func _ciotola(padre: Node3D, salsa: Color, sopra: StringName) -> void:
	Forme.pezzo(padre, Forme.tornio([Vector2(0.001, 0.0), Vector2(0.042, 0.002), Vector2(0.07, 0.022), Vector2(0.082, 0.048), Vector2(0.076, 0.049),
		Vector2(0.064, 0.026), Vector2(0.04, 0.012), Vector2(0.001, 0.01)], 44), Forme.smalto(), Vector3(0, 0.007, 0))
	var orlo := TorusMesh.new()
	orlo.inner_radius = 0.0755
	orlo.outer_radius = 0.083
	orlo.rings = 40
	orlo.ring_segments = 8
	Forme.pezzo(padre, orlo, _tinta(Color("2f5d8c")), Vector3(0, 0.055, 0))
	var tinta := func(i: int, a: float) -> Color:
		return salsa.lightened(0.07 * maxf(0.0, sin(a * 2.0 + i * 1.7)))
	Forme.pezzo(padre, Forme.tornio([Vector2(0.072, 0.0), Vector2(0.05, 0.003), Vector2(0.025, 0.0015), Vector2(0.001, 0.004)], 44, tinta), Cibo.materiale(0.3), Vector3(0, 0.043, 0))
	if sopra != &"":
		for k in 3:
			var f := Forme.pezzo(padre, Cibo.maglia(sopra), Cibo.materiale(0.55), Vector3(cos(k * 2.1) * 0.012, 0.05 + 0.001 * k, sin(k * 2.1) * 0.012))
			f.rotation.y = k * 2.1


# ---------------------------------------------------------------- biscotti e bocconi


## `quanti` pezzi a mucchio: tondo (amaretti, cipolline), bislungo, rombo, anello, quadro
static func _mucchio(padre: Node3D, forma: String, quanti: int, colore: Color) -> void:
	var maglia: Mesh
	var alto := 0.012
	match forma:
		"tondo": maglia = Cibo._palla(Vector3(0.019, 0.012, 0.019), colore.darkened(0.14), colore.lightened(0.1), 0.14, 5, 14)
		"bislungo": maglia = Forme.lastra(0.056, 0.022, 0.012, 0.009, 0.004)
		"rombo": maglia = Forme.lastra(0.03, 0.03, 0.011, 0.004, 0.003)
		"quadro": maglia = Forme.lastra(0.028, 0.028, 0.02, 0.003, 0.002)
		"anello":
			var t := TorusMesh.new()
			t.inner_radius = 0.01
			t.outer_radius = 0.022
			t.rings = 20
			t.ring_segments = 8
			maglia = t
	var m := Cibo.materiale(0.6) if forma == "tondo" else _tinta(colore)
	for i in quanti:
		var giro := i * 2.39996
		var piano := 0 if i < quanti * 3 / 5 else (1 if i < quanti - 1 else 2)
		var k: float = [sqrt((i + 0.5) / (quanti * 0.6)) * 0.068, 0.03, 0.002][piano]
		var p := Forme.pezzo(padre, maglia, m, Vector3(cos(giro) * k, 0.008 + alto * (0.6 + piano * 0.95), sin(giro) * k))
		p.rotation = Vector3(0.18 * Cibo.caso(i, 33) * piano, giro * 1.7, 0.18 * Cibo.caso(i, 34) * piano)
		if forma == "rombo":
			p.scale = Vector3(1.35, 1.0, 0.8)
		elif forma == "tondo":
			p.scale = Vector3.ONE * (0.9 + 0.2 * absf(Cibo.caso(i, 35)))


# ---------------------------------------------------------------- dispensa


static func _vasetto(padre: Node3D, dentro: Color) -> void:
	var vetro := ShaderMaterial.new()
	vetro.shader = preload("res://cucina/vetro.gdshader")
	vetro.render_priority = 1
	Forme.pezzo(padre, Forme.tornio([Vector2(0.001, 0.0), Vector2(0.041, 0.0), Vector2(0.046, 0.008), Vector2(0.046, 0.07), Vector2(0.036, 0.08), Vector2(0.036, 0.09)], 36), vetro, Vector3(0, 0.007, 0))
	Forme.pezzo(padre, Forme.tornio([Vector2(0.001, 0.002), Vector2(0.042, 0.004), Vector2(0.043, 0.064), Vector2(0.001, 0.066)], 36), Forme.materiale(dentro, 0.25), Vector3(0, 0.007, 0))
	# il coperchio di carta col suo spago
	Forme.pezzo(padre, Forme.tornio([Vector2(0.046, 0.084), Vector2(0.042, 0.096), Vector2(0.026, 0.099), Vector2(0.001, 0.1)], 36), _tinta(Color("e9ddc2")), Vector3(0, 0.007, 0))
	var spago := TorusMesh.new()
	spago.inner_radius = 0.037
	spago.outer_radius = 0.041
	spago.rings = 32
	spago.ring_segments = 6
	Forme.pezzo(padre, spago, _tinta(Color("8a5a2c")), Vector3(0, 0.092, 0))


static func _liquore(padre: Node3D, dentro: Color) -> void:
	var vetro := ShaderMaterial.new()
	vetro.shader = preload("res://cucina/vetro.gdshader")
	vetro.render_priority = 1
	var liquido := Forme.materiale(dentro, 0.08)
	var bottiglia := Vector3(-0.035, 0.007, -0.02)
	Forme.pezzo(padre, Forme.tornio([Vector2(0.001, 0.0), Vector2(0.029, 0.0), Vector2(0.032, 0.008), Vector2(0.032, 0.085), Vector2(0.012, 0.112), Vector2(0.011, 0.14)], 32), vetro, bottiglia)
	Forme.pezzo(padre, Forme.tornio([Vector2(0.001, 0.003), Vector2(0.028, 0.004), Vector2(0.029, 0.08), Vector2(0.001, 0.082)], 32), liquido, bottiglia)
	Forme.pezzo(padre, Forme.tornio([Vector2(0.012, 0.0), Vector2(0.012, 0.016), Vector2(0.001, 0.018)], 16), _tinta(Color("b98c54")), bottiglia + Vector3(0, 0.136, 0))
	for posto: Vector3 in [Vector3(0.032, 0.007, 0.012), Vector3(0.0, 0.007, 0.052)]:
		Forme.pezzo(padre, Forme.tornio([Vector2(0.001, 0.0), Vector2(0.014, 0.001), Vector2(0.004, 0.006), Vector2(0.004, 0.018), Vector2(0.017, 0.03), Vector2(0.019, 0.05)], 28), vetro, posto)
		Forme.pezzo(padre, Forme.tornio([Vector2(0.001, 0.022), Vector2(0.015, 0.03), Vector2(0.016, 0.042), Vector2(0.001, 0.043)], 28), liquido, posto)


# ---------------------------------------------------------------- secondi e feste


## La frittata tonda, dorata a chiazze, con ciò che ha dentro che affiora
static func _frittata(padre: Node3D, cosa: StringName, quanti: int) -> void:
	var tinta := func(i: int, a: float) -> Color:
		var chiazza := clampf(sin(a * 3.0 + i * 2.3) * sin(a * 5.0 - i * 1.1), 0.0, 1.0)
		return Color("e8b63c").lerp(Color("a8661c"), chiazza * 0.8 + (0.35 if i >= 3 else 0.0))
	var profilo := [Vector2(0.001, 0.02), Vector2(0.03, 0.021), Vector2(0.058, 0.02), Vector2(0.079, 0.017), Vector2(0.088, 0.01), Vector2(0.085, 0.001)]
	profilo.reverse()
	Forme.pezzo(padre, Forme.grumi(Forme.tornio(profilo, 48, tinta), 0.0016), Cibo.materiale(0.45), Vector3(0, 0.006, 0))
	for i in quanti:
		var k := sqrt((i + 0.5) / quanti) * 0.066
		var p := Forme.pezzo(padre, Cibo.maglia(cosa), Cibo.materiale(0.4), Vector3(cos(i * 2.39996) * k, 0.026, sin(i * 2.39996) * k))
		p.rotation.y = i * 4.1
		p.scale = Vector3(0.8, 0.5, 0.8)


static func _ossobuco(padre: Node3D) -> void:
	Forme.pezzo(padre, Forme.tornio([Vector2(0.096, 0.0), Vector2(0.08, 0.004), Vector2(0.001, 0.005)], 40), Forme.materiale(Color("9a3c18"), 0.2), Vector3(0, 0.0065, 0))
	for k in 3:
		var dove := Vector3(cos(k * 2.1 + 0.4) * 0.044, 0.0, sin(k * 2.1 + 0.4) * 0.044)
		# la carne coi bordi sfrangiati, poi l'osso largo col midollo nel mezzo
		var carne := Forme.tornio([Vector2(0.001, 0.0), Vector2(0.03, 0.001), Vector2(0.036, 0.009), Vector2(0.031, 0.018), Vector2(0.012, 0.019), Vector2(0.001, 0.018)], 22)
		var pezzo := Forme.pezzo(padre, Forme.grumi(carne, 0.0045), _tinta(Color("8a4424").darkened(0.08 * k)), dove + Vector3(0, 0.01, 0))
		pezzo.scale = Vector3(1.1, 1.0, 0.9)
		pezzo.rotation.y = k * 1.3
		_anello(padre, dove + Vector3(0, 0.0205, 0), 0.012, 0.004, Color("f6ecd2"), "")
		Forme.pezzo(padre, Forme.tornio([Vector2(0.0095, 0.0), Vector2(0.001, 0.0025)], 20), _tinta(Color("d8a060")), dove + Vector3(0, 0.0315, 0))


## Fettine sottili una sull'altra, la salsa di tonno, i capperi e due spicchi di limone
static func _tonnato(padre: Node3D) -> void:
	Forme.pezzo(padre, Forme.tornio([Vector2(0.094, 0.0), Vector2(0.08, 0.003), Vector2(0.001, 0.004)], 44), Forme.materiale(Color("e8d8a4"), 0.2), Vector3(0, 0.0065, 0))
	var orlo := Forme.tornio([Vector2(0.031, 0.0), Vector2(0.029, 0.003), Vector2(0.001, 0.003)], 22)
	var cuore := Forme.tornio([Vector2(0.0255, 0.0), Vector2(0.001, 0.0008)], 22)
	for k in 9:
		var a := k * TAU / 8.0
		var dove := Vector3(cos(a) * 0.046, 0.0105 + 0.0009 * k, sin(a) * 0.046) if k < 8 else Vector3(0, 0.014, 0)
		var fetta := Node3D.new()
		fetta.position = dove
		fetta.rotation = Vector3(0.0, -a, 0.06)
		fetta.scale = Vector3(1.0, 1.0, 0.82)
		padre.add_child(fetta)
		Forme.pezzo(fetta, orlo, _tinta(Color("a8705a")))
		Forme.pezzo(fetta, cuore, _tinta(Color("d9a590").lightened(0.05 * (k % 3))), Vector3(0, 0.0031, 0))
	var salsa := _tinta(Color("eee0ac"))
	for k in 6:
		var velo := Forme.pezzo(padre, Forme.grumi(Forme.tornio([Vector2(0.018, 0.0), Vector2(0.012, 0.004), Vector2(0.001, 0.0045)], 16), 0.003), salsa,
			Vector3(cos(k * 2.39996) * 0.012 * k * 0.6, 0.0205, sin(k * 2.39996) * 0.012 * k * 0.6))
		velo.scale = Vector3(1.0, 0.7, 0.8)
		velo.rotation.y = k * 1.1
	_granelli(padre, Color("5f7028"), 18, 0.062, 0.025, 0.0075)
	for k in 2:
		var spicchio := Forme.pezzo(padre, _settore(0.03, 0.012, -0.55, 0.55, Vector3.ZERO, Color("fbe88a"), Color("f0c818"), Color("fdf2b0")), Cibo.materiale(0.3),
			Vector3(0.052 + 0.012 * k, 0.01, 0.058 - 0.022 * k))
		spicchio.rotation.y = 0.9 + k * 0.5


static func _cuddhura(padre: Node3D) -> void:
	_anello(padre, Vector3.ZERO, 0.056, 0.018, Color("c98a3c"), "")
	for a: float in [0.6, 3.74]:
		var u := Forme.pezzo(padre, Cibo.maglia(&"uovo"), Cibo.materiale(0.35), Vector3(cos(a) * 0.056, 0.042, sin(a) * 0.056))
		u.rotation.y = -a + PI / 2.0
		for giro: float in [-0.5, 0.5]:  # le due striscioline che tengono l'uovo
			var s := Forme.pezzo(padre, Forme.lastra(0.05, 0.007, 0.004, 0.002, 0.001), _tinta(Color("dca552")), u.position + Vector3(0, 0.017, 0))
			s.rotation.y = -a + giro


static func _cappelletti(padre: Node3D) -> void:
	var forme := load("res://cucina/forma_forme.gd") as GDScript
	for i in 15:
		var k := sqrt((i + 0.5) / 15.0) * 0.07
		var maglia: Mesh = forme.call(&"_cappelletto", 1.0, i, Color("e8c872"))
		var p := Forme.pezzo(padre, maglia, Cibo.materiale(0.6), Vector3(cos(i * 2.39996) * k, 0.009 + 0.011 * float(i < 5), sin(i * 2.39996) * k))
		p.rotation.y = i * 2.7
		p.scale = Vector3.ONE * 1.2
