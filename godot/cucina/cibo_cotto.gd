extends RefCounted
## La carne (cruda e rosolata), le patate e le cipolle cotte e i carciofi: i pezzi grandi, che si guardano da vicino.
## Le usa `cibo.gd` (`maglia`); stanno qui perché quel file è già lungo. La carne cotta è bruna, con la crosticina e
## l'osso che sporge: quella cruda, liscia e rossa, servita in tavola pareva prosciutto.

const Cibo := preload("res://cucina/cibo.gd")


## Un pezzo di agnello o di coniglio con l'osso: cruda è rosa scuro col grasso, `cotta` è rosolata e laccata.
## Il pezzo è tagliato a tocchi, e l'osso segato spunta appena: lungo e col nodo in punta pareva una coscia di pollo.
static func carne(cotta: bool) -> ArrayMesh:
	var forma := Cibo._rumore(11, 36.0)
	var chiazze := Cibo._rumore(12, 48.0)
	var punto := func(i: int, a: float) -> Vector3:
		# i poli del pezzo stanno ai capi (lungo x), sennò in cima si vedeva la stella delle facce
		var t := -PI / 2.0 + PI * i / 14.0
		var q := Vector3(sin(t), cos(t) * sin(a), cos(t) * cos(a))
		q = Vector3(signf(q.x) * pow(absf(q.x), 0.62), signf(q.y) * pow(absf(q.y), 0.7), signf(q.z) * pow(absf(q.z), 0.66))
		var p := q * Vector3(0.027, 0.018, 0.023)
		return p * (1.0 + forma.get_noise_3dv(p) * 0.22 + chiazze.get_noise_3dv(p * 1.6) * 0.05)
	var tinta := func(p: Vector3) -> Color:
		var k := clampf(0.5 + forma.get_noise_3dv(p * 1.5) * 1.4, 0.0, 1.0)
		var grasso := clampf((p.z - 0.0165 + forma.get_noise_3dv(p * 3.0) * 0.008) * 260.0, 0.0, 1.0)  # la falda su un fianco
		if cotta:
			# rosolata: bruno caldo, più dorata sopra, con le macchie scure dove ha toccato il fondo
			var c := Color("4f1d0c").lerp(Color("86391a"), k)
			c = c.lerp(Color("b06a30"), clampf(p.y * 30.0 + chiazze.get_noise_3dv(p) * 1.8 - 0.45, 0.0, 0.8))
			c = c.lerp(Color("d3a467"), grasso * 0.8)
			return c.lerp(Color("3a1606"), clampf(-chiazze.get_noise_3dv(p * 1.4) * 4.0 - 0.7, 0.0, 0.75))
		var cruda := Color("8a3a34").lerp(Color("bd6a60"), k)
		cruda = cruda.lerp(Color("efdcc8"), grasso)
		return cruda.lerp(Color("e6cfc0"), clampf(absf(chiazze.get_noise_3dv(p)) * -8.0 + 0.9, 0.0, 0.7))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(15, 20, punto, tinta), 0, Transform3D.IDENTITY)
	# l'osso: una sezione corta, schiacciata, col taglio piatto e il midollo scuro
	var osso := Color("d9bd8c") if cotta else Color("efe4d2")
	var midollo := Color("6b351c") if cotta else Color("8e463c")
	var profilo := [Vector2(0.012, 0.0072), Vector2(0.035, 0.0074), Vector2(0.0385, 0.007), Vector2(0.0388, 0.004),
		Vector2(0.039, 0.0038), Vector2(0.0391, 0.0002)]
	var fusto := func(i: int, a: float) -> Vector3:
		var v: Vector2 = profilo[i]
		return Vector3(v.x, sin(a) * v.y * 0.66 + 0.001, cos(a) * v.y * 1.34 - 0.004)
	var avorio := func(p: Vector3) -> Color:
		if p.x > 0.0387:  # la faccia segata
			return midollo if Vector2((p.y - 0.001) / 0.66, (p.z + 0.004) / 1.34).length() < 0.0041 else osso
		return Color("8a5a2a" if cotta else "c9a796").lerp(osso, clampf((p.x - 0.02) * 110.0, 0.0, 1.0))
	st.append_from(Cibo._solido(profilo.size(), 12, fusto, avorio), 0, Transform3D.IDENTITY)
	return st.commit()


## La cozza sul mezzo guscio: scura fuori, col bordo di madreperla e il frutto arancio
static func cozza() -> ArrayMesh:
	var mezza := func(t: float) -> float:  # a punta dalla cerniera, larga e tonda in fondo
		return 0.0125 * pow(maxf(0.0, sin(PI * pow(clampf(t * 0.98 + 0.01, 0.0, 1.0), 1.35))), 0.7) + 0.0004
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 16.0
		var r: float = mezza.call(t)
		var su := sin(a) * r * 0.62
		if su > 0.0:  # la faccia aperta: il guscio è un piatto, il frutto si gonfia in mezzo
			var dentro := 1.0 - Vector2(((t - 0.5) * 0.058 - 0.007) / 0.016, (cos(a) * r - 0.001) / 0.0068).length_squared()
			su = 0.0004 + 0.0048 * sqrt(maxf(0.0, dentro))
		return Vector3((t - 0.5) * 0.058, su, cos(a) * r)
	var tinta := func(p: Vector3) -> Color:
		if p.y < 0.0:
			return Color("10131f").lerp(Color("333c5c"), clampf(absf(p.z) * 70.0 - 0.3, 0.0, 0.5))
		var d := Vector2((p.x - 0.007) / 0.016, (p.z - 0.001) / 0.0068).length()
		if d > 1.0:  # l'interno del guscio, blu madreperla scuro
			return Color("1a1f33").lerp(Color("4d567a"), clampf(1.5 - d, 0.0, 1.0))
		var frutto := Color("f0a040").lerp(Color("c9701e"), clampf(d * 1.6 - 0.6, 0.0, 1.0))
		# la piega scura in mezzo: senza, il frutto tondo nel guscio pareva un'iride
		return frutto.lerp(Color("6e3410"), clampf(1.0 - absf(p.z - 0.001 - sin(p.x * 260.0) * 0.0012) / 0.0016, 0.0, 0.8))
	return Cibo._solido(17, 20, punto, tinta)


## La fetta di patata sottile, cruda: chiara in mezzo, con l'orlo più giallo
static func fetta_patata() -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var v: Vector2 = [Vector2(0.0004, -0.0011), Vector2(0.0232, -0.0011), Vector2(0.0245, 0.0), Vector2(0.0232, 0.0011),
			Vector2(0.012, 0.0012), Vector2(0.0004, 0.0012)][i]
		return Vector3(cos(a) * v.x * (1.0 + 0.07 * sin(a * 3.0)), v.y, sin(a) * v.x * 0.82)
	var tinta := func(p: Vector3) -> Color:
		var k := Vector2(p.x, p.z).length() / 0.022
		if k > 1.02:
			return Color("9a6f33")  # il filo di buccia: senza, parevano mezze uova
		return Color("f0dc96").lerp(Color("d3a23c"), clampf(k * 1.6 - 0.7, 0.0, 1.0))
	return Cibo._solido(6, 18, punto, tinta)


## La fetta di zucchina: tonda, con la buccia scura, la polpa chiara e i semi in mezzo
static func fetta_zucchina() -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var v: Vector2 = [Vector2(0.0004, -0.0012), Vector2(0.0185, -0.0012), Vector2(0.0198, 0.0), Vector2(0.0185, 0.0012),
			Vector2(0.0115, 0.0013), Vector2(0.006, 0.0013), Vector2(0.0004, 0.0013)][i]
		return Vector3(cos(a) * v.x, v.y, sin(a) * v.x)
	var tinta := func(p: Vector3) -> Color:
		var r := Vector2(p.x, p.z).length()
		if r > 0.0182:
			return Color("2f5a1e")
		if r < 0.012 and absf(sin(atan2(p.z, p.x) * 4.0)) > 0.7:
			return Color("cdbd72")  # i semi
		return Color("e6edb8").lerp(Color("b4cf7c"), clampf(r * 140.0 - 1.6, 0.0, 1.0))
	return Cibo._solido(7, 24, punto, tinta)


## La patata fritta o arrosto: spicchio dorato con le punte e le facce più brune
static func patata_rosolata() -> ArrayMesh:
	var bozzi := Cibo._rumore(13, 34.0)
	var crosta := Cibo._rumore(14, 75.0)
	var punto := func(i: int, a: float) -> Vector3:
		var t := -PI / 2.0 + PI * i / 8.0
		var q := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))
		q = Vector3(signf(q.x) * pow(absf(q.x), 0.7), signf(q.y) * pow(absf(q.y), 0.7), signf(q.z) * pow(absf(q.z), 0.7))
		var p := q * Vector3(0.021, 0.0135, 0.016)
		return p * (1.0 + bozzi.get_noise_3dv(p) * 0.3)
	var tinta := func(p: Vector3) -> Color:
		var c := Color("c98f34").lerp(Color("e8bd5e"), clampf(0.5 + bozzi.get_noise_3dv(p * 2.0) * 1.3, 0.0, 1.0))
		return c.lerp(Color("8c4a12"), clampf(crosta.get_noise_3dv(p) * 3.2 - 0.25, 0.0, 0.85))
	return Cibo._solido(9, 14, punto, tinta)


## La cipolla stufata a lungo: l'arco si ammoscia e prende il color ambra
static func cipolla_cotta() -> ArrayMesh:
	var asse := func(t: float) -> Vector3:
		return Vector3((cos(t * 2.6 - 1.3) - 0.7) * 0.02, sin(t * 9.0) * 0.0006, sin(t * 2.6 - 1.3) * 0.02 + sin(t * 7.0) * 0.002)
	var traverso := func(t: float) -> Vector3: return Vector3(0.0027, 0.0004, 0) * (sin(PI * t) + 0.2)
	return Cibo.nastro(12, asse, traverso, Color("b9743a"), Color("8a4a1e"))


## Una brattea del carciofo: larga e tonda in basso, a punta in cima, a cucchiaio; verde alla base, viola in punta.
## Lunga lungo y, la faccia di fuori verso +z
static func _brattea(lungo: float, largo: float, seme: int) -> ArrayMesh:
	var grana := Cibo._rumore(17 + seme, 110.0)
	var passi := 8
	var lati := [-1.0, -0.66, -0.33, 0.0, 0.33, 0.66, 1.0]
	var n := lati.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in passi + 1:
		var t := float(i) / passi
		var mezzo := largo / 2.0 * sin(PI * (0.3 + 0.7 * pow(t, 1.25))) + 0.0004 * (1.0 - t)
		for k: float in lati:
			# il dorso gonfio, l'orlo che rientra, la punta che si piega in dentro
			var z := (1.0 - k * k) * largo * 0.2 - t * t * t * lungo * 0.12
			var p := Vector3(k * mezzo, t * lungo, z)
			var c := Color("8c9c4c").lerp(Color("4f6a2e"), clampf(t * 1.5 - 0.1, 0.0, 1.0))
			c = c.lerp(Color("5a2e52"), clampf((t - 0.62) * 3.0, 0.0, 0.9))
			c = c.lightened(0.22 if k == 0.0 and t < 0.7 else 0.0)  # la costa chiara
			c = c.lightened(0.18 if absf(k) > 0.9 and t < 0.62 else 0.0)  # l'orlo che stacca una foglia dall'altra
			st.set_color(c.darkened(clampf(grana.get_noise_3dv(p) * 0.35, -0.1, 0.18)))
			st.add_vertex(p)
	for i in passi:
		for j in n - 1:
			var a := i * n + j
			for v: int in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## Il carciofo intero: quattro giri di brattee che si coprono, chiusi in cima, e il gambo
static func carciofo_intero() -> ArrayMesh:
	var st := SurfaceTool.new()
	var cuore := Cibo._palla(Vector3(0.017, 0.022, 0.017), Color("5c6e30"), Color("7f9046"), 0.08, 43, 12)
	st.append_from(cuore, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)))
	# [quante, raggio della base, quota della base, lunghezza, larghezza, apertura in gradi (positiva = in fuori)]
	var giri := [[8, 0.015, -0.022, 0.034, 0.024, 24.0], [8, 0.015, -0.012, 0.035, 0.022, 10.0],
		[7, 0.012, -0.001, 0.033, 0.019, -5.0], [5, 0.007, 0.01, 0.027, 0.015, -12.0]]
	for g in giri.size():
		var d: Array = giri[g]
		var foglia := _brattea(d[3], d[4], g)
		for i in int(d[0]):
			var a := TAU * (i + 0.5 * (g % 2)) / int(d[0]) + 0.12 * Cibo.caso(i + g * 9, 5)
			var su := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, deg_to_rad(float(d[5]) + 5.0 * Cibo.caso(i + g * 9, 6)))
			st.append_from(foglia, 0, Transform3D(su, Vector3(sin(a), 0, cos(a)) * float(d[1]) + Vector3(0, d[2], 0)))
	var gambo := func(i: int, a: float) -> Vector3:
		var r: float = [0.0006, 0.0056, 0.005, 0.006, 0.009][i]
		return Vector3(cos(a) * r + [0.004, 0.004, 0.002, 0.0, 0.0][i], [-0.046, -0.046, -0.036, -0.027, -0.02][i], sin(a) * r)
	var verde := func(p: Vector3) -> Color: return Color("6e8238") if p.y > -0.044 else Color("cfd59a")
	st.append_from(Cibo._solido(5, 10, gambo, verde), 0, Transform3D.IDENTITY)
	return st.commit()


## Lo spicchio di carciofo cotto: il cuore tondo col pezzo di gambo, le punte delle foglie in fondo. Da una parte
## il taglio (le foglie una dentro l'altra), dall'altra il dorso a squame
static func spicchio_cotto() -> ArrayMesh:
	var chiazze := Cibo._rumore(18, 90.0)
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 14.0
		var squama := 1.0 + 0.09 * fposmod(t * 3.4 + 0.45 * absf(sin(a * 2.0)), 1.0)
		var r := (0.016 * pow(maxf(0.0, sin(PI * pow(t, 0.66))), 0.75) + 0.0008) * squama
		return Vector3(cos(a) * r, minf(0.0025, -sin(a) * r * 0.75), (0.5 - t) * 0.048)
	var tinta := func(p: Vector3) -> Color:
		var t := 0.5 - p.z / 0.048
		var bruciato := chiazze.get_noise_3dv(p)
		if p.y >= 0.0024:  # la faccia tagliata
			# le foglie una dentro l'altra fanno delle V verso il gambo, il cuore è chiaro e pieno
			var v := p.z + absf(p.x) * 1.7
			var c := Color("b3a24a").lerp(Color("7d7422"), smoothstep(0.6, 0.95, fposmod(v * 92.0, 1.0)))
			c = c.lerp(Color("d9c675"), clampf((0.46 - t) * 4.0 - absf(p.x) * 90.0 + 0.4, 0.0, 1.0))
			return c.lerp(Color("8a5418"), clampf(bruciato * 3.2 - 0.35 + absf(p.x) * 60.0 - 0.45, 0.0, 0.85))
		var squama := fposmod(t * 3.4 + 0.45 * absf(sin(atan2(-p.y, p.x) * 2.0)), 1.0)
		var fuori := Color("9a9a44").lerp(Color("55581f"), smoothstep(0.3, 1.0, squama))
		return fuori.lerp(Color("6a3a22"), clampf((t - 0.72) * 3.4 + bruciato * 1.5, 0.0, 0.8))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(15, 16, punto, tinta), 0, Transform3D.IDENTITY)
	var gambo := func(i: int, a: float) -> Vector3:
		var r: float = [0.0062, 0.005, 0.0044, 0.0003][i]
		return Vector3(cos(a) * r, -sin(a) * r * 0.75, [0.02, 0.029, 0.036, 0.0368][i])
	var chiaro := func(p: Vector3) -> Color: return Color("cfc06e") if p.z > 0.035 else Color("8f9240")
	st.append_from(Cibo._solido(4, 10, gambo, chiaro), 0, Transform3D.IDENTITY)
	return st.commit()


## Un tondo schiacciato fatto a griglia (non a spicchi: al centro i colori facevano la stella).
## `bordo` dà il contorno secondo l'angolo, `tinta` il colore delle due facce e del fianco
static func _disco(rx: float, rz: float, alto: float, bordo: Callable, tinta: Callable) -> ArrayMesh:
	const N := 36
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(i: int, j: int, su: float) -> Vector3:
		var u := 2.0 * i / N - 1.0
		var v := 2.0 * j / N - 1.0
		var q := Vector2(u * sqrt(1.0 - v * v * 0.5), v * sqrt(1.0 - u * u * 0.5))
		var k: float = bordo.call(q.angle())
		var spalla := smoothstep(0.82, 1.0, q.length())  # l'orlo un poco smussato
		return Vector3(q.x * rx * k, su * alto * (0.5 - 0.22 * spalla), q.y * rz * k)
	for su: float in [1.0, -1.0]:
		var base := 0 if su > 0.0 else (N + 1) * (N + 1)
		for j in N + 1:
			for i in N + 1:
				var p: Vector3 = punto.call(i, j, su)
				st.set_color(tinta.call(p))
				st.add_vertex(p)
		for j in N:
			for i in N:
				var q := base + j * (N + 1) + i
				var giro := [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]
				if su < 0.0:
					giro.reverse()
				for k: int in giro:
					st.add_index(k)
	# il fianco: le due facce si uniscono lungo il contorno
	var contorno: Array[Vector2i] = []
	for i in N:
		contorno.append(Vector2i(i, 0))
	for j in N:
		contorno.append(Vector2i(N, j))
	for i in N:
		contorno.append(Vector2i(N - i, N))
	for j in N:
		contorno.append(Vector2i(0, N - j))
	var primo := 2 * (N + 1) * (N + 1)
	for c in contorno:
		for su: float in [1.0, -1.0]:
			var p: Vector3 = punto.call(c.x, c.y, su)
			st.set_color(tinta.call(p * Vector3(1.0, 0.0, 1.0)))
			st.add_vertex(p)
	for n in contorno.size():
		var q := primo + n * 2
		var r := primo + (n + 1) % contorno.size() * 2
		for k: int in [q, q + 1, r, r, q + 1, r + 1]:
			st.add_index(k)
	st.generate_normals()
	return st.commit()


## La fiorentina: una fetta alta col suo filo di grasso e l'osso a T; `cotta` ha i segni della brace,
## cruda è rossa venata di bianco
static func bistecca(cotta: bool = true) -> ArrayMesh:
	var orlo := func(a: float) -> float: return 1.0 + 0.12 * sin(a * 2.0 + 0.7) + 0.06 * sin(a * 3.0)
	var vene := Cibo._rumore(65, 90.0)
	var tinta := func(p: Vector3) -> Color:
		var piatto := Vector2(p.x / 0.06, p.z / 0.045)
		var fuori := piatto.length() / float(orlo.call(piatto.angle()))
		if fuori > 0.86 and piatto.y > -0.2:
			return Color("e2c394") if cotta else Color("f1dcc4")
		if cotta:
			var riga := fposmod(p.x + p.z * 0.7, 0.024)
			var c := Color("8a4020").lerp(Color("6c2c14"), clampf(vene.get_noise_3dv(p) * 3.0, 0.0, 1.0))
			return c.lerp(Color("2e1308"), 1.0 - smoothstep(0.004, 0.008, riga))
		var rosso := Color("a3322c").lerp(Color("c0524a"), clampf(vene.get_noise_3dv(p * 0.6) * 2.0 + 0.5, 0.0, 1.0))
		return rosso.lerp(Color("eccfc0"), clampf(vene.get_noise_3dv(p * 1.3 + Vector3(5, 0, 2)) * 5.0 - 0.9, 0.0, 0.8))
	var st := SurfaceTool.new()
	st.append_from(_disco(0.06, 0.045, 0.018, orlo, tinta), 0, Transform3D.IDENTITY)
	# l'osso: il gambo lungo e la testa di traverso, pezzi a parte coi bordi netti
	var osso := Color("efe5cd")
	var gambo := func(t: float) -> Vector3: return Vector3(-0.008, 0.0099, lerpf(-0.027, 0.026, t))
	var largo_gambo := func(t: float) -> Vector3: return Vector3(0.0036 - 0.0018 * t, 0, 0)
	st.append_from(Cibo.nastro(8, gambo, largo_gambo, osso, osso.darkened(0.16)), 0, Transform3D.IDENTITY)
	var testa := func(t: float) -> Vector3: return Vector3(lerpf(-0.03, 0.016, t), 0.01, -0.027)
	var largo_testa := func(t: float) -> Vector3: return Vector3(0, 0, 0.0044 - 0.0014 * sin(PI * t))
	st.append_from(Cibo.nastro(8, testa, largo_testa, osso, osso.darkened(0.16)), 0, Transform3D.IDENTITY)
	return st.commit()


static func bistecca_cruda() -> ArrayMesh:
	return bistecca(false)


# ---------------------------------------------------------------- il mare


## Un pesciolino intero coricato sul fianco: dorso scuro, ventre chiaro, occhio e coda (testa verso +x)
static func _intero(dorso: Color, ventre: Color, riga: Color) -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 21.0
		var r := pow(sin(PI * clampf(t * 0.9 + 0.07, 0.0, 1.0)), 0.8)
		return Vector3(lerpf(-0.03, 0.034, t), sin(a) * 0.0062 * r, cos(a) * 0.012 * r)
	var tinta := func(p: Vector3) -> Color:
		if Vector2(p.x - 0.022, p.z + 0.002).length() < 0.0031:
			return Color("15110e")
		var c := dorso.lerp(ventre, clampf(0.5 + p.z * 85.0, 0.0, 1.0))
		return c.lerp(riga, clampf(1.0 - absf(p.z - 0.001) / 0.0022, 0.0, 0.8))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(22, 18, punto, tinta), 0, Transform3D.IDENTITY)
	var asse := func(t: float) -> Vector3: return Vector3(-0.027 - t * 0.018, 0.001, 0)
	var traverso := func(t: float) -> Vector3: return Vector3(0, 0, 0.0025 + t * 0.0105)
	st.append_from(Cibo.nastro(4, asse, traverso, dorso, dorso.darkened(0.2)), 0, Transform3D.IDENTITY)
	return st.commit()


static func pesce() -> ArrayMesh:
	return _intero(Color("56707e"), Color("e9e4da"), Color("98a9b0"))


static func triglia() -> ArrayMesh:
	return _intero(Color("b5432f"), Color("f0a98c"), Color("e3a33a"))


## I punti di una sezione a mattonella, a passo costante lungo il bordo (in larghezza `z`, in altezza `y`):
## con pochi punti sul piatto di sopra il colore dei vertici andrebbe a righe
static func _sezione(quanti: int, mezzo_z: float, mezzo_y: float) -> PackedVector2Array:
	var fitti := PackedVector2Array()
	var lunghi := PackedFloat32Array()
	for k in 361:
		var a := TAU * k / 360.0
		fitti.append(Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.35) * mezzo_z, signf(sin(a)) * pow(absf(sin(a)), 0.45) * mezzo_y))
		lunghi.append(0.0 if k == 0 else lunghi[k - 1] + fitti[k].distance_to(fitti[k - 1]))
	var punti := PackedVector2Array()
	var k := 0
	for j in quanti:
		var meta := lunghi[360] * j / quanti
		while lunghi[k + 1] < meta:
			k += 1
		punti.append(fitti[k].lerp(fitti[k + 1], inverse_lerp(lunghi[k], lunghi[k + 1], meta)))
	return punti


## Il trancio di baccalà, a mattonella: crudo è a falde d'avorio con la pelle grigia di sotto, fritto ha la crosta d'oro
static func _trancio(fritto: bool) -> ArrayMesh:
	var bordi := Cibo._rumore(83, 70.0)
	var macchie := Cibo._rumore(84, 60.0)
	var lentiggini := Cibo._rumore(85, 110.0)
	var righe := 18
	var spicchi := 28
	var sezione := _sezione(spicchi, 0.019, 0.0066)
	var punto := func(i: int, a: float) -> Vector3:
		var t := float(i) / (righe - 1)
		var capo := pow(maxf(0.0, sin(PI * t)), 0.14)
		var x := (t - 0.5) * 0.05
		var q := sezione[roundi(a * spicchi / TAU) % spicchi]
		var z := q.x * capo * (1.0 - 0.22 * t)
		var y := q.y * capo * (1.0 - 0.2 * t) * (1.0 if q.y > 0.0 else 0.6)
		z *= 1.0 + bordi.get_noise_3d(x, 0.0, signf(q.x) * 0.02) * 0.24
		x += signf(t - 0.5) * bordi.get_noise_3d(z * 3.0, t, 0.0) * 0.004 * pow(absf(t * 2.0 - 1.0), 6.0)
		if q.y > 0.002:
			y += macchie.get_noise_3d(x * 0.5, 0.0, z * 0.5) * (0.0016 if fritto else 0.0008)
		return Vector3(x, y, z)
	var tinta := func(p: Vector3) -> Color:
		var n := macchie.get_noise_3dv(p)
		var pelle := Color("5f6b69").lerp(Color("a3aba5"), clampf(0.5 + n * 2.0, 0.0, 1.0))
		if fritto:
			if p.y < -0.0012:
				return pelle.lerp(Color("7a5524"), 0.6)
			var fitto := lentiggini.get_noise_3dv(p)
			var crosta := Color("c98422").lerp(Color("e6a93f"), clampf(0.5 - n * 0.9 - fitto * 0.6, 0.0, 1.0))
			return crosta.lerp(Color("8a470d"), clampf(fitto * 2.5 - 0.5, 0.0, 0.8))
		var falda := smoothstep(0.6, 0.95, sin((p.x + absf(p.z) * 0.7 + n * 0.003) * 470.0))
		var polpa := Color("ece0c4").lerp(Color("bfa470"), falda * 0.8)
		if p.y < -0.0012:
			return pelle
		return polpa.lerp(pelle, smoothstep(0.012, 0.015, p.z))  # l'orlo di un lato tiene la pelle
	return Cibo._solido(righe, spicchi, punto, tinta)


static func baccala() -> ArrayMesh:
	return _trancio(false)


static func baccala_fritto() -> ArrayMesh:
	return _trancio(true)


## Un giro di spaghetti conditi: fili sottili arrotolati uno sull'altro
static func nido_spaghetti() -> ArrayMesh:
	var st := SurfaceTool.new()
	for k in 7:
		var centro := Vector2(cos(k * 2.4), sin(k * 2.4)) * 0.006 * (k % 3)
		var largo := 0.015 + 0.0022 * (k % 4)
		var filo := func(i: int, a: float) -> Vector3:
			var giro := k * 0.9 + TAU * 0.82 * i / 24.0
			var r := largo + cos(a) * 0.0019
			return Vector3(centro.x + cos(giro) * r, 0.002 + 0.0015 * (k % 5) + sin(a) * 0.0019 + 0.0015 * sin(giro * 2.0 + k), centro.y + sin(giro) * r * 0.82)
		var tinta := func(_p: Vector3) -> Color:
			return Color("f0cd70") if k % 2 == 0 else Color("e6ba55")
		st.append_from(Cibo._solido(25, 6, filo, tinta), 0, Transform3D.IDENTITY)
	return st.commit()


## La zeppola senza crema né amarena: l'anello di pasta che va nell'olio
static func zeppola_nuda() -> ArrayMesh:
	return _anello_zeppola().commit()


## La zeppola di San Giuseppe: l'anello di pasta bignè rigato dalla bocchetta, il ciuffo di crema e l'amarena
static func _anello_zeppola() -> SurfaceTool:
	var bozzi := Cibo._rumore(91, 110.0)
	var anello := func(i: int, a: float) -> Vector3:
		var giro := TAU * i / 32.0
		var r := 0.0128 * (1.0 + 0.09 * sin(a * 9.0 + giro * 3.0) + bozzi.get_noise_2d(cos(giro) * 0.03, sin(giro) * 0.03 + a * 0.01) * 0.12)
		var fuori := 0.025 + cos(a) * r
		return Vector3(cos(giro) * fuori, maxf(sin(a) * r * 0.82, -0.0062), sin(giro) * fuori)
	var dorato := func(p: Vector3) -> Color:
		var n := bozzi.get_noise_3dv(p * 1.4)
		var c := Color("c77f27").lerp(Color("efbd60"), clampf(0.5 + n * 1.7, 0.0, 1.0))
		return c.lerp(Color("f6d690"), clampf(p.y * 90.0 - 0.45, 0.0, 0.5))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(33, 18, anello, dorato), 0, Transform3D.IDENTITY)
	return st


static func zeppola() -> ArrayMesh:
	var st := _anello_zeppola()
	var ciuffo := func(i: int, a: float) -> Vector3:
		var t := i / 12.0
		var r := 0.0215 * pow(maxf(0.0, 1.0 - t), 0.7) * (1.0 + 0.2 * sin(a * 7.0 + t * 8.0)) + 0.0004
		return Vector3(cos(a) * r, 0.0035 + t * 0.019, sin(a) * r)
	var crema := func(p: Vector3) -> Color:
		return Color("eeb52c").lerp(Color("fbe390"), clampf(0.5 + 0.6 * sin(atan2(p.z, p.x) * 7.0 + (p.y - 0.0035) * 420.0), 0.0, 1.0))
	st.append_from(Cibo._solido(13, 35, ciuffo, crema), 0, Transform3D.IDENTITY)
	var ciliegia := func(i: int, a: float) -> Vector3:
		var v := -PI / 2.0 + PI * i / 7.0
		return Vector3(cos(v) * cos(a), sin(v) * 0.92, cos(v) * sin(a)) * 0.0078 + Vector3(0.001, 0.0255, 0)
	var amarena := func(p: Vector3) -> Color:
		return Color("4f0711").lerp(Color("c01a30"), clampf((p.y - 0.022) * 130.0, 0.0, 1.0))
	st.append_from(Cibo._solido(8, 12, ciliegia, amarena), 0, Transform3D.IDENTITY)
	return st.commit()


## Il rustico leccese: due dischi di sfoglia chiusi sul ripieno, la cupola lucida d'uovo e il fianco a strati
static func rustico() -> ArrayMesh:
	var bozzi := Cibo._rumore(97, 60.0)
	var profilo := [Vector2(0.001, 0.0), Vector2(0.036, 0.0), Vector2(0.043, 0.003), Vector2(0.046, 0.0065), Vector2(0.0445, 0.0085),
		Vector2(0.041, 0.0095), Vector2(0.0455, 0.012), Vector2(0.046, 0.015), Vector2(0.0425, 0.0165), Vector2(0.039, 0.0175),
		Vector2(0.041, 0.02), Vector2(0.037, 0.0235), Vector2(0.031, 0.0245), Vector2(0.028, 0.0232), Vector2(0.025, 0.026),
		Vector2(0.018, 0.0292), Vector2(0.009, 0.031), Vector2(0.001, 0.0314)]
	var punto := func(i: int, a: float) -> Vector3:
		var q: Vector2 = profilo[i]
		var onda := 1.0 + (0.022 * sin(a * 7.0 + 0.8) + bozzi.get_noise_3d(cos(a) * 0.04, q.y * 3.0, sin(a) * 0.04) * 0.09) * smoothstep(0.022, 0.04, q.x)
		var p := Vector3(cos(a) * q.x * onda, q.y, sin(a) * q.x * onda)
		p.y += bozzi.get_noise_3dv(p) * 0.0034 * smoothstep(0.018, 0.026, q.y)
		return p
	var tinta := func(p: Vector3) -> Color:
		var n := bozzi.get_noise_3dv(p * 1.8)
		var k := Vector2(p.x, p.z).length()
		if p.y < 0.023 and k > 0.037:  # gli strati della sfoglia
			var strato := clampf(0.5 + sin(p.y * 2100.0 + n * 3.0) * 1.2, 0.0, 1.0)
			return Color("c98a35").lerp(Color("f6d995"), strato)
		var c := Color("e6a73f").lerp(Color("b0620f"), clampf(1.0 - k / 0.04, 0.0, 1.0))
		c = c.lerp(Color("7c3a08"), clampf(n * 2.4 - 0.4, 0.0, 0.65))
		return c.lerp(Color("f7cf72"), clampf(-n * 2.2 - 0.35, 0.0, 0.6))
	return Cibo._solido(profilo.size(), 40, punto, tinta)


## La fetta di patata uscita dal forno: dorata, con l'orlo abbrustolito e le chiazze di crosta
static func patata_gratinata() -> ArrayMesh:
	var bozzi := Cibo._rumore(101, 75.0)
	var profilo := [Vector2(0.001, -0.0015), Vector2(0.023, -0.0015), Vector2(0.0252, 0.0), Vector2(0.023, 0.0014),
		Vector2(0.019, 0.0016), Vector2(0.015, 0.0016), Vector2(0.01, 0.0016), Vector2(0.005, 0.0016), Vector2(0.001, 0.0016)]
	var punto := func(i: int, a: float) -> Vector3:
		var v: Vector2 = profilo[i]
		var p := Vector3(cos(a) * v.x * (1.0 + 0.09 * sin(a * 3.0 + 0.5)), v.y, sin(a) * v.x * 0.8)
		p.y += bozzi.get_noise_2d(p.x, p.z) * 0.001 * clampf(v.x * 90.0, 0.0, 1.0)
		return p
	var tinta := func(p: Vector3) -> Color:
		var k := Vector2(p.x, p.z / 0.8).length() / 0.024
		var n := bozzi.get_noise_3dv(p * 1.6)
		var c := Color("f7dc7e").lerp(Color("b8620f"), clampf(k * 3.0 - 2.0, 0.0, 1.0))
		return c.lerp(Color("9a530f"), clampf(n * 3.0 - 0.5, 0.0, 0.85))
	return Cibo._solido(profilo.size(), 20, punto, tinta)


## Il pomodorino scoppiato in padella: schiacciato e grinzoso, con la spaccatura da cui esce la polpa
static func pomodoro_scoppiato() -> ArrayMesh:
	var grinze := Cibo._rumore(103, 85.0)
	var spacco := func(p: Vector3) -> float:
		return clampf(1.0 - absf(p.z - sin(p.x * 260.0) * 0.0022) / 0.0048, 0.0, 1.0) * clampf(p.y * 220.0, 0.0, 1.0) \
				* clampf(1.0 - absf(p.x) / 0.016, 0.0, 1.0)
	var punto := func(i: int, a: float) -> Vector3:
		var t := -PI / 2.0 + PI * i / 14.0
		var p := Vector3(cos(t) * cos(a) * 0.0175, sin(t) * 0.0095, cos(t) * sin(a) * 0.015)
		p *= 1.0 + grinze.get_noise_3dv(p) * 0.2
		p.y -= float(spacco.call(p)) * 0.003
		return p
	var tinta := func(p: Vector3) -> Color:
		var n := grinze.get_noise_3dv(p * 1.3)
		var buccia := Color("a5150a").lerp(Color("df3f18"), clampf(0.45 + n * 1.4, 0.0, 1.0))
		buccia = buccia.lerp(Color("520803"), clampf(n * 3.0 - 0.6, 0.0, 0.8))
		var k := Vector2(p.x / 0.0135, (p.z - sin(p.x * 260.0) * 0.0022) / 0.0042).length()
		if p.y > 0.0 and k < 1.0:
			return Color("e2601c") if grinze.get_noise_3dv(p * 6.0) < 0.3 else Color("eeb455")
		return buccia
	return Cibo._solido(15, 30, punto, tinta)


## Un tubo che si assottiglia lungo un arco: braccio di polpo arricciato, gambero
static func _curvo(da: float, a_: float, giro: Callable, grosso: Callable, tinta: Callable) -> ArrayMesh:
	var centro := func(t: float) -> Vector3:
		var g := lerpf(da, a_, t)
		var r: float = giro.call(t)
		return Vector3(cos(g) * r, grosso.call(t), sin(g) * r)
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 20.0
		var c: Vector3 = centro.call(t)
		var avanti: Vector3 = (centro.call(minf(t + 0.02, 1.0)) as Vector3) - (centro.call(maxf(t - 0.02, 0.0)) as Vector3)
		var lato := avanti.cross(Vector3.UP).normalized()
		var raggio: float = grosso.call(t) if i > 0 and i < 20 else 0.0003
		return c + (lato * cos(a) + Vector3.UP * sin(a)) * raggio
	var colore := func(p: Vector3) -> Color: return tinta.call(p)
	return Cibo._solido(21, 12, punto, colore)


static func polpo() -> ArrayMesh:
	var giro := func(t: float) -> float: return lerpf(0.02, 0.006, t)
	var grosso := func(t: float) -> float: return lerpf(0.0062, 0.0018, t)
	var tinta := func(p: Vector3) -> Color:
		if p.y < 0.0035:
			return Color("e8d5d0")  # sotto, le ventose chiare
		return Color("8c3c50").lerp(Color("b8657a"), clampf(sin(p.x * 700.0) * sin(p.z * 700.0), 0.0, 1.0))
	return _curvo(0.0, 4.6, giro, grosso, tinta)


static func gambero() -> ArrayMesh:
	var giro := func(_t: float) -> float: return 0.017
	var grosso := func(t: float) -> float: return lerpf(0.0078, 0.0022, t * t)
	var tinta := func(p: Vector3) -> Color:
		var a := atan2(p.z, p.x)
		return Color("e4662a").lerp(Color("f8bd86"), clampf(sin(a * 14.0) * 1.6 - 0.4, 0.0, 1.0))
	return _curvo(0.0, 4.1, giro, grosso, tinta)


## La seppia a listarelle: un nastro bianco un poco arcuato
static func seppia() -> ArrayMesh:
	var asse := func(t: float) -> Vector3: return Vector3((t - 0.5) * 0.046, 0.003 + sin(PI * t) * 0.006, sin(t * 4.0) * 0.004)
	var traverso := func(_t: float) -> Vector3: return Vector3(0, 0, 0.0062)
	return Cibo.nastro(10, asse, traverso, Color("f8f3ea"), Color("ddcdb6"), 0.3)


# ---------------------------------------------------------------- quello che va in padella


## La frittata di spinaci: un tondo dorato con l'orlo più cotto e le foglie che affiorano
static func frittata() -> ArrayMesh:
	var macchie := Cibo._rumore(61, 55.0)
	var orlo := func(a: float) -> float: return 1.0 + 0.035 * sin(a * 5.0 + 1.0)
	var tinta := func(p: Vector3) -> Color:
		var c := Color("e8b43a").lerp(Color("c9801f"), clampf(macchie.get_noise_3dv(p * 1.6) * 2.2, 0.0, 1.0))
		c = c.lerp(Color("4d6a22"), clampf(macchie.get_noise_3dv(p * 2.6 + Vector3(9, 0, 4)) * 6.0 - 1.1, 0.0, 0.85))
		return c.lerp(Color("9c5a16"), smoothstep(0.074, 0.088, Vector2(p.x, p.z).length()))
	return _disco(0.088, 0.088, 0.013, orlo, tinta)


## Una fetta di fungo: il cappello a mezza luna e il gambo corto e largo, piatti
static func fungo() -> ArrayMesh:
	var st := SurfaceTool.new()
	var cappello := func(i: int, a: float) -> Vector3:
		var q := PI * i / 8.0
		var v := Vector3(cos(a) * sin(q) * 0.019, sin(a) * sin(q) * 0.0042, -cos(q) * 0.013)
		if v.z > 0.0:
			v.z *= 0.25  # sotto il cappello è quasi dritto
		return v + Vector3(0, 0, -0.006)
	var bruno := func(p: Vector3) -> Color:
		return Color("7a4a26") if p.z < -0.012 or absf(p.x) > 0.015 else Color("e9d8b4")
	st.append_from(Cibo._solido(9, 18, cappello, bruno), 0, Transform3D.IDENTITY)
	var gambo := func(i: int, a: float) -> Vector3:
		var r: float = [0.0004, 0.0062, 0.0058, 0.0066, 0.0004][i]
		return Vector3(cos(a) * r, sin(a) * minf(r, 0.0038), [-0.007, -0.006, 0.006, 0.016, 0.0165][i])
	var chiaro := func(_p: Vector3) -> Color: return Color("efe2c2")
	st.append_from(Cibo._solido(5, 12, gambo, chiaro), 0, Transform3D.IDENTITY)
	return st.commit()


## Una scaloppina: la fettina sottile, rosa chiaro, col suo filo di grasso
static func fettina() -> ArrayMesh:
	var venature := Cibo._rumore(63, 70.0)
	var punto := func(i: int, a: float) -> Vector3:
		var q: float = [0.02, 0.55, 0.9, 1.0, 0.9, 0.55, 0.02][i]
		var k := q * (1.0 + 0.1 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 5.0))
		return Vector3(cos(a) * k * 0.033, [-0.0032, -0.003, -0.0024, 0.0, 0.0028, 0.0036, 0.004][i], sin(a) * k * 0.024)
	var tinta := func(p: Vector3) -> Color:
		var c := Color("c97f72").lerp(Color("dfa294"), clampf(0.5 + venature.get_noise_3dv(p) * 1.6, 0.0, 1.0))
		return c.lerp(Color("f1ddc9"), clampf(Vector2(p.x / 0.033, p.z / 0.024).length() * 7.0 - 6.0, 0.0, 1.0))
	return Cibo._solido(7, 26, punto, tinta)


## Un'acciuga diliscata: il filetto stretto, argento sui fianchi e scuro sul dorso
static func acciuga() -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 10.0
		var grosso := maxf(0.0004, sin(PI * clampf(t * 0.94 + 0.03, 0.0, 1.0)))
		return Vector3((t - 0.5) * 0.058, sin(a) * 0.0032 * grosso, cos(a) * 0.0075 * grosso + sin(t * PI) * 0.005)
	var tinta := func(p: Vector3) -> Color:
		var dorso := clampf((p.z - sin((p.x / 0.058 + 0.5) * PI) * 0.005) * 260.0, 0.0, 1.0)
		return Color("b9b2a4").lerp(Color("5d4a3a"), dorso)
	return Cibo._solido(11, 12, punto, tinta)


## La cozza ancora chiusa: due gusci neri a goccia, con un filo chiaro sul bordo dove si aprono
static func cozza_chiusa() -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 16.0
		var r := 0.0128 * pow(maxf(0.0, sin(PI * pow(clampf(t * 0.98 + 0.01, 0.0, 1.0), 1.35))), 0.7) + 0.0004
		return Vector3((t - 0.5) * 0.059, sin(a) * r * 0.66, cos(a) * r)
	var tinta := func(p: Vector3) -> Color:
		if absf(p.y) < 0.0011:
			return Color("8a7a5a")
		var righe := fposmod((p.x + absf(p.z) * 0.6) * 260.0, 1.0)
		return Color("141826").lerp(Color("2c3552"), righe * 0.7)
	return Cibo._solido(17, 20, punto, tinta)


## Un dadino di un centimetro, bianco: il colore lo dà chi lo mette nel mucchio
static func dado() -> ArrayMesh:
	var b := BoxMesh.new()
	b.size = Vector3(0.0135, 0.012, 0.0135)
	var dati := b.get_mesh_arrays()
	var bianchi := PackedColorArray()
	bianchi.resize((dati[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	bianchi.fill(Color.WHITE)
	dati[Mesh.ARRAY_COLOR] = bianchi
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return m


## Uno spicchio di cotogna cotta nello sciroppo: a mezzaluna, ambrato, più chiaro dove è passato il coltello
static func spicchio_cotogna() -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 12.0
		var r := 0.0105 * pow(maxf(0.0, sin(PI * t)), 0.6) + 0.0006
		var y := sin(a) * r if sin(a) > 0.0 else sin(a) * r * 0.35  # sotto il taglio è piatto
		return Vector3((t - 0.5) * 0.056, y, cos(a) * r * 0.8 + sin(PI * t) * 0.011 - 0.006)
	var tinta := func(p: Vector3) -> Color:
		if p.y < 0.001:
			return Color("f4c25a")
		return Color("e2942c").lerp(Color("b8641c"), clampf(p.y * 90.0 + absf(p.x) * 12.0 - 0.45, 0.0, 1.0))
	return Cibo._solido(13, 12, punto, tinta)


## Una sfoglia di cipolla arrostita sulla brace: lo spicchio curvo, dorato dentro e bruciacchiato agli orli
static func sfoglia_cipolla() -> ArrayMesh:
	const LUNGA := 10
	const LARGA := 6
	const R := 0.036
	var bruciato := Cibo._rumore(67, 120.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for faccia: int in [0, 1]:
		for i in LUNGA + 1:
			for j in LARGA + 1:
				var v := lerpf(-1.15, 1.15, float(i) / LUNGA)
				var u := lerpf(-0.6, 0.6, float(j) / LARGA) * cos(v * 0.9)  # si stringe in punta
				var r := R - faccia * 0.0022
				var p := Vector3(r * sin(v), R - r * cos(u) * cos(v), r * sin(u))
				var orlo := maxf(absf(float(j) / LARGA - 0.5), absf(float(i) / LUNGA - 0.5)) * 2.0
				var c := Color("d9a24a") if faccia == 1 else Color("a9601f")
				st.set_color(c.lerp(Color("3d1c08"), clampf((orlo - 0.6) * 2.2 + bruciato.get_noise_3dv(p) * 2.0 - 0.2, 0.0, 0.9)))
				st.add_vertex(p)
	for faccia: int in [0, 1]:
		var base := faccia * (LUNGA + 1) * (LARGA + 1)
		for i in LUNGA:
			for j in LARGA:
				var q := base + i * (LARGA + 1) + j
				var giro := [q, q + LARGA + 1, q + 1, q + 1, q + LARGA + 1, q + LARGA + 2]
				if faccia == 1:
					giro.reverse()
				for k: int in giro:
					st.add_index(k)
	st.generate_normals()
	return st.commit()
