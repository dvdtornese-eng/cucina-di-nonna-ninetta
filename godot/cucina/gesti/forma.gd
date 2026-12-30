extends GestoMani
## Formare la pasta: si preme un pezzetto e si trascina. Le parole del passo dicono quale pasta:
## orecchiette col pollice (si incavano e si arricciano), sagne 'ncannulate (il nastro si attorciglia),
## gnocchi sulla forchetta o sulla grattugia (si rigano); palline, taralli, cappelletti e salami (forma_forme.gd).

const Pezzetti := preload("res://cucina/forma_forme.gd")
const CORSA := 0.1  ## metri di trascinamento per finire un pezzo
const PENDE := 17.0  ## gradi di cui sale il manico della forchetta o della grattugia

var tipo: StringName = &"orecchietta"
var PEZZI := 12
var _nodi: Array[MeshInstance3D] = []  ## sagne e gnocchi: un pezzo ciascuno, la maglia cambia lavorandolo
var _a_che_punto := PackedInt32Array()
var _forchetta: Node3D
var _grattugia := false
var _colore := Color("ecd99c")
var _schiacciata := false

var _mm: MultiMesh  ## tutti i pezzetti in un disegno: (incavo, verso x, verso z, seme) per ognuno
var _fatti := PackedFloat32Array()
var _sotto := -1
var _lato := 1  ## la mano al lavoro
var _pollice: MeshInstance3D
var _tagliapasta: MeshInstance3D


func prepara() -> void:
	istruzione = "Premi e trascina col pollice"
	raggio = 0.215
	alto = 0.15
	piano = 0.015
	elevazione = 62.0
	centro = Vector3(0, 0.03, -0.045)  # i pezzi un poco più in basso: in alto c'è la foto della cucina, che copre anche le mani
	spianatoia(0.56, 0.42)
	tipo = cibo([&"orecchietta", &"sagne", &"gnocchi"], &"orecchietta")
	var detto := quale_forma(testo_passo())
	if detto != &"":
		tipo = detto
	_grattugia = ha_parola(["grattugia"])
	if tipo != &"orecchietta":
		_prepara_pezzi()
		return
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = _cuscino()
	_mm.instance_count = PEZZI
	var ombre := MultiMesh.new()
	ombre.transform_format = MultiMesh.TRANSFORM_3D
	var una := Forme.ombra(self, 0.082, 0.082, Vector3.ZERO, 0.5)
	ombre.mesh = una.mesh
	ombre.instance_count = PEZZI
	for i in PEZZI:
		ombre.set_instance_transform(i, Transform3D(Basis.IDENTITY, posto(i) + Vector3(0, 0.001, 0)))
		# tagliati a mano dal cordone: nessuno ha la misura del vicino
		var base := Basis(Vector3.UP, 0.55 * Cibo.caso(i, 15)).scaled_local(Cibo.misura(i))
		_mm.set_instance_transform(i, Transform3D(base, posto(i)))
		_mm.set_instance_custom_data(i, Color(0, 0, 0, i * 3.7))
	var strato := MultiMeshInstance3D.new()
	strato.multimesh = ombre
	strato.material_override = una.material_override
	add_child(strato)
	una.queue_free()
	var m := ShaderMaterial.new()
	m.shader = load("res://cucina/orecchietta.gdshader")
	var tutti := MultiMeshInstance3D.new()
	tutti.multimesh = _mm
	tutti.material_override = m
	tutti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tutti.custom_aabb = AABB(Vector3(-0.2, 0, -0.12), Vector3(0.4, 0.05, 0.3))
	add_child(tutti)
	_fatti.resize(PEZZI)
	var pol := Forme.ombra(self, 0.05, 0.065, Vector3(0, 0.04, 0), 0.4)
	pol.visible = false
	_pollice = pol
	_infarina()


## La forma che il passo nomina; &"" se non ne nomina
static func quale_forma(testo: String) -> StringName:
	for c: Array in [[&"disco", "ritaglia[^.]*disc"], [&"cuddhura", "uovo sodo al centro"], [&"rustico", "copri coi grandi"], [&"sagne", "(nastri|attorcigl)"], [&"gnocchi", "(gnocc|forchetta|bastoncini|grattugia)"],
			[&"orecchietta", "(orecchiett|maccheroncini|cavatell)"], [&"cappelletto", "(mezzaluna|cappellett|panzarott|farcisci|ripieno in mezzo)"],
			[&"tarallo", "(tarall|ciambell|cestini|anello|cerchi doppi)"], [&"salame", "(salame|rocchetto|crocchett)"],
			[&"pallina", "(pallottol|pallin[ae]|polpett|impanate)"]]:
		if Cibo.dice(testo, c[1]):
			return c[0]
	return &""


## Dove sta il pezzo `i`: in file, ma posati a mano
func posto(i: int) -> Vector3:
	var a_mano := Vector3(Cibo.caso(i, 16), 0.0, Cibo.caso(i, 17))
	match tipo:
		&"sagne":  # in colonna, da dietro in avanti: le mani prendono i capi senza passare sugli altri nastri
			return Vector3(0.0, 0.0, (i - 2) * 0.06 - 0.012) + a_mano * 0.006
		&"gnocchi":  # prima la fila davanti, da destra: il braccio passa solo su quelli già rigati
			return Vector3((1.5 - i % 4) * 0.074 - 0.012, 0.0, (0.5 - i / 4) * 0.13 - 0.02) + a_mano * 0.009
		&"pallina", &"cappelletto":
			return Vector3((i % 4 - 1.5) * 0.092, 0.0, (i / 4 - 0.5) * 0.13 - 0.02) + a_mano * 0.011
		&"disco":  # nella sfoglia: davanti quelli più grandi
			return Vector3((i % 4 - 1.5) * 0.074, 0.0, (i / 4 - 1) * 0.074 - 0.02)
		&"cuddhura":
			return Vector3((i - 0.5) * 0.17, 0.0, -0.02) + a_mano * 0.004
		&"rustico":
			return Vector3((i % 3 - 1.0) * 0.105, 0.0, (i / 3 - 0.5) * 0.13 - 0.02) + a_mano * 0.008
		&"tarallo":
			return Vector3((i % 3 - 1.0) * 0.11, 0.0, (i / 3 - 0.5) * 0.14 - 0.01) + a_mano * 0.006
		&"salame":
			return Vector3(a_mano.x * 0.012, 0.0, (i - 1) * 0.095)
	return Vector3((i % 4 - 1.5) * 0.088, 0.0, (i / 4 - 1) * 0.09) + a_mano * 0.01


## La semola sparsa sulla spianatoia: granelli di ogni misura, in un disegno solo
func _infarina() -> void:
	if Cibo.dice(testo_passo() + " " + ricetta_nome, "amarett"):  # sugli amaretti la farina li faceva bianchi
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var grano := SphereMesh.new()
	grano.radius = 0.5
	grano.height = 1.0
	grano.radial_segments = 5
	grano.rings = 2
	mm.mesh = grano
	mm.instance_count = 260
	for i in mm.instance_count:
		var dove := Vector3(Cibo.caso(i, 18) * 0.23, 0.0006, Cibo.caso(i, 19) * 0.165)
		var largo := 0.0018 + 0.004 * pow(absf(Cibo.caso(i, 20)), 3.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(largo, largo * 0.35, largo)), dove))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Forme.materiale(Color("f3e7c8"), 0.95)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-0.25, 0, -0.18), Vector3(0.5, 0.02, 0.36))
	add_child(n)


func _prepara_pezzi() -> void:
	PEZZI = {&"sagne": 5, &"tarallo": 6, &"salame": 3, &"cuddhura": 2, &"rustico": 6, &"disco": 12}.get(tipo, 8)
	_fatti.resize(PEZZI)
	_a_che_punto.resize(PEZZI)
	istruzione = {&"sagne": "Passa il dito: attorciglia i nastri", &"tarallo": "Trascina: chiudi ogni anello",
		&"cappelletto": "Trascina: piega e chiudi la pasta", &"salame": "Avanti e indietro: arrotola il salame",
		&"cuddhura": "Trascina: ferma l'uovo con le striscioline", &"rustico": "Trascina: copri e chiudi il bordo",
		&"disco": "Premi col tagliapasta e gira", &"pallina": "Gira col dito: fai le palline"}.get(tipo, "Trascina gli gnocchi sulla " + ("grattugia" if _grattugia else "forchetta"))
	var detto := testo_passo() + " " + ricetta_nome
	if tipo == &"salame" and Cibo.dice(detto, "crocchett"):
		istruzione = "Avanti e indietro: arrotola la crocchetta"
	elif tipo == &"gnocchi" and not Cibo.dice(detto, "gnocc"):
		istruzione = "Trascina i pezzetti sulla " + ("grattugia" if _grattugia else "forchetta")
	if tipo == &"gnocchi":
		_fai_forchetta()
	_scegli_pasta()
	if tipo == &"disco":
		_fai_sfoglia()
	# gli amaretti vanno sulle ostie: sul legno il loro colore si perdeva
	var ostia: Mesh = null
	if Cibo.dice(testo_passo() + " " + ricetta_nome, "amarett"):
		ostia = Forme.tornio([Vector2(0.031, 0.0003), Vector2(0.0303, 0.0009), Vector2(0.001, 0.001)], 32)
	var carta := Forme.materiale(Color("ded0ab"), 0.9)
	var largo: float = {&"sagne": 0.17, &"salame": 0.15, &"tarallo": 0.072, &"cuddhura": 0.15, &"rustico": 0.085}.get(tipo, 0.065)
	for i in PEZZI:
		if tipo == &"disco":  # stanno nella sfoglia: niente ombra propria
			var d := Forme.pezzo(self, _maglia_pezzo(0.0, i), Cibo.materiale(0.75), posto(i) + Vector3(0, 0.0064, 0))
			d.scale = Vector3.ONE * (1.0 if i < 6 else 1.18)
			d.visible = false  # nella sfoglia il disco non c'è finché il tagliapasta non lo segna
			_nodi.append(d)
			continue
		Forme.ombra(self, largo, {&"sagne": 0.045, &"tarallo": 0.072, &"cuddhura": 0.135, &"rustico": 0.085}.get(tipo, 0.055), posto(i) + Vector3(0, 0.001, 0), 0.5)
		if ha_parola(["quadratini di carta"]):
			Forme.pezzo(self, Forme.lastra(0.086, 0.086, 0.001, 0.003, 0.0003), carta, posto(i) + Vector3(0, 0.0012, 0))
		if ostia:
			Forme.pezzo(self, ostia, Forme.materiale(Color("bfae86"), 0.95), posto(i))  # bianca e larga, con la pasta sopra pareva un uovo
		var alzato: float = {&"sagne": 0.0, &"gnocchi": 0.012, &"cappelletto": 0.001, &"salame": 0.023, &"tarallo": 0.008, &"cuddhura": 0.002, &"rustico": 0.002}.get(tipo, 0.015)
		var m := Forme.pezzo(self, _maglia_pezzo(0.0, i), Cibo.granoso() if tipo == &"salame" else Cibo.materiale(0.75), posto(i) + Vector3(0, alzato, 0))
		if tipo == &"sagne":
			m.rotation.y = sin(i * 7.7) * 0.18
		elif tipo == &"gnocchi":
			m.rotation.y = PI / 2.0 + Cibo.caso(i, 15) * 0.85
			m.rotation.x = Cibo.caso(i, 5) * 0.2  # non tutti appoggiati dritti
		else:
			m.rotation.y = Cibo.caso(i, 15) * 0.3
		m.scale = Cibo.misura(i, 0.8) * float({&"sagne": 1.45, &"gnocchi": 1.55, &"salame": 1.25, &"cappelletto": 1.55, &"cuddhura": 1.05, &"rustico": 1.1}.get(tipo, 1.2))
		_nodi.append(m)
	var pol := Forme.ombra(self, 0.05, 0.065, Vector3(0, 0.04, 0), 0.4)
	pol.visible = false
	_pollice = pol
	_infarina()


## La sfoglia stesa da cui si ritagliano i dischi, e il tagliapasta di latta che va dove lavora il dito
func _fai_sfoglia() -> void:
	_colore = Color("e8cd90")
	Forme.ombra(self, 0.36, 0.28, Vector3(0, 0.001, -0.02), 0.45)
	var stendi := load("res://cucina/gesti/stendi.gd") as GDScript
	var pasta: StandardMaterial3D = stendi.call(&"materiale_pasta")
	pasta.albedo_color = Color(0.92, 0.9, 0.86)  # sotto la finestra la sfoglia chiara sbiancava
	var foglio := Forme.pezzo(self, stendi.call(&"_foglio", Color("dcbc76"), 0.45), pasta, Vector3(0, 0.0004, -0.02))
	foglio.scale = Vector3(1.52, 0.5, 1.2)
	var anello := TorusMesh.new()
	anello.inner_radius = 0.029
	anello.outer_radius = 0.0315
	anello.rings = 32
	anello.ring_segments = 6
	_tagliapasta = Forme.pezzo(self, anello, Forme.acciaio(), posto(0) + Vector3(0, 0.02, 0))
	_tagliapasta.scale.y = 7.0


## Di che impasto sono: carne, mandorle, cioccolato, patate… lo dicono passo, titolo e ingredienti
func _scegli_pasta() -> void:
	var detto := testo_passo() + " " + ricetta_nome
	_schiacciata = ha_parola(["schiacciale"])
	for c: Array in [["(polpett|brodo ripieno|carne)", "b5705c"], ["(salame|cioccolat|cacao)", "5a3320"], ["impan", "d9a44e"], ["cerchi doppi", "ecd08a"],
			["(crocchett|patat)", "e8d08a"], ["(amarett|mandorl)", "c2a67c"]]:
		if Cibo.dice(detto, c[0]):
			_colore = Color(str(c[1]))
			return


func _maglia_pezzo(k: float, i: int) -> ArrayMesh:
	match tipo:
		&"sagne":
			return Cibo.sagna(k * 3.0, i + 1)
		&"gnocchi":
			return Cibo.gnocco(k, i + 1)
	if tipo == &"cappelletto" and ha_parola(["estremit"]):
		k = 0.6 + 0.4 * k  # la mezzaluna è già piegata: si uniscono le punte
	return Pezzetti.maglia(tipo, k, i + 1, _colore, _schiacciata)


## La forchetta (o la grattugia) che sta sotto lo gnocco da rigare
func _fai_forchetta() -> void:
	_forchetta = Node3D.new()
	add_child(_forchetta)
	var attrezzo := Node3D.new()
	_forchetta.add_child(attrezzo)
	if _grattugia:
		for p: Array in Pezzetti.grattugia():
			Forme.pezzo(attrezzo, p[0], p[1], p[2] if p.size() > 2 else Vector3.ZERO)
	else:
		Forme.pezzo(attrezzo, Pezzetti.forchetta(), Forme.acciaio())
	attrezzo.scale = Vector3.ONE * (1.25 if _grattugia else 1.45)  # lo gnocco sta nel mezzo e l'attrezzo gli esce intorno
	attrezzo.rotation.x = -deg_to_rad(PENDE)  # il manico alzato: la mano passa sopra il pezzo della fila davanti


## Un disco spesso: sopra e sotto, con abbastanza anelli per incavarsi bene
func _cuscino() -> ArrayMesh:
	var s: Array = []
	for i in 9:
		s.append(Vector2(maxf(0.0005, 0.031 * sin(PI / 2.0 * i / 8.0)), 0.0))
	s.append(Vector2(0.031, 0.009))
	for i in range(7, -1, -1):
		s.append(Vector2(maxf(0.0005, 0.031 * sin(PI / 2.0 * i / 8.0)), 0.018))
	return Forme.tornio(s, 28)


func premi(p: Vector3) -> void:
	super(p)
	_sotto = _vicino(p)


func _vicino(p: Vector3) -> int:
	var meglio := -1
	var d := 0.055
	for i in PEZZI:
		# il nastro è lungo: lo si prende anche dai capi
		var q := Vector2((p.x - posto(i).x) * (0.45 if tipo == &"sagne" else 1.0), p.z - posto(i).z).length()
		if q < d and _fatti[i] < 1.0:
			d = q
			meglio = i
	return meglio


func muovi(p: Vector3) -> void:
	var passo_dito := Vector2(p.x - dito.x, p.z - dito.z).length()
	super(p)
	if not premuto:
		return
	if _sotto < 0:
		_sotto = _vicino(p)
		return
	_fatti[_sotto] = minf(1.0, _fatti[_sotto] + passo_dito / CORSA)
	_segna(_sotto, Vector2(p.x - posto(_sotto).x, p.z - posto(_sotto).z).limit_length(0.04))
	var somma := 0.0
	for f in _fatti:
		somma += f
	fatto = somma / PEZZI
	if _fatti[_sotto] >= 1.0:
		_segna(_sotto, Vector2.ZERO)
		suono(&"orecchietta", 100)
		vibra(25)
		pezzo_fatto(posto(_sotto))
		sbuffo(&"farina", posto(_sotto), Color(1, 0.97, 0.9))
		_sotto = -1
		if somma > PEZZI - 0.05:
			fatto = 1.0


func rilascia() -> void:
	super()
	if _sotto >= 0:
		_segna(_sotto, Vector2.ZERO)
	_sotto = -1


func _segna(i: int, verso: Vector2) -> void:
	if tipo != &"orecchietta":
		# la maglia si rifà solo quando cambia abbastanza da vedersi
		var passo_k := int(_fatti[i] * 10.0)
		if passo_k != _a_che_punto[i]:
			_a_che_punto[i] = passo_k
			_nodi[i].mesh = _maglia_pezzo(passo_k / 10.0, i)
			_nodi[i].visible = tipo != &"disco" or passo_k > 0
		return
	_mm.set_instance_custom_data(i, Color(_fatti[i], verso.x, verso.y, i * 3.7))


## Dalla tastiera il pollice passa su un pezzetto alla volta
func guida(t: float) -> Vector3:
	for i in PEZZI:
		if _fatti[i] < 1.0:
			if _sotto != i:
				_sotto = i
				dito = posto(i)
			return posto(i) + Vector3(0, piano, sin(t * 9.0) * 0.022)
	return Vector3.ZERO


## Il primo pezzetto ancora da fare
func _primo() -> int:
	for i in PEZZI:
		if _fatti[i] < 1.0:
			return i
	return -1


func accenno(t: float) -> Vector3:
	return posto(maxi(0, _primo())) + Vector3(0, piano, fmod(t, 0.75) * 0.08 - 0.03)


## La mano dalla parte del pezzo lavora dove sta il dito (per gli gnocchi è la destra: la sinistra ha la forchetta).
## Le sagne si attorcigliano a due mani, un capo per parte.
func _mani_al_lavoro(delta: float) -> void:
	var i := _sotto if _sotto >= 0 else _primo()
	if i < 0 and not premuto:
		scosta(1, delta)
		scosta(-1, delta)
		return
	var p := posto(maxi(0, i))
	# sulla fila di dietro il braccio sale e va indietro, su quella davanti resta basso e viene avanti: così non
	# passa sopra i pezzi accanto
	var giro := 94.0 if p.z < -0.02 else 66.0
	var china := 12.0 if p.z < -0.02 else 6.0
	if tipo == &"sagne":
		# i due capi fra le dita: la destra rigira il polso mentre il nastro si attorciglia
		var rollio := -10.0 + 34.0 * sin(_fatti[maxi(0, i)] * PI * 5.0)
		var tira := clampf(dito.z - p.z, -0.03, 0.03) * 0.5 if premuto else 0.0
		# le braccia vengono di lato, lungo il nastro
		porta_mano(-1, &"pizzico", &"pizzico", p + Vector3(-0.094, 0.022, 0.0), ManiNonna.base_mano(-1, 96.0, 12.0, -10.0), delta, 16.0)
		porta_mano(1, &"pizzico", &"pizzico", p + Vector3(0.094, 0.022, tira), ManiNonna.base_mano(1, 96.0, 12.0, rollio), delta, 18.0)
		return
	_lato = 1 if _forchetta else dalla_parte(dito.x if premuto else p.x, _lato)
	# le dita stanno sul fianco del pezzo, dalla parte del braccio: il pezzo si vede mentre prende forma
	var dove := Vector3(dito.x + 0.022 * _lato, 0.046, dito.z) if premuto else p + Vector3(0.058 * _lato, 0.07, 0.02)
	if _forchetta:  # lo gnocco si tiene dal lato lontano: sulla forchetta si deve vedere tutto
		dove = Vector3(dito.x + 0.03, 0.052, dito.z - 0.036) if premuto else p + Vector3(0.064, 0.08, -0.03)
	porta_mano(_lato, &"pizzico", &"pizzico", dove, ManiNonna.base_mano(_lato, giro, china, -10.0), delta, 18.0)
	if not _forchetta:
		scosta(-_lato, delta)
	elif _forchetta.visible:
		var manico := 0.125 if _grattugia else 0.162
		impugna_attrezzo(-1, _forchetta.position + Vector3(0, 0.012 + manico * sin(deg_to_rad(PENDE)), manico),
			Vector3(0, sin(deg_to_rad(PENDE)), -cos(deg_to_rad(PENDE))), delta, 20.0)
	else:
		scosta(-1, delta)


func _process(_delta: float) -> void:
	_pollice.visible = premuto
	_pollice.position = Vector3(dito.x, 0.035, dito.z)
	if _tagliapasta:
		var k := _sotto if _sotto >= 0 else _primo()
		_tagliapasta.visible = k >= 0
		if k >= 0:
			var su := 0.012 if premuto else 0.03
			_tagliapasta.position = _tagliapasta.position.lerp(posto(k) + Vector3(0, su, 0), 1.0 - exp(-_delta * 14.0))
	if _forchetta:
		var i := _sotto if _sotto >= 0 else _primo()
		_forchetta.visible = i >= 0
		if i >= 0:
			_forchetta.position = _forchetta.position.lerp(posto(i), 1.0 - exp(-_delta * 14.0))
	_mani_al_lavoro(_delta)
