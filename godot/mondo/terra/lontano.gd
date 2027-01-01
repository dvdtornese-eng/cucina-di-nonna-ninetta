extends Node3D
## La campagna lontana in piedi: file di ulivi, macchie, case bianche, pajare e il paese all'orizzonte, a sagome
## semplici. Da terra i campi dipinti si schiacciano in strisce: senza niente sopra la pianura pareva una tovaglia.
## Una maglia per quarto di giro (quelle dietro a chi guarda non si disegnano); la nebbia del cielo le schiarisce.

const Campagna := preload("res://mondo/verde/campagna.gd")
const MATERIALE := preload("res://materiali/terreno/lontano.gdshader")

const FINE := 400.0  ## metri: oltre, la nebbia copre tutto
const PAESI := [[Vector2(245, -92), 90, Vector2(30, 66)], [Vector2(-270, -230), 50, Vector2(40, 22)]]  ## centro, case, ampiezza

var _pezzi: Array[SurfaceTool] = []
var _r := RandomNumberGenerator.new()


func _ready() -> void:
	_r.seed = 41
	for i in 4:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_pezzi.append(st)
	var veri := Campagna.ulivi(Preferenze.leggera())
	var da := Vector2(veri[-1].origin.x, veri[-1].origin.z).length() + 8.0
	_uliveti(da)
	_macchie()
	_muri(64.0 if Preferenze.leggera() else 93.0)
	_case()
	for p: Array in PAESI:
		_paese(p[0], p[1], p[2])
	var materiale := ShaderMaterial.new()
	materiale.shader = MATERIALE
	for i in 4:
		var n := MeshInstance3D.new()
		n.name = "Lontano%d" % i
		n.mesh = _pezzi[i].commit()
		n.material_override = materiale
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


## Un posto a caso fra due distanze, sulla terra (il mare è a sud)
func _posto(da: float, a: float) -> Vector2:
	while true:
		var p := Vector2.from_angle(_r.randf() * TAU) * sqrt(_r.randf_range(da * da, a * a))
		if p.y < Quote.COSTA_Z - 14.0:
			return p
	return Vector2.ZERO


## La prima schermata guarda il paese: davanti non ci vanno alberi, sennò lo coprono
func _libero(p: Vector2) -> bool:
	return p.length() > 90.0 and p.length() < 300.0 and absf(angle_difference(p.angle(), PAESI[0][0].angle())) < 0.13


func _pezzo(p: Vector2) -> SurfaceTool:
	return _pezzi[(1 if p.x > 0.0 else 0) + (2 if p.y > -40.0 else 0)]


## Le file degli ulivi negli uliveti dipinti, da dove finiscono gli alberi veri
func _uliveti(da: float) -> void:
	for ci in range(-18, 19):
		for ck in range(-25, 8):
			if Campagna.tipo(ci, ck) < 0.72:
				continue
			for i in 2:
				for k in 2:
					var p := Campagna.mondo(ck, ci * 26.0 + 7.0 + i * 11.0 + _r.randf_range(-1.0, 1.0),
							ck * 18.0 + 5.0 + k * 8.0 + _r.randf_range(-1.0, 1.0))
					if p.length() < da or p.length() > FINE or p.y > Quote.COSTA_Z - 14.0 or _libero(p):
						continue
					_chioma(p, _r.randf_range(2.1, 2.9), _r.randf_range(2.2, 3.0), Color("8d9678"), Color("49503c"), 0.7)


## Cespugli sparsi e qualche striscia di bosco, che spezzano la riga dell'orizzonte
func _macchie() -> void:
	for i in 130:
		var p := _posto(120.0, FINE)
		if _libero(p):
			continue
		_chioma(p, _r.randf_range(1.4, 3.0), _r.randf_range(1.2, 2.2), Color("737d55"), Color("39412a"), 0.0)
	for i in 14:
		var p := _posto(220.0, FINE + 30.0)
		var verso := Vector2.from_angle(p.angle() + PI * 0.5 + _r.randf_range(-0.3, 0.3))
		for k in _r.randi_range(6, 11):
			if _libero(p + verso * k * 4.2):
				continue
			_chioma(p + verso * k * 4.2, _r.randf_range(2.8, 4.0), _r.randf_range(2.4, 3.8), Color("69744e"), Color("333b26"), 0.0)


## I muretti di campagna oltre quelli di pietra: bassi e chiari, lungo i confini dipinti
func _muri(da: float) -> void:
	for ci in range(-10, 11):
		for ck in range(-13, 4):
			for lato in 2:
				if _r.randf() < 0.6:
					continue
				var lungo := 26.0 if lato == 0 else 18.0
				var p := Campagna.mondo(ck, ci * 26.0 + (lungo * 0.5 if lato == 0 else 0.0), ck * 18.0 + (0.0 if lato == 0 else lungo * 0.5))
				if p.length() < da or p.length() > 200.0 or p.y > Quote.COSTA_Z - 16.0:
					continue
				_muretto(p, lungo * _r.randf_range(0.6, 0.95), 0.2013 + (0.0 if lato == 0 else PI * 0.5))


## Un muretto visto da lontano: la faccia verso la masseria e la cresta, a sassi di altezze diverse. Prende la luce
## come il terreno: illuminato come una parete veniva grigio e liscio, da cemento
func _muretto(p: Vector2, lungo: float, giro: float) -> void:
	var st := _pezzo(p)
	var o := Vector3(p.x, Quote.TERRA_Y - 0.08, p.y)
	var verso := Vector3(cos(giro), 0.0, sin(giro))
	var n := verso.cross(Vector3.UP)
	if n.dot(o) > 0.0:
		n = -n
	var quanti := ceili(lungo / 1.6)
	var piede: Array[Vector3] = []
	var cima: Array[Vector3] = []
	var tinte: Array[Color] = []
	for i in quanti + 1:
		var x := o + verso * (lungo * (float(i) / quanti - 0.5))
		piede.append(x + n * 0.25)
		cima.append(x + Vector3.UP * _r.randf_range(0.28, 0.7))
		tinte.append(Color("6f6553").lerp(Color("ada28a"), _r.randf()).srgb_to_linear())
	for i in quanti:
		var a := piede[i]
		var b := piede[i + 1]
		var c := cima[i + 1]
		var d := cima[i]
		if _r.randf() < 0.12:
			continue  # qualche varco
		var scuro := tinte[i].darkened(0.45)
		_tri(st, a, b, c, n, scuro, scuro, tinte[i + 1], Vector3.UP)
		_tri(st, a, c, d, n, scuro, tinte[i + 1], tinte[i], Vector3.UP)


## Masserie sparse: muro bianco, cornicione, un corpo più basso accanto, porta, finestre e qualche albero intorno
func _case() -> void:
	# le prime due stanno dove la prima schermata guarda l'orizzonte
	var posti: Array[Vector2] = [Vector2(176, -30), Vector2(214, -74)]
	for i in 20:
		posti.append(_posto(225.0, FINE - 30.0))
	for p in posti:
		var giro := _r.randf_range(-0.2, 0.2)
		var misura := Vector3(_r.randf_range(7.0, 10.0), _r.randf_range(3.0, 4.2), _r.randf_range(4.0, 6.0))
		var tinta := Color("f4efe2") if _r.randf() < 0.75 else Color("e6d3b4")
		_scatola(p, 0.0, misura, giro, tinta)
		_scatola(p, misura.y, Vector3(misura.x + 0.5, 0.35, misura.z + 0.5), giro, Color("cdbfa4"))
		_scatola(p + Vector2(misura.x * 0.68, 0.0).rotated(giro), 0.0, misura * Vector3(0.36, 0.68, 0.8), giro, tinta)
		for lato: float in [-0.3, 0.02, 0.3]:
			_finestra(p + Vector2(misura.x * lato, 0.0).rotated(giro), misura, giro, 2.1 if lato != 0.02 else 0.8)
		for k in _r.randi_range(2, 4):
			var vicino := p + Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(9.0, 14.0)
			_chioma(vicino, _r.randf_range(1.8, 2.8), _r.randf_range(2.4, 4.0), Color("737d55"), Color("39412a"), 0.4)
	_pajara(Vector2(150, -52), 2.1)
	for i in 15:
		_pajara(_posto(150.0, 290.0), _r.randf_range(1.5, 2.1))


## Case fitte e basse, il campanile e una cupola
func _paese(centro: Vector2, quante: int, ampio: Vector2) -> void:
	for i in quante:
		var p := centro + Vector2(_r.randfn(0.0, ampio.x * 0.45), _r.randfn(0.0, ampio.y * 0.45))
		var misura := Vector3(_r.randf_range(4.0, 8.0), _r.randf_range(2.8, 6.0), _r.randf_range(4.0, 7.0))
		var tinta: Color = [Color("f0ebdf"), Color("f0ebdf"), Color("e3d3b5"), Color("e8dccb"), Color("d9bfa0")][_r.randi() % 5]
		var giro := _r.randf_range(-0.25, 0.25)
		_scatola(p, 0.0, misura, giro, tinta)
		if _r.randf() < 0.5:
			_finestra(p, misura, giro, _r.randf_range(1.6, misura.y - 0.8))
	# il campanile sottile con la sua cuspide e accanto la chiesa con la cupola
	_scatola(centro, 0.0, Vector3(2.4, 11.0, 2.4), 0.1, Color("e8dcc0"))
	_scatola(centro, 11.0, Vector3(1.7, 2.2, 1.7), 0.1, Color("e8dcc0"))
	_cono(centro, 13.2, 1.2, 0.0, 2.6, Color("cdbd9c"), 6)
	var fianco := centro + Vector2(-5.0, 9.0)
	_scatola(fianco, 0.0, Vector3(6.0, 6.5, 8.0), 0.1, Color("eee6d6"))
	_cono(fianco, 6.5, 2.6, 2.1, 1.4, Color("d8d0c0"), 8)
	_cono(fianco, 7.9, 2.1, 0.0, 1.7, Color("d8d0c0"), 8)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, fuori: Vector3, ca: Color, cb: Color, cc: Color,
		luce := Vector3.ZERO) -> void:
	# Godot vuole i vertici in senso orario visti da fuori
	var n := (c - a).cross(b - a)
	if n.dot(fuori) < 0.0:
		n = -n
		var v := b
		b = c
		c = v
		var k := cb
		cb = cc
		cc = k
	st.set_normal(n.normalized() if luce == Vector3.ZERO else luce)
	for q: Array in [[a, ca], [b, cb], [c, cc]]:
		st.set_color(q[1])
		st.add_vertex(q[0])


## Una chioma: una cupola irregolare di sedici facce, chiara sopra e scura sotto, sollevata quanto il tronco
func _chioma(p: Vector2, raggio: float, alta: float, sopra: Color, sotto: Color, tronco: float) -> void:
	var st := _pezzo(p)
	var y := Quote.TERRA_Y + tronco
	var su := Vector3(p.x + _r.randf_range(-0.3, 0.3), y + alta * _r.randf_range(0.9, 1.05), p.y)
	var giu := Vector3(p.x, Quote.TERRA_Y - 0.1, p.y)
	var a0 := _r.randf() * TAU
	var basso_giro: Array[Vector3] = []
	var alto_giro: Array[Vector3] = []
	for i in 4:
		var d := Vector2.from_angle(a0 + i * PI * 0.5) * raggio * _r.randf_range(0.82, 1.18)
		basso_giro.append(Vector3(p.x + d.x, y + alta * _r.randf_range(0.18, 0.36), p.y + d.y))
		var e := Vector2.from_angle(a0 + i * PI * 0.5 + 0.5) * raggio * _r.randf_range(0.55, 0.8)
		alto_giro.append(Vector3(p.x + e.x, y + alta * _r.randf_range(0.7, 0.88), p.y + e.y))
	var mezzo := sotto.lerp(sopra, 0.45).srgb_to_linear()
	var alto := sopra.srgb_to_linear()
	var basso := sotto.srgb_to_linear()
	var cuore := Vector3(p.x, y + alta * 0.45, p.y)
	for i in 4:
		var j := (i + 1) % 4
		var a := basso_giro[i]
		var b := basso_giro[j]
		var c := alto_giro[i]
		var d := alto_giro[j]
		_tri(st, giu, a, b, (a + b) * 0.5 - cuore, basso, mezzo, mezzo)
		_tri(st, a, b, c, (a + b + c) / 3.0 - cuore, mezzo, mezzo, alto)
		_tri(st, b, d, c, (b + c + d) / 3.0 - cuore, mezzo, alto, alto)
		_tri(st, su, c, d, Vector3.UP, alto, alto, alto)


## Un parallelepipedo senza fondo, posato a `base` metri da terra
func _scatola(p: Vector2, base: float, misura: Vector3, giro: float, tinta: Color) -> void:
	var st := _pezzo(p)
	var o := Vector3(p.x, Quote.TERRA_Y + base - 0.1, p.y)
	var gira := Basis(Vector3.UP, -giro)
	var v: Array[Vector3] = []
	for y in [0.0, misura.y]:
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(o + gira * Vector3(q.x * misura.x * 0.5, y, q.y * misura.z * 0.5))
	var c := tinta.srgb_to_linear()
	var scuro := tinta.darkened(0.22).srgb_to_linear()
	for i in 4:
		var j := (i + 1) % 4
		var fuori := (v[i] + v[j]) * 0.5 - (o + Vector3.UP * misura.y * 0.0)
		fuori.y = 0.0
		_tri(st, v[i], v[j], v[j + 4], fuori, scuro, scuro, c)
		_tri(st, v[i], v[j + 4], v[i + 4], fuori, scuro, c, c)
	var tetto := tinta.darkened(0.12).srgb_to_linear()
	_tri(st, v[4], v[5], v[6], Vector3.UP, tetto, tetto, tetto)
	_tri(st, v[4], v[6], v[7], Vector3.UP, tetto, tetto, tetto)


## Una finestra sul fianco che guarda la masseria: di notte si accende (trasparenza zero = luce)
func _finestra(p: Vector2, misura: Vector3, giro: float, alta: float) -> void:
	var st := _pezzo(p)
	var lungo_x := absf(p.x) < absf(p.y)
	var n := Vector3(0.0, 0.0, -signf(p.y)) if lungo_x else Vector3(-signf(p.x), 0.0, 0.0)
	var gira := Basis(Vector3.UP, -giro)
	n = gira * n
	var lato := Vector3.UP.cross(n)
	var o := Vector3(p.x, Quote.TERRA_Y + alta, p.y) + n * ((misura.z if lungo_x else misura.x) * 0.5 + 0.08)
	var c := Color(Color("4a4038").srgb_to_linear(), 0.0)
	var a := o - lato * 0.55 - Vector3.UP * 0.55
	var b := o + lato * 0.55 - Vector3.UP * 0.55
	var d := o + lato * 0.55 + Vector3.UP * 0.55
	var e := o - lato * 0.55 + Vector3.UP * 0.55
	_tri(st, a, b, d, n, c, c, c)
	_tri(st, a, d, e, n, c, c, c)


## Un cono o tronco di cono a spicchi (tetti, cupole, pajare)
func _cono(p: Vector2, base: float, giu: float, su: float, alto: float, tinta: Color, spicchi: int) -> void:
	var st := _pezzo(p)
	var o := Vector3(p.x, Quote.TERRA_Y + base - 0.1, p.y)
	var cima := o + Vector3.UP * alto
	var c := tinta.srgb_to_linear()
	var scuro := tinta.darkened(0.25).srgb_to_linear()
	for i in spicchi:
		var d := Vector2.from_angle(TAU * (i + 0.5) / spicchi)
		var e := Vector2.from_angle(TAU * (i + 1.5) / spicchi)
		var a := o + Vector3(d.x, 0.0, d.y) * giu
		var b := o + Vector3(e.x, 0.0, e.y) * giu
		var fuori := Vector3(d.x + e.x, 0.3, d.y + e.y)
		var a1 := cima + Vector3(d.x, 0.0, d.y) * su
		var b1 := cima + Vector3(e.x, 0.0, e.y) * su
		_tri(st, a, b, b1, fuori, scuro, scuro, c)
		if su > 0.0:
			_tri(st, a, b1, a1, fuori, scuro, c, c)
			_tri(st, cima, a1, b1, Vector3.UP, c, c, c)


## La pajara salentina: due tronchi di cono di pietra, uno sull'altro
func _pajara(p: Vector2, raggio: float) -> void:
	_cono(p, 0.0, raggio, raggio * 0.72, raggio * 0.85, Color("b9ab90"), 7)
	_cono(p, raggio * 0.85, raggio * 0.58, raggio * 0.36, raggio * 0.42, Color("b9ab90"), 7)
