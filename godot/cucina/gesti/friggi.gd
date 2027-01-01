extends GestoMani
## Friggere: si calano i pezzi nell'olio e si girano con la schiumarola finché sono dorati.

const R := 0.15
## tinte sopra il colore del cibo: crudo (chiaro), girato una volta, dorato
const COLORI := [Color(1.12, 1.14, 1.22), Color(1.02, 0.98, 0.9), Color(0.82, 0.68, 0.5)]
## la tria parte color pasta e finisce color oro (la sua maglia è già dorata)
const COLORI_TRIA := [Color(1.1, 1.36, 2.3), Color(1.13, 1.26, 1.85), Color(0.93, 0.76, 0.6)]
const RIPOSO_SCHIUMA := Vector3(0.1, 0.106, 0.128)  ## appoggiata all'orlo, davanti a destra: ciò che cuoce resta in vista
const GIRO_SCHIUMA := 68.0  ## il manico esce di lato, verso la mano destra (gradi)
const GIRO_CORICATO := 100.0  ## telefono coricato: il manico gira appena indietro, così il pugno resta nello schermo
const ALTO_CORICATO := 0.22  ## e la camera si scosta: stretta in altezza stava addosso, restava sospesa la sola manica
## Che cosa va in padella quando le parole non bastano o ingannano («un battutino di prosciutto» non è carne a tocchi,
## «quando l'aglio prende colore metti giù il baccalà» non è aglio): [parola del titolo, parola del passo, cibo].
## Vale la prima riga che torna; parola vuota = tutti
const IN_PADELLA := [
	["bistecca", "", &"bistecca"], ["baccal", "baccal", &"baccala"], ["card(i|oni)\\b", "", &"cardo"],
	["crocchette", "friggil", &"crocchetta"], ["frittata di spinaci", "rivolt\\w+ con un piatto", &"frittata"],
	["frittata di spinaci", "", &"spinaci"], ["funghi in umido", "fungh", &"fungo"], ["cacciatora", "pollastro", &"pollo"],
	["scaloppine", "", &"fettina"], ["acciugh", "olio buono", &"acciuga"],
	["zeppol", "zeppol", &"zeppola"], ["purc?edd", "", &"purceddhruzzo"],
	["maccheroni alla napoletana", "battuto", &"arrosto"], ["sugo di carne", "rivolta la carne", &"arrosto"],
	["carciofi fritti", "grasso bollente", &"carciofo_fritto"],
	["melanzane in umido", "", &"melanzana_tocchi"],
	["", "(battut|trito\\b)", &"soffritto"],
]
## cibo della tabella → [maglia, forma, quanti pezzi, tinte da crudo a dorato]
const FATTI := {
	&"melanzana_tocchi": [&"patata", Vector3(0.75, 0.85, 0.75), 16, [Color(0.98, 1.06, 0.9), Color(0.92, 0.8, 0.52), Color(0.74, 0.54, 0.3)]],
	&"bistecca": [&"bistecca_cruda", Vector3(2.0, 1.7, 2.0), 1, [Color.WHITE, Color.WHITE, Color.WHITE]],
	&"cardo": [&"cardo", Vector3(1.1, 1.1, 1.1), 9, []],
	&"crocchetta": [&"patata", Vector3(1.7, 1.1, 0.9), 6, [Color(1.05, 1.08, 1.2), Color(1.0, 0.86, 0.66), Color(0.86, 0.62, 0.4)]],
	&"frittata": [&"frittata", Vector3(1.5, 1.3, 1.5), 1, [Color(1.06, 1.05, 1.0), Color(0.96, 0.9, 0.82), Color(0.86, 0.74, 0.62)]],
	&"spinaci": [&"foglia_cotta", Vector3(1.15, 1.15, 1.15), 12, [Color(1.3, 1.45, 1.1), Color(1.05, 1.1, 0.95), Color(0.9, 0.9, 0.85)]],
	&"fungo": [&"fungo", Vector3(1.15, 1.15, 1.15), 10, []],
	&"pollo": [&"carne", Vector3(1.3, 1.3, 1.3), 6, [Color(1.45, 1.75, 1.7), Color(1.5, 1.45, 1.05), Color(1.35, 1.1, 0.7)]],
	&"fettina": [&"fettina", Vector3(1.25, 1.25, 1.25), 5, []],
	&"acciuga": [&"acciuga", Vector3.ONE, 8, [Color(1.0, 1.0, 1.0), Color(0.9, 0.84, 0.74), Color(0.74, 0.62, 0.48)]],
	&"arrosto": [&"carne", Vector3(2.7, 2.5, 2.7), 1, [Color(1.0, 1.0, 1.0), Color(0.85, 0.66, 0.55), Color(0.72, 0.5, 0.36)]],
	&"soffritto": [&"cipolla", Vector3.ONE, 18, []],
	&"carciofo_fritto": [&"carciofo", Vector3(1.4, 1.25, 1.3), 10, [Color(1.15, 1.06, 1.0), Color(1.2, 0.98, 0.62), Color(1.12, 0.78, 0.36)]],
	&"zeppola": [&"zeppola_nuda", Vector3(1.15, 1.15, 1.15), 4, [Color(1.3, 1.4, 1.5), Color(1.06, 1.05, 1.0), Color(0.9, 0.8, 0.66)]],
	&"purceddhruzzo": [&"pittula", Vector3(0.62, 0.62, 0.62), 14, []],
}

const PEZZI_UNO_A_UNO := 10  ## oltre, si calano e si girano a manciate
var _ultima := Vector3.INF  ## dove è caduta l'ultima manciata
var PEZZI := 7
var quale: StringName = &"pittula"
var griglia := false  ## niente olio: la griglia sulle braci e il forchettone
var _forma := Vector3.ONE
var _mm: MultiMesh
var _schiumarola := Node3D.new()
var _bolle: CPUParticles3D
var _fumo: CPUParticles3D
var _posti: Array[Vector3] = []
var _giri := PackedInt32Array()
var _salto := PackedFloat32Array()  ## secondi che restano alla capriola
var _sopra := -1  ## il pezzo sotto la schiumarola
var _lato := 1  ## la mano che cala
var _tinte: Array = COLORI
var _olio := ShaderMaterial.new()
var _gocce := Color("ffcf52")  ## di che colore sono gli schizzi (lessa.gd li vuole d'acqua)
var _schiuma := PackedVector4Array()
var _in_mano: MeshInstance3D  ## il prossimo pezzo, fra le dita


func _coricato() -> bool:
	if not is_inside_tree():
		return false
	var s := get_viewport().get_visible_rect().size
	return s.y < 500.0 and s.x > s.y * 1.5


## La riga di IN_PADELLA che vale per questo passo, o &"" se decidono le parole
static func in_padella(testo: String, nome: String) -> StringName:
	for c: Array in IN_PADELLA:
		if (c[0] == "" or Cibo.dice(nome, c[0])) and (c[1] == "" or Cibo.dice(testo, c[1])):
			return c[2]
	return &""


func prepara() -> void:
	istruzione = "Tocca l'olio: cala i pezzi"
	raggio = 0.22
	alto = ALTO_CORICATO if _coricato() else 0.17
	piano = 0.055
	elevazione = 58.0
	Forme.ombra(self, 0.46, 0.46, Vector3(0, -0.012, 0), 0.6)
	_schiuma.resize(20)
	var fatto_apposta := in_padella(testo_passo(), ricetta_nome)
	griglia = fatto_apposta != &"" and ha_parola(["griglia", "gratella"])
	if griglia:
		_fai_griglia()
	else:
		_fai_padella()
	# che cosa si frigge lo dicono le parole del passo
	quale = cibo([&"patata", &"tria", &"pittula", &"melanzana", &"zucchina", &"peperone", &"carne", &"cipolla", &"aglio", &"carciofo",
		&"pesce", &"triglia", &"baccala", &"gambero", &"seppia", &"polpo"], &"pittula")
	if ha_parola(["panzerott", "calzon", "raviol"]):
		quale = &"pittula"
		_forma = Vector3(1.45, 0.55, 0.8)
	elif ha_parola(["melanzan", "zucchin", "fett"]) and quale != &"patata":
		_forma = Vector3(1.25, 0.35, 1.1)
		quale = &"pittula"
	elif quale == &"tria":
		_forma = Vector3(1.65, 1.8, 1.65)  # i riccioli si devono vedere nell'olio
		_tinte = COLORI_TRIA
		PEZZI = 10
	elif quale == &"patata":
		_forma = Vector3.ONE * 1.15
		PEZZI = 9
	elif quale in [&"cipolla", &"aglio"]:  # il soffritto: tanti pezzetti
		PEZZI = 18
	elif quale in Cibo.PESCI:
		_forma = Vector3.ONE * 1.2
		PEZZI = 5
	var maglia := &"tria_fritta" if quale == &"tria" else quale
	if FATTI.has(fatto_apposta):
		var f: Array = FATTI[fatto_apposta]
		quale = fatto_apposta
		maglia = f[0]
		_forma = f[1]
		PEZZI = f[2]
		_tinte = f[3] if not (f[3] as Array).is_empty() else COLORI
	elif fatto_apposta != &"":
		quale = fatto_apposta  # un pesce: stessa misura e numero degli altri
		maglia = fatto_apposta
		_forma = Vector3.ONE * 1.2
		PEZZI = 5
	_quanti()
	var tutti: MultiMeshInstance3D
	if maglia == &"cardo":
		tutti = Cibo.mucchio(self, &"sedano", PEZZI)
		tutti.multimesh.instance_count = 0
		tutti.multimesh.mesh = (load("res://cucina/gesti/lessa.gd") as GDScript).call(&"_maglia", &"cardo")
		tutti.multimesh.instance_count = PEZZI
		tutti.material_override = Cibo.materiale(0.6)
	else:
		tutti = Cibo.mucchio(self, maglia, PEZZI)
	tutti.name = "Pezzi"
	_mm = tutti.multimesh
	_mm.visible_instance_count = 0
	_giri.resize(PEZZI)
	_salto.resize(PEZZI)
	add_child(_schiumarola)
	var acciaio := Forme.acciaio()
	if griglia:
		_forchettone(acciaio)
	else:
		_paletta_forata(acciaio)
	# il manico lungo di una schiumarola vera: la mano resta fuori dal tegame, sopra ciò che cuoce passa solo il ferro
	var manico := Forme.pezzo(_schiumarola, Forme.lastra(0.012, 0.21, 0.006, 0.005, 0.0015), acciaio, Vector3(0, 0.054, 0.135))
	manico.rotation.x = deg_to_rad(-27.0)
	# l'impugnatura di legno in fondo al ferro: c'è qualcosa da stringere
	var impugnatura := Forme.pezzo(_schiumarola, Forme.lastra(0.02, 0.078, 0.018, 0.009, 0.006), Forme.legno(false), Vector3(0, 0.083, 0.192))
	impugnatura.rotation.x = deg_to_rad(-27.0)
	_schiumarola.position = RIPOSO_SCHIUMA
	_schiumarola.rotation.y = deg_to_rad(GIRO_CORICATO if _coricato() else GIRO_SCHIUMA)
	_in_mano = Forme.pezzo(self, _mm.mesh, Cibo.materiale(0.6))
	_in_mano.visible = false
	_bolle = Forme.nuvola(self, 24, 0.45, 0.006, Color(1.0, 0.9, 0.55, 0.8), Vector3.ZERO, 0.02, 60.0)
	Forme.bollicine(_bolle)
	_bolle.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	_fumo = Forme.nuvola(self, 10, 1.6, 0.07, Color(1, 0.96, 0.88, 0.13), Vector3(0, 0.02, 0), 0.07, 18.0, true)
	_fumo.emission_sphere_radius = R * 0.55
	_fumo.position = Vector3(0, 0.09, -0.03)
	if PEZZI == 1:
		istruzione = "Tocca la griglia: mettila sopra" if griglia else "Tocca la padella: mettila dentro"
	_mani_al_lavoro(1.0)


## Il tegame di ferro col suo manico, di raggio `r` (ci cuociono anche le frittate: vedi versa.gd)
static func ferro_di_padella(padre: Node3D, r: float) -> void:
	var ferro := Forme.materiale(Color("3b342f"), 0.35, 0.75)
	Forme.pezzo(padre, Forme.tornio([Vector2(0.001, -0.008), Vector2(r * 0.9, -0.006), Vector2(r * 1.1, 0.06), Vector2(r * 1.14, 0.07), Vector2(r * 1.06, 0.068), Vector2(r * 0.92, 0.012), Vector2(0.001, 0.01)], 44), ferro)
	# il filo dell'orlo consumato dall'uso: senza, il bordo nero pareva un anello disegnato
	var orlo := TorusMesh.new()
	orlo.inner_radius = r * 1.075
	orlo.outer_radius = r * 1.15
	orlo.rings = 48
	orlo.ring_segments = 8
	var lucido := Forme.materiale(Color("9a8b7e"), 0.4, 0.35)
	lucido.emission_enabled = true
	lucido.emission = Color("2c170c")  # il riflesso della brace: nel browser il ferro pieno restava nero
	Forme.pezzo(padre, orlo, lucido, Vector3(0, 0.069, 0))
	# il manico a sinistra: la destra ha da fare con la schiumarola
	Forme.pezzo(padre, Forme.lastra(0.14, 0.032, 0.018, 0.012), Forme.legno(false), Vector3(-r * 1.55, 0.062, 0))


## Il tegame di ferro col suo olio
func _fai_padella() -> void:
	ferro_di_padella(self, R)
	_olio.shader = load("res://cucina/olio.gdshader")
	_olio.set_shader_parameter(&"raggio", R)
	_olio.set_shader_parameter(&"mosso", 0.0 if calmo else 1.0)
	Forme.pezzo(self, Forme.tornio([Vector2(R * 1.0, 0.038), Vector2(R * 0.5, 0.039), Vector2(0.001, 0.039)], 40), _olio).name = "Pelo"


## La griglia di ferro sulle braci: il telaio, le sbarre e quattro piedi
func _fai_griglia() -> void:
	var ferro := Forme.materiale(Color("342e2a"), 0.45, 0.7)
	ferro.emission_enabled = true
	ferro.emission = Color("2c170c")
	for i in 9:
		var x := lerpf(-0.132, 0.132, i / 8.0)
		Forme.pezzo(self, Forme.lastra(0.009, 0.25, 0.008, 0.004, 0.0015), ferro, Vector3(x, 0.033, 0))
	for z: float in [-0.125, 0.125]:
		Forme.pezzo(self, Forme.lastra(0.3, 0.013, 0.012, 0.005, 0.002), ferro, Vector3(0, 0.032, z))
		for x: float in [-0.14, 0.14]:
			Forme.pezzo(self, Forme.lastra(0.012, 0.012, 0.04, 0.004, 0.001), ferro, Vector3(x, 0.008, z))


## Il forchettone a due punte: sulla griglia la carne si volta con quello
func _forchettone(acciaio: StandardMaterial3D) -> void:
	for x: float in [-0.011, 0.011]:
		var punta := Forme.pezzo(_schiumarola, Forme.lastra(0.005, 0.07, 0.004, 0.0022, 0.001), acciaio, Vector3(x, 0.0, 0.004))
		punta.rotation.x = deg_to_rad(-6.0)
	Forme.pezzo(_schiumarola, Forme.lastra(0.03, 0.012, 0.005, 0.004, 0.001), acciaio, Vector3(0, 0.005, 0.042))


## La schiumarola: il disco cavo di ferro con i suoi buchi
func _paletta_forata(acciaio: StandardMaterial3D) -> void:
	var ferro := acciaio.duplicate() as StandardMaterial3D
	ferro.cull_mode = BaseMaterial3D.CULL_DISABLED
	var profilo := [Vector2(0.001, -0.009), Vector2(0.022, -0.0075), Vector2(0.036, -0.002), Vector2(0.043, 0.003), Vector2(0.046, 0.0035)]
	Forme.pezzo(_schiumarola, Forme.tornio(profilo, 32), ferro)
	var buco := CylinderMesh.new()
	buco.top_radius = 0.0038
	buco.bottom_radius = 0.0038
	buco.height = 0.0012
	buco.radial_segments = 8
	var buchi := SurfaceTool.new()
	for giro: Array in [[1, 0.0, -0.0082], [6, 0.0145, -0.0072], [11, 0.028, -0.004]]:
		for k in int(giro[0]):
			var a := TAU * k / int(giro[0])
			var fuori := Vector3(cos(a), 0, sin(a))
			var pendenza := Basis(fuori.cross(Vector3.UP), float(giro[1]) * 9.0)
			buchi.append_from(buco, 0, Transform3D(pendenza, fuori * float(giro[1]) + Vector3(0, float(giro[2]) + 0.0012, 0)))
	Forme.pezzo(_schiumarola, buchi.commit(), Forme.materiale(Color("26211d"), 0.8))


## La mano dalla parte del dito cala i pezzi uno alla volta; quando son tutti dentro la destra prende la schiumarola
func _mani_al_lavoro(delta: float) -> void:
	_in_mano.visible = _posti.size() < PEZZI
	if _in_mano.visible:
		_lato = dalla_parte(dito.x, _lato) if premuto else 1
		# fra un pezzo e l'altro la mano aspetta fuori dal tegame
		var su := Vector3(dito.x + 0.012 * _lato, 0.115, dito.z) if premuto else Vector3(0.23, 0.12, 0.08)
		porta_mano(_lato, &"pizzico", &"pizzico", su, ManiNonna.base_mano(_lato, DI_LATO, 14.0, -12.0), delta, 18.0)
		scosta(-_lato, delta)
		var m: MeshInstance3D = _mani.get(_lato)
		if m:
			_in_mano.transform = Transform3D(Basis(Vector3.UP, _posti.size() * 2.4).scaled(_forma), m.transform * ManiNonna.punto(m, &"pizzico") - Vector3(0, 0.012, 0))
			(_in_mano.material_override as StandardMaterial3D).albedo_color = _tinte[0]
		return
	scosta(-1, delta)
	var b := _schiumarola.basis
	impugna_attrezzo(1, _schiumarola.position + b * Vector3(0, 0.084, 0.193), b * -Vector3(0, 0.454, 0.891), delta, 22.0)


## Il cucchiaio (cucchiaio.gd) ne vuole un numero suo
func _quanti() -> void:
	pass


func _cala(p: Vector3) -> void:
	var q := Vector3(p.x, 0.045, p.z)
	if _posti.size() >= PEZZI or Vector2(q.x, q.z).length() > R * 0.85:
		return
	if PEZZI <= PEZZI_UNO_A_UNO:
		for altro in _posti:
			if altro.distance_to(q) < _spazio():
				return
		if PEZZI == 1:
			q = Vector3(0, 0.045, 0)  # il pezzo grosso sta nel mezzo, ovunque si tocchi
		_posa(q)
	else:
		# tanti pezzetti: cadono a manciate, e ognuno va nel buco libero più vicino. Uno a uno, col loro spazio
		# intorno, nel tegame non ci stavano tutti e il gesto non finiva mai
		if _ultima.distance_to(q) < _spazio():
			return
		_ultima = q
		for k in 2 if PEZZI <= 14 else 3:
			if _posti.size() < PEZZI:
				_posa(_vicino_libero(q + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * (0.0 if k == 0 else 0.026)))
	_punti_bolle()
	sbuffo(&"gocce", q, _gocce)
	_fumo.emitting = not calmo
	vibra(15)
	fatto = 0.3 * _posti.size() / PEZZI
	if _posti.size() == PEZZI and fatto < 1.0:
		istruzione = "Girali due volte con la schiumarola"
		if PEZZI == 1:
			istruzione = "Girala due volte " + ("col forchettone" if griglia else "con la schiumarola")


## Un pezzo nel tegame, in quel punto
func _posa(q: Vector3) -> void:
	var i := _posti.size()
	_posti.append(q)
	_mm.visible_instance_count = i + 1
	_salto[i] = 0.25
	_mm.set_instance_color(i, _tinte[0])
	_metti(i)


## Il punto libero più vicino a `q`, a spirale; se il tegame è pieno si stringe
func _vicino_libero(q: Vector3) -> Vector3:
	for stretto: float in [0.7, 0.55, 0.4]:
		for k in 60:
			var r := 0.0075 * sqrt(float(k)) * 2.0
			var c := q + Vector3(cos(k * 2.39996), 0, sin(k * 2.39996)) * r
			if Vector2(c.x, c.z).length() <= R * 0.85 \
					and _posti.all(func(a: Vector3) -> bool: return Vector2(a.x - c.x, a.z - c.z).length() >= _spazio() * stretto):
				return c
	return q.limit_length(R * 0.85)


## Le bolle stanno tutt'attorno ai pezzi
func _punti_bolle() -> void:
	var punti := PackedVector3Array()
	for p in _posti:
		for k in 10:
			punti.append(Vector3(p.x + cos(TAU * k / 10.0) * 0.033, 0.042, p.z + sin(TAU * k / 10.0) * 0.033))
	_bolle.emission_points = punti
	_bolle.emitting = not calmo and not griglia


func _metti(i: int) -> void:
	var u := clampf(_salto[i] / 0.35, 0.0, 1.0)
	var base := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, (_giri[i] - u) * PI) * Basis.IDENTITY.scaled(_forma)
	# mezzi immersi nell'olio
	_mm.set_instance_transform(i, Transform3D(base, _posti[i] + Vector3(0, sin(u * PI) * 0.045 - 0.006, 0)))


func premi(p: Vector3) -> void:
	super(p)
	_ultima = Vector3.INF
	_cala(p)


func muovi(p: Vector3) -> void:
	super(p)
	if not premuto:
		return
	if _posti.size() < PEZZI:
		_cala(p)
		return
	var sotto := -1
	for i in PEZZI:
		if Vector2(p.x - _posti[i].x, p.z - _posti[i].z).length() < (0.08 if PEZZI == 1 else 0.034):
			sotto = i
			# i pezzetti si girano a manciate, come si rimesta un soffritto
			if PEZZI > PEZZI_UNO_A_UNO and i != _sopra:
				_volta(i, p)
	if sotto >= 0 and sotto != _sopra and PEZZI <= PEZZI_UNO_A_UNO:
		_volta(sotto, p)
	_sopra = sotto


## Gira il pezzo `i`, se è fermo e non è già dorato
func _volta(i: int, p: Vector3) -> void:
	if _giri[i] >= 2 or _salto[i] > 0.0:
		return
	_giri[i] += 1
	_salto[i] = 0.35
	_mm.set_instance_color(i, _tinte[_giri[i]])
	if quale == &"bistecca":  # voltata, mostra la faccia rosolata con le righe della griglia
		_mm.mesh = Cibo.maglia(&"bistecca")
	momento(&"posa", p, 200)
	vibra(12)
	sbuffo(&"gocce", _posti[i], Color("ff9a3c") if griglia else _gocce)
	if _giri[i] >= 2:
		pezzo_fatto(_posti[i])
	var tutti := 0
	for g in _giri:
		tutti += g
	fatto = 1.0 if tutti >= PEZZI * 2 else 0.3 + 0.7 * tutti / (PEZZI * 2)


## Il dito finto: prima un giro largo per calare, poi va sul primo pezzo da girare e torna indietro
func guida(t: float) -> Vector3:
	if _posti.size() < PEZZI:
		return Vector3(cos(t * 3.0), 0, sin(t * 3.0)) * (0.11 if fmod(t, 4.2) < 2.1 else 0.035) + Vector3(0, piano, 0)
	for i in PEZZI:
		if _giri[i] < 2:
			return Vector3(_posti[i].x, piano, _posti[i].z) if fmod(t, 0.6) < 0.3 else Vector3(0, piano, R)
	return Vector3(0, piano, 0)


## La mano che fa vedere dice quello che dice la scritta: finché si cala, «tocca qui» nel primo posto libero (un giro
## in tondo pareva «mescola»); poi la passata sul primo pezzo da girare
func accenno(t: float) -> Vector3:
	if _posti.size() < PEZZI:
		return _posto_libero()
	for i in PEZZI:
		if _giri[i] < 2:
			return Vector3(_posti[i].x + lerpf(-0.055, 0.055, clampf(t / 1.5, 0.0, 1.0)), piano, _posti[i].z)
	return Vector3(0, piano, 0)


## Dove sta il prossimo pezzo senza toccare gli altri, dal mezzo del tegame in fuori
func _posto_libero() -> Vector3:
	for k in 40:
		var q := Vector3(cos(k * 2.39996 + 1.2), 0, sin(k * 2.39996 + 1.2)) * R * 0.78 * sqrt((k + 0.5) / 40.0)
		if _posti.all(func(a: Vector3) -> bool: return Vector2(a.x - q.x, a.z - q.z).length() >= _spazio()):
			return Vector3(q.x, piano, q.z)
	return Vector3(0, piano, 0)


## Quanto stanno distanti due pezzi nell'olio: meno se sono tanti
func _spazio() -> float:
	return 0.062 if PEZZI <= 7 else 0.048


func _process(delta: float) -> void:
	# l'olio frigge di continuo, più forte con più pezzi dentro
	continuo(&"friggere", 0.0 if _posti.is_empty() else 0.4 + 0.6 * _posti.size() / PEZZI)
	for i in _posti.size():
		if _salto[i] > 0.0:
			_salto[i] = maxf(0.0, _salto[i] - delta)
			_metti(i)
	_muovi_attrezzo(delta)
	_mani_al_lavoro(delta)
	_passo_schiuma(delta)


## Dove va la schiumarola (il cucchiaio ha il suo): si muove prima la cosa e poi la mano, sennò restano scollate
func _muovi_attrezzo(delta: float) -> void:
	var meta := Vector3(dito.x, 0.058, dito.z) if premuto and _posti.size() >= PEZZI else RIPOSO_SCHIUMA
	_schiumarola.position = _schiumarola.position.lerp(meta, 1.0 - exp(-delta * 16.0))


## La schiuma segue i pezzi: furiosa appena cadono, poi si calma; riparte quando si girano
func _passo_schiuma(delta: float) -> void:
	for i in _posti.size():
		var voluta := 1.0 if _salto[i] > 0.0 else (0.62 if _giri[i] < 2 else 0.45)
		var f := maxf(voluta, _schiuma[i].z - delta * 0.25) if _schiuma[i].z > 0.0 else 1.35
		_schiuma[i] = Vector4(_posti[i].x, _posti[i].z, f, 0.0)
	if _olio.shader:
		_olio.set_shader_parameter(&"pezzi", _schiuma)
		_olio.set_shader_parameter(&"quanti", _posti.size())


func _exit_tree() -> void:
	continuo(&"friggere", 0.0)
