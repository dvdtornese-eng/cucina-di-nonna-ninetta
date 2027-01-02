extends GestoMani
## Mescolare: il mestolo segue il cerchio del dito nel tegame di coccio; il sugo fa l'onda e la scia e si addensa.

const R := 0.14
const GIRI := 6.0
const COPPA := Vector2(0.034, 0.048)  ## mezza larghezza e mezza lunghezza della coppa del mestolo
const GIRATO := 1.134  ## 65°: il manico esce di lato, verso la mano destra
## parole → colore fresco, colore addensato (vale la prima riga che combacia)
const COLORI := [
	["pastella", "e9cf8c", "dcb768"],
	["diventa nero", "c8781c", "2c1406"],  # il caramello che si brucia apposta
	["zucchero bruciato", "dcb070", "c48e4a"],
	["lenticch", "8a5a22", "6a4014"],
	["maionese", "f7e49a", "eed170"],
	["(passata|pomodor|pelati)", "c4501f", "8e2a12"],  # «sugo» da solo è rosso solo se la ricetta ha il pomodoro
	["sugo di carne", "8a4a1e", "5a2c10"],
	["(scalda latte|latte e panna|nel latte|latte tiepido)", "fbf7ea", "f6ecd2"],  # è ancora latte: la crema viene dopo
	["(latte|crema si|besciamella|zucchero|tuorl|amido)", "f8e496", "eebc45"],
	["(sbatt\\w+ [^.]*uov|uova sbattute)", "f4cc50", "e0ac30"],
	["(fav[ae]\\b|purè|purea|legum)", "d8bd6a", "b9953c"],
	["(cec[ei]\\b|cicerchi)", "b7873d", "8f6426"],
	["(polpa|maionese|melanzan)", "c3b184", "a0875a"],
	["(conigl|agnello|carne\\b)", "9a5a2a", "6a3416"],
	["(soffri|appassire|rosola|scalda.*olio|litri d'olio)", "d9a62c", "b47c14"],
	["(verdur|cicori|rape\\b)", "9c9a3e", "5d6a23"],
	["(brodo|minestra)", "cfa24a", "a87c2a"],
	["(vino bianco|marsala)", "cfa650", "a87e34"],
	["(mosto|vincotto|vino\\b|miele)", "7a2418", "35100d"],
]
## quanti pezzi di ogni cibo stanno nel tegame
## i dadini dell'insalata russa: barbabietole, carote, fagiolini, patate, chiare, cetriolini
const DADINI := [Color("96204e"), Color("ee7a14"), Color("5f8f22"), Color("ecc85e"), Color("fbf8ee"), Color("6a7a22"), Color("ecc85e")]
## pangrattato, formaggio, prezzemolo e aglio mescolati asciutti; le lenticchie
const BRICIOLE := [Color("c89650"), Color("eed9a0"), Color("b88440"), Color("5c7a2c"), Color("eed9a0"), Color("f6efd8")]
const LENTICCHIE := [Color("8a6a32"), Color("6e4e22"), Color("9c7c40"), Color("7a5a2a")]
const MAIONESE := Color("f7e7a0")
const ROSOLATA := Color(0.88, 0.6, 0.38)  ## per cui si moltiplica la carne cruda quando è ben rosolata
## Passi in cui le parole da sole mettono nel tegame il cibo sbagliato o niente: [parola del titolo, parola del passo,
## cosa c'è (liste [maglia, quanti, grandezza, tinta facoltativa]; una lista di colori = miscuglio fitto), colore del
## sugo («» = quello delle parole; «asciutto» = niente sugo)]. Vale la prima riga che combacia.
const NEL_PASSO := [
	["costolette", "besciamella", {"miscuglio": [Color("c8605a"), Color("b4474a"), Color("d8877c")], "quanti": 70, "grandezza": 0.7}, "f8e496"],
	["spinaci per contorno", "sugo di carne", [[&"foglia_cotta", 12, 0.8]], "b9a24a"],
	["stracotto", "tutto insieme", [[&"carne", 5, 1.2], [&"cipolla", 8, 1.0], [&"sedano", 3, 0.8]], "d9a62c"],
	["frittata di cipolle", "in padella", [[&"cipolla", 60, 1.1]], "asciutto"],
	["orecchiette con le cime", "scola pasta", [[&"orecchietta", 95, 1.1], [&"foglia_cotta", 16, 0.8]], "asciutto"],
	["orecchiette con le cime", "acciughe", [[&"aglio", 3, 1.2], [&"acciuga", 7, 0.8], [&"peperoncino", 4, 1.0]], "asciutto"],
	["pomodori scattarisciati", "appassire", [[&"cipolla", 18, 0.9], [&"peperoncino", 4, 1.0]], "d9a41e"],
	["spaghetti con le acciughe", "burro", [[&"acciuga", 8, 0.7]], "c4581c"],
	["ciceri", "unisci la pasta", [[&"ceci", 46, 1.25], [&"tria", 16, 1.0]], ""],
	["insalata russa", "colla di pesce a bagno", [], "d9d2ae"],
	["tonnato", "pesta il tonno", {"miscuglio": [Color("d2b088"), Color("c8a27a"), Color("dcbc94"), Color("c4a07c"), Color("d8b690"), Color("6e7a32")], "quanti": 90, "grandezza": 0.5}, "dcc290"],
	["torta di ricotta", "pesta le mandorle", {"miscuglio": [Color("c8975a"), Color("a8763e"), Color("efdcb2")], "quanti": 150, "grandezza": 0.95}, "e4cc96"],
	["mustazz", "resto del cacao", [], "4a2210"],
	["carciofi fritti", "monta a met", [], "f7ecb0"],
	["cavolo nero", "nel sugo il cavolo", [[&"foglia_cotta", 14, 0.9]], "a8361a"],
	["composta", "al fuoco", [[&"spicchio_cotogna", 14, 1.0]], "e8d9a0"],
	["marmellata di arance", "arance al fuoco", {"miscuglio": [Color("f08a1a"), Color("f4a12c"), Color("e67a10")], "quanti": 120, "grandezza": 1.2}, "f0c060"],
	["marmellata di arance", "versa lo zucchero", {"miscuglio": [Color("e87c10"), Color("f0901c"), Color("d86c0a")], "quanti": 120, "grandezza": 1.2}, "e8981f"],
	["cotognata", "mele al fuoco", [[&"arancia", 5, 0.9, Color(0.95, 1.55, 0.75)]], "d9d2ae"],
	["risotto al pomodoro", "versa il riso", [[&"riso", 200, 1.35]], "e8d9a0"],
	["risotto alla milanese", "versa il riso", [[&"riso", 180, 1.35], [&"cipolla", 8, 0.8]], "e6cf8a"],
	["risotto coi funghi", "riso crudo", [[&"riso", 190, 1.35]], "d9b860"],
	["risotto coi piselli", "(assorbito tutto|cottura asciutta)", [[&"riso", 210, 1.35]], "d9c070"],
	["minestrone", "asciutto in una casseruola", [[&"cicoria", 10, 0.7], [&"foglia_cotta", 8, 0.7]], "asciutto"],
	["fagiolini", "tagliali in tre", [[&"fagiolino", 16, 0.8]], "e8c860"],
	["fagiolini", "salsa si unisca", [[&"fagiolino", 14, 0.8]], "f2d466"],
	["baccal", "presa di pepe", [[&"baccala", 6, 1.0], [&"aglio", 3, 1.0]], "d9a62c"],  # anche assaggia.gd
	["ossobuco", "sopra il battuto", [[&"ossobuco", 4, 1.05], [&"cipolla", 9, 1.0]], "d9a62c"],
	["ossobuco", "preso sapore", [[&"ossobuco", 4, 1.05], [&"cipolla", 7, 0.8]], "c48a2c"],
	["acetosa", "quando sono cotte", [[&"foglia_cotta", 12, 0.8]], "8e9a38"],
	["purc?edd", "miele", [[&"pittula", 46, 0.45]], "c8821a"],
	["minestrone", "battuto con il prosciutto", {"miscuglio": [Color("c96a5e"), Color("f1e3d2"), Color("a8423a"), Color("f6efd8"), Color("4f8c25")], "quanti": 110, "grandezza": 0.75}, "d9a62c"],
	["torta di zucca", "nel latte", {"miscuglio": [Color("e8871c"), Color("f09a2c"), Color("d9731a")], "quanti": 280, "grandezza": 0.55}, "f6ecd2"],
	["torta di zucca", "aggiungi tutti", {"miscuglio": [Color("e8871c"), Color("f09a2c"), Color("d9731a")], "quanti": 140, "grandezza": 0.5}, "e8901c"],
	["torta di zucca", "mortaio", {"miscuglio": [Color("c8975a"), Color("a8763e"), Color("efdcb2")], "quanti": 110, "grandezza": 0.9}, "asciutto"],
	["ricciarelli", "mortaio", {"miscuglio": [Color("c8975a"), Color("a8763e"), Color("efdcb2"), Color("f8f4ea")], "quanti": 130, "grandezza": 0.85}, "asciutto"],
	["cipolline", "assaggia prima", [[&"cipolla", 9, 0.8]], "9a4e24"],  # anche assaggia.gd legge queste righe
	# soffritti: il battuto fine si vede a pezzettini, la carne si rivolta nel coccio
	["cavolo nero", "battutino", {"miscuglio": [Color("dd8f80"), Color("f3dcc6"), Color("f6efd8"), Color("e8e0b8")], "quanti": 110, "grandezza": 0.6}, "d9a62c"],
	["pappardelle", "battuto fine", {"miscuglio": [Color("8a3a24"), Color("dd9c8a"), Color("f2ead0"), Color("7c9c3a"), Color("e8781c")], "quanti": 130, "grandezza": 0.65}, "d9a62c"],
	["risotto coi funghi", "battuto", {"miscuglio": [Color("f2ead0"), Color("7c9c3a"), Color("e8781c"), Color("4f7a22")], "quanti": 90, "grandezza": 0.65}, "d9a62c"],
	["zuppa di fagi", "il trito", {"miscuglio": [Color("f2ead0"), Color("7c9c3a"), Color("e8781c"), Color("4f7a22")], "quanti": 90, "grandezza": 0.65}, "d9a62c"],
	["maccheroni alla napoletana", "battuto", [[&"carne", 1, 2.6, Color(0.8, 0.55, 0.4)], [&"cipolla", 14, 0.8]], "d9a62c"],
	["spaghetti colle acciughe", "olio buono", [[&"acciuga", 8, 0.8]], "d9a41e"],
	["sugo di carne", "aggiungi qua", [[&"cipolla", 10, 0.8], [&"sedano", 4, 0.6], [&"carne", 8, 0.75]], "asciutto"],
	["sugo di carne", "rivolta la carne", [[&"carne", 8, 0.8, Color(0.62, 0.36, 0.22)], [&"cipolla", 10, 0.8, Color(0.62, 0.4, 0.18)]], "a8661c"],
	["budino di riso", "riso nel latte", {"miscuglio": [Color("fffaf0"), Color("fbf2da"), Color("fffaf0"), Color("fbf2da"), Color("4a2412"), Color("e8901c")], "quanti": 240, "grandezza": 0.55}, "f4ecd6"],
	["budino di riso", "il riso è cotto", {"miscuglio": [Color("fff4d8"), Color("f8e8b8"), Color("fff4d8"), Color("f8e8b8"), Color("4a2412"), Color("e8901c")], "quanti": 280, "grandezza": 0.55}, "eecb6c"],
	# creme e brodi che le parole tingevano d'altro
	["zabaione", "aggiungi il vino", [], "f6d45c"],
	["cappelletti", "assaggialo", [], "f0d890"],  # il ripieno
	["minestra di pangrattato", "sbatti", [], "f4cc50"],
	["uova strapazzate", "panna", [], "f2cc56"],
	["piselli alla francese", "spappolate", [[&"cipolla_cotta", 10, 0.8]], "d9b45a"],
	["piselli alla francese", "rimetti il sugo", [[&"pisello", 60, 1.0], [&"foglia_cotta", 4, 0.8]], "c4ac4a"],
	["spinaci per contorno", "parmigiano", [[&"foglia_cotta", 12, 0.8]], "b9a24a"],
	["cacciucco", "insieme al pesce", [[&"pesce", 4, 1.5], [&"triglia", 3, 1.25], [&"seppia", 5, 1.0], [&"gambero", 4, 1.2]], "a8361a"],
]

const NEL_TEGAME := {&"ceci": 72, &"fave": 18, &"cipolla": 18, &"aglio": 4, &"peperone": 11, &"carciofo": 9, &"carne": 6, &"ossobuco": 4,
	&"patata": 9, &"pomodoro": 7, &"tria": 16, &"alloro": 3, &"sedano": 4, &"basilico": 5, &"cicoria": 6,
	&"pesce": 5, &"triglia": 4, &"baccala": 6, &"polpo": 8, &"seppia": 10, &"gambero": 8, &"cozza": 10}

var _liquido: ShaderMaterial
var _mestolo := Node3D.new()
var _manico_perno := Node3D.new()
var _vapore: CPUParticles3D
var _bolle: CPUParticles3D
var _tinta := Color.WHITE  ## il colore del sugo, per gli schizzi dietro il mestolo
var _angolo := 0.0
var _gira := 0.0  ## angolo percorso dal sugo
var _veloce := 0.0
var _resto := 0.0
var _mucchi: Array[MultiMeshInstance3D] = []
var _posa: Array = []  ## per ogni mucchio: [raggio, angolo] di ogni pezzo
var _si_disfa := false  ## «riduci in crema»: i pezzi si sciolgono girando
var _rosola: MultiMesh  ## la carne che prende colore mescolando, o null
var _miscuglio: MultiMeshInstance3D  ## dadini, briciole o lenticchie, o null
var _tinte_miscuglio: Array = []
var _copre := false
var _con_mano := false  ## «sbatti con la mano»: niente mestolo, le dita dentro la pastella
var _senza_manici := false
var _basso := 0.0  ## quanto scendono sugo e mestolo nel soffritto


## Soffritto: un velo di grasso sul fondo, con i pezzi e il mestolo più in basso
func _poco_grasso() -> void:
	_basso = 0.03
	_liquido.set_shader_parameter(&"raggio", R * 0.93)
	_bolle.position.y -= _basso
	if nel_passo(self).is_empty():  # solo grasso caldo: il pomodoro viene dopo
		_tinta = Color("d9a62c")
		_liquido.set_shader_parameter(&"chiaro", _tinta)
		_liquido.set_shader_parameter(&"denso", Color("b47c14"))
	if not (get_node("Sugo") as Node3D).visible:
		return
	for posa: Array in _posa:
		for p: Array in posa:
			if p.size() > 2:
				p[2] -= 0.029
			else:
				p.append(-0.029)


## La sagoma del tegame di coccio di raggio `r`
static func tegame(r: float) -> Array:
	return [Vector2(0.001, -0.01), Vector2(r * 0.82, -0.008), Vector2(r * 0.99, 0.015), Vector2(r * 1.1, 0.075), Vector2(r * 1.14, 0.1),
		Vector2(r * 1.1, 0.108), Vector2(r * 1.035, 0.102), Vector2(r, 0.072), Vector2(r * 0.9, 0.022), Vector2(r * 0.7, 0.012), Vector2(0.001, 0.012)]


## I due colori del sugo: [fresco, addensato]. Parla il passo; se tace, la ricetta.
static func colori(g: GestoMani) -> Array:
	var riga := nel_passo(g)
	if not riga.is_empty() and riga[3] != "" and riga[3] != "asciutto":
		return [Color(str(riga[3])), Color(str(riga[3])).darkened(0.18)]
	for testo: String in [g.testo_passo(), g.ricetta_nome + " " + g.ingredienti]:
		for c: Array in COLORI:
			if Cibo.dice(testo, c[0]):
				return [Color(str(c[1])), Color(str(c[2]))]
	return [Color("c8973f"), Color("95601f")]


## La riga di NEL_PASSO che vale per questo passo, o vuota
static func nel_passo(g: GestoMani) -> Array:
	for r: Array in NEL_PASSO:
		if Cibo.dice(g.ricetta_nome, r[0]) and Cibo.dice(g.testo_passo(), r[1]):
			return r
	return []


## I pezzi che si vedono nel tegame: quelli che il passo nomina (se non ne nomina, quelli della ricetta)
static func pezzi(g: GestoMani) -> Array[StringName]:
	var testo := g.testo_passo()
	var trovati := Cibo.quali(testo, NEL_TEGAME.keys())
	if trovati.is_empty() and not Cibo.dice(testo, "(latte|crema si|polpa|maionese|litri|brodo)"):
		trovati = Cibo.quali(g.ricetta_nome, NEL_TEGAME.keys())
	if Cibo.dice(testo, "passata"):
		trovati.erase(&"pomodoro")
	if Cibo.dice(testo, "togli l'alloro"):
		trovati.erase(&"alloro")
	if Cibo.dice(testo, "toglilo"):
		trovati.erase(&"aglio")
	return trovati.slice(0, 4)


func prepara() -> void:
	_con_mano = ha_parola(["con la mano"])
	istruzione = "Sbatti la pastella in tondo" if _con_mano else "Gira il mestolo in tondo"
	raggio = 0.24
	alto = 0.17
	piano = 0.075
	centro = Vector3(0, 0.05, 0)
	elevazione = 58.0
	Forme.ombra(self, 0.46, 0.46, Vector3(0, -0.012, 0), 0.6)
	# in tavola si lavora in una ciotola chiara, senza manici, vapore e bolle: le uova montate non stanno sul fuoco
	var pesta := ha_parola(["mortaio"])  # il mortaio di pietra col pestello di legno
	if pesta:
		istruzione = "Pesta nel mortaio: gira il pestello"
	var a_freddo := pesta or str(passo.get("luogo", "")) == "tavola"
	_senza_manici = a_freddo
	var riga := nel_passo(self)
	var asciutto: bool = not riga.is_empty() and riga[3] is String and riga[3] == "asciutto"
	var in_padella := asciutto and ha_parola(["padella"])  # si salta in padella: ferro, non il coccio del brodo
	if in_padella:
		(load("res://cucina/gesti/friggi.gd") as GDScript).call(&"ferro_di_padella", self, R)
		var fondo := CylinderMesh.new()  # ferro unto: si vede che è il fondo di una padella, non un brodo
		fondo.top_radius = R * 0.93
		fondo.bottom_radius = R * 0.93
		fondo.height = 0.002
		fondo.radial_segments = 44
		var unto := Forme.materiale(Color("5a4a3a"), 0.28, 0.6)
		unto.emission_enabled = true
		unto.emission = Color("1c1108")
		Forme.pezzo(self, fondo, unto, Vector3(0, 0.012, 0))
	else:
		Forme.pezzo(self, Forme.tornio(tegame(R), 48), Forme.materiale(Color("a8a196"), 0.8) if pesta \
			else (Forme.materiale(Color("ede3cf"), 0.25) if a_freddo else Forme.coccio())).name = "Tegame"
	for lato: float in ([] if a_freddo or in_padella else [-1.0, 1.0]):
		var ansa := TorusMesh.new()
		ansa.inner_radius = 0.022
		ansa.outer_radius = 0.037
		ansa.rings = 20
		ansa.ring_segments = 8
		Forme.pezzo(self, ansa, Forme.coccio(), Vector3(lato * R * 1.16, 0.085, 0))
	_liquido = ShaderMaterial.new()
	_liquido.shader = load("res://cucina/liquido.gdshader")
	_liquido.set_shader_parameter(&"raggio", R * 1.02)
	var tinte := colori(self)
	_liquido.set_shader_parameter(&"chiaro", tinte[0])
	_liquido.set_shader_parameter(&"denso", tinte[1])
	# creme, puree e besciamelle non sono brodi: coprenti, lisce, con le volute lasciate dal mestolo
	var cremoso := _con_mano or Cibo.dice(ricetta_nome, "zabaione") or Cibo.dice(testo_passo(), "(crema si|in crema|addens|besciamella|purè|purea)")
	_liquido.set_shader_parameter(&"vellutato", 1.0 if cremoso else 0.0)
	_liquido.set_shader_parameter(&"scurisce", 0.0 if tinte[0].get_luminance() > 0.93 else 1.0)
	var disco := PlaneMesh.new()
	disco.size = Vector2.ONE * R * 2.04
	disco.subdivide_width = 56 if cremoso else 40
	disco.subdivide_depth = 56 if cremoso else 40
	Forme.pezzo(self, disco, _liquido, Vector3(0, 0.062, 0)).name = "Sugo"
	add_child(_mestolo)
	# mestolo di legno: la coppa affonda nel sugo (di lei esce l'orlo dalla parte del manico, il resto si vede
	# in trasparenza: lo disegna il sugo) e il manico le entra nell'orlo
	var legno := Forme.legno().duplicate() as StandardMaterial3D
	legno.albedo_color = Color(0.8, 0.73, 0.66)
	legno.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mestolo.add_child(_manico_perno)
	var profilo := [Vector2(0.001, -0.022), Vector2(0.024, -0.018), Vector2(0.036, -0.008), Vector2(0.04, 0.003), Vector2(0.038, 0.007),
		Vector2(0.032, 0.005), Vector2(0.026, -0.001), Vector2(0.015, -0.004), Vector2(0.001, -0.005)]
	var coppa := Forme.pezzo(_manico_perno, Forme.tornio(profilo, 32), legno, Vector3(0, 0.065, 0))
	coppa.scale = Vector3(COPPA.x / 0.04, 1.0, COPPA.y / 0.04)
	coppa.rotation.x = deg_to_rad(-13.0)
	coppa.name = "Coppa"
	var da := Vector3(0, 0.07, 0.043)  # sull'orlo, dalla parte di chi tiene
	var a := Vector3(0, 0.25, 0.115)
	var piega := atan2(a.z - da.z, a.y - da.y)
	var manico := CylinderMesh.new()
	manico.top_radius = 0.0095
	manico.bottom_radius = 0.0085
	manico.height = da.distance_to(a)
	manico.radial_segments = 12
	Forme.pezzo(_manico_perno, manico, legno, (da + a) / 2.0).rotation.x = piega
	var collo := CylinderMesh.new()  # si allarga dove entra nella coppa
	collo.top_radius = 0.0088
	collo.bottom_radius = 0.016
	collo.height = 0.036
	collo.radial_segments = 12
	Forme.pezzo(_manico_perno, collo, legno, da.lerp(a, 0.07)).rotation.x = piega
	var pomo := SphereMesh.new()
	pomo.radius = 0.0095
	pomo.height = 0.019
	pomo.radial_segments = 12
	pomo.rings = 6
	Forme.pezzo(_manico_perno, pomo, legno, a)
	if pesta:  # niente coppa: il manico si ingrossa e finisce in una testa tonda
		coppa.visible = false
		manico.top_radius = 0.013
		manico.bottom_radius = 0.02
		var testa := SphereMesh.new()
		testa.radius = 0.028
		testa.height = 0.062
		Forme.pezzo(_manico_perno, testa, legno, da)
	# il manico esce di lato, verso la mano destra, così si vede tutto
	_manico_perno.rotation.y = GIRATO
	_mestolo.position = Vector3(0, 0, 0.06)
	_mestolo.visible = not _con_mano
	_liquido.set_shader_parameter(&"coppa_misure", COPPA)
	_liquido.set_shader_parameter(&"coppa_giro", GIRATO)
	_vela_coppa()
	_mani_al_lavoro(1.0)
	_metti_pezzi()
	_vapore = Forme.nuvola(self, 9, 1.8, 0.042, Color(1, 0.97, 0.92, 0.09), Vector3(0, 0.02, 0), 0.07, 16.0, true)
	_vapore.emission_sphere_radius = R * 0.6
	_vapore.position = Vector3(0, 0.1, -0.02)
	_vapore.emitting = not calmo and not a_freddo
	_bolle = Forme.nuvola(self, 4 if cremoso and not _con_mano else 14, 0.7, 0.014, Color(1.0, 0.85, 0.6, 0.35 if cremoso else 0.55), Vector3.ZERO, 0.004, 5.0)
	_bolle.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_bolle.emission_ring_axis = Vector3.UP
	_bolle.emission_ring_radius = R * 0.88
	_bolle.emission_ring_inner_radius = R * 0.3
	_bolle.emission_ring_height = 0.001
	_bolle.position = Vector3(0, 0.067, 0)
	_bolle.emitting = not calmo and not a_freddo and not asciutto
	# bolle con l'orlo chiaro: si leggono come bolle e non come macchie
	var orlo := ((_bolle.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture as GradientTexture2D
	orlo.gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.82, 1.0])
	orlo.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.3), Color.WHITE, Color(1, 1, 1, 0)])
	_tinta = tinte[0]
	if str(passo.get("azione", "")) == "fry":
		_poco_grasso()


## Il sugo disegna in trasparenza la coppa che ci sta dentro
func _vela_coppa() -> void:
	_liquido.set_shader_parameter(&"coppa", Vector3(_mestolo.position.x, _mestolo.position.z, 0.0 if _con_mano else 1.0))


func _metti_pezzi() -> void:
	_si_disfa = Cibo.dice(testo_passo(), "(crema|frulla|riduci|disf|schiaccia)")
	var quali := pezzi(self)
	var i := 0
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	var riga := nel_passo(self)
	if not riga.is_empty():
		_metti_riga(sorte, riga)
		quali = []
	elif Cibo.dice(ricetta_nome, "insalata russa"):
		var condito := Cibo.dice(testo_passo(), "(maionese|colla|composto)")
		_metti_miscuglio(sorte, DADINI, 170, 1.0, condito, not condito)
		quali = []
	elif Cibo.dice(testo_passo(), "pangrattato") and not Cibo.dice(testo_passo(), "(olio|latte|uov|sugo|brodo|vino|acqua|burro)"):
		_metti_miscuglio(sorte, BRICIOLE, 420, 0.4, false, true)
		quali = []
	elif Cibo.dice(testo_passo(), "lenticch"):
		_metti_miscuglio(sorte, LENTICCHIE, 190, 0.55, false, false)
	for nome in quali:
		var quanti := int(NEL_TEGAME[nome] / (1.0 if quali.size() == 1 else 1.5))
		# la carne entra cruda solo se il passo la mette a rosolare: allora si colora mescolando
		var cruda: bool = nome == &"carne" and Cibo.dice(testo_passo(), "(soffri|rosol)")
		var n := Cibo.mucchio(self, &"carne_cotta" if nome == &"carne" and not cruda else nome, maxi(3, quanti))
		if cruda:
			_rosola = n.multimesh
		var posa: Array = []
		for k in n.multimesh.instance_count:
			i += 1
			# sparsi a caso: con due passi regolari i pezzi si mettevano in file
			posa.append([R * 0.88 * sqrt(sorte.randf() * 0.94 + 0.03), i * 2.39996 + sorte.randf_range(-0.9, 0.9)])
		_mucchi.append(n)
		_posa.append(posa)
	_galleggia()


## Quello che dice la riga di NEL_PASSO: un miscuglio fitto, o pezzi contati
func _metti_riga(sorte: RandomNumberGenerator, riga: Array) -> void:
	if riga[2] is Dictionary:
		_metti_miscuglio(sorte, riga[2].miscuglio, riga[2].quanti, riga[2].grandezza, false, riga[3] == "asciutto")
		return
	(get_node("Sugo") as Node3D).visible = riga[3] != "asciutto"
	var i := 0
	for c: Array in riga[2]:
		var n := Cibo.mucchio(self, c[0], c[1])
		var posa: Array = []
		for k in n.multimesh.instance_count:
			i += 1
			# [raggio, angolo, alzata, grandezza]
			posa.append([R * 0.86 * sqrt(sorte.randf() * 0.94 + 0.03), i * 2.39996 + sorte.randf_range(-0.9, 0.9),
				-0.035 if riga[3] == "asciutto" else 0.0, c[2]])
			if c.size() > 3:
				n.multimesh.set_instance_color(k, c[3])
		_mucchi.append(n)
		_posa.append(posa)


## Un miscuglio fitto di pezzettini di più colori. `asciutto`: senza sugo; `copre`: girando si vela di maionese
func _metti_miscuglio(sorte: RandomNumberGenerator, tinte: Array, quanti: int, grandezza: float, copre: bool, asciutto: bool) -> void:
	(get_node("Sugo") as Node3D).visible = not asciutto
	_copre = copre
	_tinte_miscuglio = tinte
	_miscuglio = Cibo.mucchio(self, &"dado", quanti)
	var posa: Array = []
	for k in quanti:
		var r := R * 0.86 * sqrt(sorte.randf() * 0.96 + 0.02)
		var monte := sorte.randf() * (1.0 - r / R * 0.6)
		posa.append([r, k * 2.39996 + sorte.randf_range(-0.9, 0.9), (-0.035 if asciutto else 0.004) + monte * 0.022 * grandezza, grandezza])
	_mucchi.append(_miscuglio)
	_posa.append(posa)
	_colora_miscuglio()


func _colora_miscuglio() -> void:
	var coperti := 0.5 * fatto if _copre else 0.0
	for k in _miscuglio.multimesh.instance_count:
		_miscuglio.multimesh.set_instance_color(k, (_tinte_miscuglio[k % _tinte_miscuglio.size()] as Color).lerp(MAIONESE, coperti))


## I pezzi girano col sugo, si scansano dal mestolo e, se deve venire una crema, si disfano
func _galleggia() -> void:
	var y := 0.0642 - 0.012 * fatto
	var disfatti := 1.0 - (0.8 * fatto if _si_disfa else 0.0)
	var m := Vector2(_mestolo.position.x, _mestolo.position.z)
	for n in _mucchi.size():
		var grandezza := disfatti * (1.25 if _mucchi[n].multimesh.mesh == Cibo.maglia(&"ceci") else 1.0)
		var mm := _mucchi[n].multimesh
		for k in mm.instance_count:
			var r: float = _posa[n][k][0]
			var a: float = _posa[n][k][1] + _gira * (1.0 - r / R * 0.18)
			var p := Vector2(cos(a), sin(a)) * r
			var via := p - m
			if via.length() < COPPA.y:
				p = m + (via.normalized() if via.length() > 0.001 else Vector2.RIGHT) * COPPA.y
			p = p.limit_length(R * 0.9)
			var base := Basis(Vector3.UP, -a + k * 1.7) * Basis(Vector3.RIGHT, sin(k * 5.3 + _gira * 0.7) * 0.35)
			var su: float = _posa[n][k][2] if _posa[n][k].size() > 2 else 0.0
			var quanto: float = grandezza * (float(_posa[n][k][3]) if _posa[n][k].size() > 3 else 1.0)
			mm.set_instance_transform(k, Transform3D(base.scaled(Vector3.ONE * quanto), Vector3(p.x, y + su + 0.0025 * sin(k * 3.1 + _gira), p.y)))
	if _miscuglio:
		_colora_miscuglio()
	if _rosola:
		for k in _rosola.instance_count:
			_rosola.set_instance_color(k, Cibo.tinta(k) * Color.WHITE.lerp(ROSOLATA, fatto))


func premi(p: Vector3) -> void:
	super(p)
	_angolo = atan2(p.z, p.x)


func muovi(p: Vector3) -> void:
	super(p)
	if not premuto or Vector2(p.x, p.z).length() < 0.012:
		return
	var a := atan2(p.z, p.x)
	var d := wrapf(a - _angolo, -PI, PI)
	_angolo = a
	_gira += d
	_veloce = clampf(_veloce + d * 1.6, -6.0, 6.0)
	_resto += absf(d)
	avanza(absf(d) / (TAU * GIRI))
	if _resto > PI * 1.3:
		_resto = 0.0
		sbuffo(&"gocce", Vector3(_mestolo.position.x, 0.07, _mestolo.position.z), _tinta.lightened(0.25))
		momento(&"mescola", p + Vector3(0, 0.03, 0), 400)
		vibra(8)


## La destra gira il mestolo, la sinistra tiene fermo il tegame per l'ansa
func _mani_al_lavoro(delta: float) -> void:
	if _con_mano:
		# le dita pescano nella pastella e la tirano su, dal basso in alto
		var su := 0.022 * maxf(0.0, sin(_gira * 2.0)) if premuto else 0.03
		porta_mano(1, &"artiglio", &"punta", _mestolo.position + Vector3(0.012, 0.052 + su, 0),
			ManiNonna.base_mano(1, 58.0, 34.0, -8.0), delta, 24.0)
		impugna(-1, Vector3(-R * 1.14 - 0.004, 0.092, 0.008), Vector3(0, 0, -1), Vector3(0.7, -0.25, -0.68), delta)  # regge l'orlo
		return
	impugna(1, _mestolo.position + _manico_perno.basis * Vector3(0, 0.232, 0.108), _manico_perno.basis * Vector3(0, 0.928, 0.371),
		Vector3(-1.0, -0.3, -0.3), delta, 24.0)
	# il coccio si tiene per il manico; la ciotola, che non ne ha, per l'orlo: più in fuori la mano restava per aria
	var presa := Vector3(-R * 1.14 - 0.004, 0.092, 0.008) if _senza_manici else Vector3(-R * 1.16 - 0.03, 0.09, 0.008)
	impugna(-1, presa, Vector3(0, 0, -1), Vector3(0.7, -0.25, -0.68), delta)


func guida(t: float) -> Vector3:
	return Vector3(cos(t * 3.6) * 0.075, piano, sin(t * 3.6) * 0.075)


func _process(delta: float) -> void:
	var meta := Vector3(dito.x, 0, dito.z).limit_length(R * 0.7) if premuto else _mestolo.position
	_mestolo.position = _mestolo.position.lerp(meta, 1.0 - exp(-delta * 16.0))
	_mestolo.position.y = -0.012 * fatto  # segue il sugo che cala
	_mestolo.position.y -= _basso
	_vela_coppa()
	_mani_al_lavoro(delta)
	_veloce = lerpf(_veloce, 0.0, 1.0 - exp(-delta * 1.8))
	continuo(&"mestolo", clampf(absf(_veloce) / 2.0, 0.0, 1.0) if premuto and not _con_mano else 0.0)
	if _con_mano:  # «finché fa le bolle»
		_bolle.emitting = not calmo and fatto > 0.25
	_galleggia()
	_liquido.set_shader_parameter(&"mestolo", Vector2(_mestolo.position.x, _mestolo.position.z))
	_liquido.set_shader_parameter(&"gira", _gira)
	_liquido.set_shader_parameter(&"mosso", clampf(absf(_veloce) / 3.0, 0.0, 1.0))
	_liquido.set_shader_parameter(&"verso", signf(_veloce))
	_liquido.set_shader_parameter(&"addensato", fatto)
	# mescolando il fondo si smuove: più vapore e più bolle
	_vapore.speed_scale = 1.0 + clampf(absf(_veloce) / 3.0, 0.0, 1.0) * 0.8
	_bolle.speed_scale = 1.0 + clampf(absf(_veloce) / 2.0, 0.0, 1.0) * 1.6
	# addensandosi il sugo cala un poco e fuma meno
	(get_node("Sugo") as Node3D).position.y = 0.062 - 0.012 * fatto
	(get_node("Sugo") as Node3D).position.y -= _basso


func _exit_tree() -> void:
	continuo(&"mestolo", 0.0)
