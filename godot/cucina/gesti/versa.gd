extends GestoMani
## Versare l'olio o il vino, versare l'acqua, spolverare sale e farina: tenendo premuto la brocca (o la ciotolina)
## si inclina; il filo o la pioggia vanno dove sta il dito e la terrina si riempie.

const R := 0.12
const FONDO_POLVERE := 0.017  ## dove si posa ciò che si sparge
const Mescola := preload("res://cucina/gesti/mescola.gd")
const Condito := preload("res://cucina/gesti/condito.gd")
const Portata := preload("res://cucina/portata.gd")
## dove finisce: [raggio dello specchio a vuoto e da pieno, quanto sale il livello, quanto il dito lo sposta, quanto più su sta la brocca]
const MISURE := {&"ciotola": [0.064, 0.112, 0.042, R * 0.6, 0.0], &"pentola": [0.084, 0.114, 0.042, R * 0.5, 0.025],
	&"stampo": [0.1, 0.12, 0.034, R * 0.5, 0.0], &"cassetta": [0.098, 0.11, 0.036, R * 0.4, 0.0], &"vaso": [0.059, 0.059, 0.1, 0.025, 0.05], &"bottiglia": [0.034, 0.034, 0.11, 0.008, 0.09]}

## che cosa può stare già nella pentola o nel vaso
## con uno di questi nel passo c'è qualcosa da versare davvero
const LIQUIDI := "(acqua|olio|latte|vino|mosto|vincotto|salsa|passata|sugo|brodo|succo|liquor|sciroppo|caff|rosolio|alcol)"

const DENTRO := [&"carne", &"uovo", &"arancia", &"pomodoro", &"cipolla", &"carota", &"patata", &"carciofo", &"fave", &"ceci", &"grano", &"cicoria", &"peperone", &"aglio", &"sedano", &"alloro", &"pesce", &"triglia", &"baccala", &"polpo", &"seppia", &"gambero", &"cozza", &"orecchietta"]

var verso_che: StringName = &"ciotola"
var _colonna: MeshInstance3D  ## nei vasi e nelle bottiglie il liquido si vede di fianco
var _filetti: Node3D  ## le scorze a filetti nel vaso della marmellata, o null
var _colanti: Array[MeshInstance3D] = []  ## le scorze che scendono col filo

var modo: StringName = &"pour"  ## pour, water, sprinkle
var _brocca := Node3D.new()
var _filo: MeshInstance3D
var _acqua := false
var _specchio: ShaderMaterial
var _tinta_filo := Color.WHITE
var _fondo: MeshInstance3D
var _onde: Array[MeshInstance3D] = []  ## i cerchi dove cade il filo
var _t_onda := 0.0
var _pioggia: CPUParticles3D  ## gocce del liquido, o le briciole che cadono
var _polvere: PolvereCheCade  ## farina, zucchero, sale, spezie
var _granelli: MultiMeshInstance3D
var _frutta: MultiMesh  ## mandorle e pinoli che cadono coi confettini, o null
var _cumulo: Cumulo  ## ciò che si è posato
var _scorta: MeshInstance3D  ## ciò che resta nella ciotolina
var _da_posare := 0.0  ## metri cubi in tutto il gesto
var _china := 0.0
var _dove := Vector3.ZERO
var _dentro: StringName = &""  ## che cosa c'è già nella terrina (fave a bagno, frisa, lievito…)
var _ammollo: Array[MultiMeshInstance3D] = []
var _farina: MeshInstance3D  ## il mucchio su cui si versa
var _teglia := false  ## teglia o tiella: coccio basso e largo, non la pentola
var _ferro := false  ## frittate: si versa nel tegame di ferro, e ciò che c'era resta a vista
var _via := 0.0  ## da quanto il gesto è finito
var _galla: Array[Node3D] = []  ## la cipolla o gli spinaci della padella, che salgono con le uova
var _solidi := false  ## si mettono solo pezzi: cadono dalla ciotola, senza filo di liquido
var _cade: Array = []  ## per ogni pezzo: [multimesh, indice, posto, quanto è sceso (-1 = non ancora), da dove]
var _fondo_polvere := FONDO_POLVERE
var _pronto: Array = []  ## il cibo che c'è già (riga di Condito)
var _letto: Dictionary = {}  ## dove si posa il condimento: le forme di quel cibo


## «ungi la teglia», non «aggiungi»
func _unge() -> bool:
	return Cibo.dice(testo_passo(), "\\bungi")


func prepara() -> void:
	tieni_fermo = true
	modo = StringName(str(passo.get("azione", "pour")))
	var metto := modo == &"wait"  # «metti in questo sugo le triglie»: ci vanno i pezzi, poi si aspetta
	if metto:
		modo = &"pour"
	# farina e zucchero senza niente di liquido non escono dalla brocca: si spargono
	if modo == &"pour" and (Cibo.dice(testo_passo(), "versa il pangrattato") \
			or Cibo.dice(testo_passo(), "(farin|zucchero)") and not Cibo.dice(testo_passo(), LIQUIDI)):
		modo = &"sprinkle"
	raggio = 0.19 if modo == &"sprinkle" else 0.205
	alto = 0.19
	piano = 0.05
	elevazione = 46.0
	centro = Vector3(0.0 if modo == &"sprinkle" else 0.02, 0.09, 0)  # la mano della brocca arriva da destra
	istruzione = "Tieni il dito giù e gira" if modo == &"sprinkle" else "Tieni premuto per versare"
	var colore := Color("d6a520")
	var salsa := Cibo.dice(testo_passo(), "(sugo|salsa|conserva|concentrato) di pomodoro") or ha_parola(["pelati"])
	_acqua = modo == &"water" or ha_parola(["acqua"]) and not salsa
	if _acqua:
		colore = Color(0.5, 0.74, 0.86)
	elif ha_parola(["uova sbattute", "sbatti le uova"]):
		colore = Color("efbc34")
	elif ha_parola(["latte"]):
		colore = Color("f4efe2")
	elif ha_parola(["vino bianco", "marsala"]):
		colore = Color("e8d488")
	elif ha_parola(["vino", "mosto", "vincotto"]):
		colore = Color("741c22")
	elif ha_parola(["strato", "teglia unta"]) or _unge():
		pass  # nella teglia da riempire va un filo d'olio, anche se poi ci stanno i pomodori
	elif ha_parola(["succo di limone"]) and not ha_parola(["olio"]):
		colore = Color("ecdf8c")
	elif ha_parola(["salsa", "passata", "pomodor", "sugo", "pelati"]):
		colore = Color("b23a1c")
	elif ha_parola(["salamoia"]):
		_acqua = true
		colore = Color(0.62, 0.74, 0.6)
	elif not ha_parola(["olio", "teglia unta"]) and not _unge():
		# il passo non nomina il liquido: lo dice il titolo («versalo nel bicchiere», «imbottiglia la conserva»)
		if Cibo.dice(ricetta_nome, "caffè"):
			colore = Color("3b2012")
		elif Cibo.dice(ricetta_nome, "^sapa"):
			colore = Color("3a0e0c")
		elif Cibo.dice(ricetta_nome, "pomodor"):
			colore = Color("b23a1c")
		elif Cibo.dice(ricetta_nome, "aranc") and Cibo.dice(ricetta_nome, "(conserva|marmellat)"):
			colore = Color("b85204")  # la marmellata è densa e scura, non un succo
	if ha_parola(["quasi nera"]):  # il fondo scuro si scioglie nell'acqua
		colore = Color(0.36, 0.17, 0.07)
	verso_che = dove_finisce(testo_passo(), str(passo.get("luogo", "")))
	_pronto = Condito.per(passo, ricetta_nome, ingredienti)
	if not _pronto.is_empty():
		verso_che = _pronto[1]
	# «sulla spianatoia»: la farina va sul tavolo, non in una terrina
	if modo == &"sprinkle" and verso_che == &"ciotola" and ha_parola(["sulla spianatoia"]):
		verso_che = &"spianatoia"
		_fondo_polvere = 0.002
	_ferro = verso_che == &"pentola" and Cibo.dice(testo_passo() + " " + ricetta_nome, "(frittata|padella)") and not Cibo.dice(testo_passo(), "(teglia|tiella)")
	_teglia = not _ferro and verso_che == &"pentola" and Cibo.dice(testo_passo() + " " + ricetta_nome, "(teglia|tiella)")
	_solidi = modo == &"pour" and verso_che == &"pentola" and _pronto.is_empty() \
		and (metto or not Cibo.dice(testo_passo(), LIQUIDI + "|\\bungi|salamoia|sbatt")) and not Cibo.quali(testo_passo(), DENTRO).is_empty()
	var impasto := verso_che in [&"stampo", &"cassetta"] and not _acqua and not ha_parola(["olio", "vino", "latte", "sugo", "salsa", "liquore"])
	if impasto:
		colore = Color("e8bd6c")
	var polvere := Color("fbf7ec")
	if ha_parola(["zucchero", "sale"]):
		polvere = Color.WHITE
	elif ha_parola(["cannella", "cacao", "pepe"]):
		polvere = Color("7a4526")
	elif ha_parola(["origano", "prezzemolo", "menta", "basilico", "nepitella"]):
		polvere = Color("5c7a2c")
	elif ha_parola(["formaggio", "pecorino", "parmigian", "mandorl"]):
		polvere = Color("eed9a0")
	elif ha_parola(["pangrattato", "mollica"]):
		polvere = Color("c89650")
	Forme.ombra(self, 0.36, 0.36, Vector3(0, -0.008, 0), 0.6)
	_fai_recipiente()
	var prima := get_child_count()
	var sotto := ""  # il colore del sugo che c'è già
	var pomodori := false
	if not _pronto.is_empty():
		_letto = Condito.metti(self, _pronto, _fai_acqua.bind(Color(0.5, 0.74, 0.86), 0.62, true))
		sotto = str(_pronto[2])
	elif modo != &"sprinkle" and verso_che == &"pentola" and str(passo.get("luogo", "")) == "focolare":
		var resta := Condito.ricordo(ricetta_nome, testo_passo())
		if not resta.is_empty():
			Condito.metti(self, resta, Callable())
			sotto = str(resta[2])
			pomodori = (resta[3] as Array).any(func(x: Array) -> bool: return x[0] == &"pomodoro")
	if verso_che == &"pentola" and not _acqua:  # quello che c'è sale col liquido, sennò spariva sotto
		for n: Node in get_children().slice(prima):
			if n is MultiMeshInstance3D:
				_galla.append(n)
	# acqua, brodo o vino bianco su un pomodoro non lo cancellano: resta rosso, un poco più chiaro
	var rosso := sotto != "" and sotto != Condito.ACQUA and Color(sotto).r > 0.45 and Color(sotto).g < 0.35
	if pomodori and not rosso:  # i pomodori a pezzi, cotti, il sugo l'hanno fatto rosso
		sotto = "a8361a"
		rosso = true
	rosso = rosso and verso_che == &"pentola" and colore.g > 0.3
	add_child(_brocca)
	if modo == &"sprinkle" or _solidi:
		var ciotola := [Vector2(0.001, -0.02), Vector2(0.03, -0.018), Vector2(0.046, 0.012), Vector2(0.049, 0.018), Vector2(0.043, 0.017), Vector2(0.028, -0.008), Vector2(0.001, -0.01)]
		Forme.pezzo(_brocca, Forme.tornio(ciotola, 28), Forme.coccio())
	if _solidi:
		_riempi()
	elif modo == &"sprinkle":
		# nella ciotolina un mucchietto granuloso, non un disco liscio
		var mucchietto := Forme.materiale(Color.WHITE, 0.95)
		mucchietto.albedo_texture = Forme.tessitura("polvere" + polvere.to_html(), polvere.darkened(0.2), polvere, Vector2.ONE, 0.3)
		mucchietto.uv1_triplanar = true
		mucchietto.uv1_scale = Vector3.ONE * 12.0
		# solo la cupola: una palla intera bucava il fondo della ciotolina
		var cupola := [Vector2(0.027, -0.005), Vector2(0.025, 0.002), Vector2(0.019, 0.009), Vector2(0.01, 0.013), Vector2(0.0, 0.015)]
		_scorta = Forme.pezzo(_brocca, Forme.grumi(Forme.tornio(cupola, 28), 0.004), mucchietto)
		var confetti := ha_parola(["confettini"])
		_grani_in_ciotola(polvere, confetti)
		# erbe tritate, formaggio e pangrattato restano a briciole; farina, zucchero e spezie si ammucchiano
		var briciole := ha_parola(["origano", "prezzemolo", "menta", "basilico", "nepitella", "formaggio", "pecorino", "parmigian", "mandorl", "pangrattato", "mollica"])
		if briciole:
			_pioggia = Forme.nuvola(self, 40, 0.42, 0.005, polvere, Vector3(0, -1.2, 0), 0.05, 180.0)
			_pioggia.emission_sphere_radius = 0.022
			if confetti:
				_pioggia.color_initial_ramp = _colori_confetti()
		else:
			_polvere = PolvereCheCade.new()
			add_child(_polvere)
			_polvere.prepara(polvere, ha_parola(["zucchero", "sale"]) and not ha_parola(["farin"]), calmo)
		# sul cibo il condimento resta a granelli, un velo; nel recipiente vuoto si ammucchia
		if briciole or not _letto.is_empty():
			_fai_velo(polvere)
		else:
			# la farina fa un mucchio, zucchero e sale uno strato, le spezie appena un velo
			_cumulo = Cumulo.new()
			add_child(_cumulo)
			var bianca := polvere.get_luminance() > 0.8
			_cumulo.prepara(polvere.darkened(0.12) if bianca else polvere, 1.0 if ha_parola(["farin"]) else 0.35)
			_cumulo.position.y = _fondo_polvere - 0.005
			_da_posare = 0.000085 if ha_parola(["farin"]) else (0.000022 if bianca else 0.000009)
			if ha_parola(["pizzico"]):
				_da_posare = 0.000006
	else:
		var brocca := [Vector2(0.001, -0.06), Vector2(0.026, -0.06), Vector2(0.037, -0.057), Vector2(0.046, -0.049), Vector2(0.053, -0.036),
			Vector2(0.056, -0.021), Vector2(0.055, -0.006), Vector2(0.051, 0.009), Vector2(0.044, 0.023), Vector2(0.035, 0.035), Vector2(0.029, 0.044),
			Vector2(0.029, 0.052), Vector2(0.032, 0.061), Vector2(0.036, 0.068), Vector2(0.034, 0.07), Vector2(0.031, 0.067), Vector2(0.022, 0.045),
			Vector2(0.001, 0.03)]
		Forme.pezzo(_brocca, Forme.tornio(brocca, 40), Forme.coccio())
		var ansa := TorusMesh.new()
		ansa.inner_radius = 0.0265
		ansa.outer_radius = 0.044
		ansa.rings = 32
		ansa.ring_segments = 12
		var a := Forme.pezzo(_brocca, ansa, Forme.coccio(), Vector3(0.056, 0.01, 0))
		a.rotation.x = deg_to_rad(90.0)
		var densa := impasto or colore.is_equal_approx(Color("b85204"))  # impasti e marmellata non luccicano
		var liquido := Forme.materiale(colore, 0.6 if densa else 0.08)
		liquido.metallic_specular = 0.3 if densa else 0.8
		_tinta_filo = colore
		if _pronto.is_empty():
			var gia := _ammollo.size()
			_riempi()
			if verso_che == &"pentola" and not _acqua and not _solidi:
				for i in range(gia, _ammollo.size()):
					_galla.append(_ammollo[i])
		if not densa and (modo == &"water" or _dentro != &"" or not _letto.is_empty()):
			liquido.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			liquido.albedo_color.a = 0.42 if _dentro != &"" else 0.66
		var c := CylinderMesh.new()
		c.top_radius = 0.0068
		c.bottom_radius = 0.004
		c.height = 1.0
		c.radial_segments = 14
		c.rings = 20
		c.cap_top = false
		c.cap_bottom = false
		if colore.is_equal_approx(Color("b85204")):
			c.top_radius = 0.012
			c.bottom_radius = 0.01
		_filo = Forme.pezzo(self, c, liquido)
		_filo.visible = false
		var specchio: Mesh = _scatola(Vector3(2.0, 0.002, 1.0)) if verso_che == &"cassetta" else Forme.tornio([Vector2(1.0, 0.0), Vector2(0.7, 0.001), Vector2(0.001, 0.002)], 40)
		_fondo = Forme.pezzo(self, specchio, liquido, Vector3(0, 0.012, 0))
		if colore.is_equal_approx(Color("d6a520")):
			# l'olio si vede attraverso: un filo lucido e sul fondo un velo, non un disco pieno
			liquido.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			liquido.albedo_color.a = 0.82
			var velato := liquido.duplicate() as StandardMaterial3D
			velato.albedo_color = Color(colore.darkened(0.12), 0.55)
			_fondo.material_override = velato
		if verso_che in [&"vaso", &"bottiglia"]:
			var tondo := CylinderMesh.new()
			tondo.top_radius = MISURE[verso_che][1]
			tondo.bottom_radius = MISURE[verso_che][1]
			tondo.height = 1.0
			tondo.radial_segments = 32
			tondo.cap_top = false
			_colonna = Forme.pezzo(self, tondo, liquido)
			_colonna.visible = false
		if verso_che == &"vaso" and Cibo.dice(ricetta_nome, "(marmellata|conserva) di aranc"):
			_filetti = Node3D.new()
			add_child(_filetti)
			var scorza := Forme.materiale(Color("a83a00"), 0.6)
			for k in 46:
				var ang := k * 2.39996
				var f := Forme.pezzo(_filetti, _scatola(Vector3(0.024, 0.0065, 0.006)), scorza,
					Vector3(cos(ang), 0, sin(ang)) * (float(MISURE[verso_che][1]) + 0.003) + Vector3(0, 0.008 + 0.095 * fmod(k * 0.618, 1.0), 0))
				f.rotation = Vector3(0, PI / 2.0 - ang, sin(k * 3.1) * 0.8)
				f.visible = false
			for k in 4:
				var f := Forme.pezzo(self, _scatola(Vector3(0.022, 0.007, 0.006)), scorza)
				f.visible = false
				_colanti.append(f)
		if rosso:
			var misto := Forme.materiale(Color(sotto).lerp(colore, 0.22), 0.12)
			_fondo.material_override = misto
			_specchio = _fai_versato(misto)
		elif _acqua:
			_specchio = _fai_acqua(colore, 0.36 if _dentro != &"" else 0.62, true)
		elif not impasto:  # l'impasto è denso e fermo: resta la sua tinta
			_specchio = _fai_versato(_fondo.material_override as StandardMaterial3D)
		if _specchio:
			_fondo.material_override = _specchio
		_filo.material_override = _fai_getto(colore.lightened(0.1) if _acqua else colore, 0.8 if _acqua else 1.0, _acqua)
		_fondo.visible = false
		_pioggia = Forme.nuvola(self, 12, 0.3, 0.006, colore.lightened(0.2), Vector3(0, -1.6, 0), 0.22, 60.0)
		var cerchio := TorusMesh.new()
		cerchio.inner_radius = 0.86
		cerchio.outer_radius = 1.0
		cerchio.rings = 24
		cerchio.ring_segments = 3
		for i in 2:
			var chiaro := Forme.materiale(Color(colore.lightened(0.45), 0.0), 0.2)
			chiaro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			chiaro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var o := Forme.pezzo(self, cerchio, chiaro)
			o.visible = false
			_onde.append(o)
	if _pioggia:
		_pioggia.emitting = false
	_brocca.position = Vector3(0.1, 0.2, -0.01)
	_mani_al_lavoro(1.0)


## I granelli che restano dove cadono: sale, formaggio a scaglie, erbe tritate, confettini
func _fai_velo(colore: Color) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var grano := SphereMesh.new()
	grano.radius = 0.0022
	grano.height = 0.0022
	grano.radial_segments = 6
	grano.rings = 3
	mm.mesh = grano
	var confettini := ha_parola(["confettini"])
	var col_pepe := ha_parola(["sale"]) and ha_parola(["pepe"])
	mm.use_colors = confettini or col_pepe
	mm.instance_count = 420
	mm.visible_instance_count = 0
	var forma := Vector3.ONE * 0.75
	if confettini:
		forma = Vector3(1.7, 1.4, 1.4)
	elif ha_parola(["formaggio", "pecorino", "parmigian"]):
		forma = Vector3(1.9, 0.6, 0.75)
	elif ha_parola(["origano", "prezzemolo", "menta", "basilico", "nepitella"]):
		forma = Vector3(1.6, 0.45, 1.1)
	elif ha_parola(["granella", "mandorl", "pangrattato", "mollica"]):
		forma = Vector3(1.3, 1.0, 1.1)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in mm.instance_count:
		var giro := Basis(Vector3.UP, r.randf() * TAU).scaled_local(forma * r.randf_range(0.7, 1.3))
		mm.set_instance_transform(i, Transform3D(giro, Vector3.ZERO))
	var mat := Forme.materiale(colore, 0.9)
	if confettini:
		mat.albedo_color = Color.WHITE
		Portata.variopinti(mm, mat)
	elif col_pepe:
		mat.albedo_color = Color.WHITE
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		for i in mm.instance_count:
			mm.set_instance_color(i, Color("3a2416") if i % 3 == 0 else Color.WHITE)
	_granelli = MultiMeshInstance3D.new()
	_granelli.multimesh = mm
	_granelli.material_override = mat
	_granelli.custom_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.15, 0.4))
	add_child(_granelli)
	if confettini and ha_parola(["pinoli"]):
		_fai_frutta_secca()


func _fai_frutta_secca() -> void:
	var seme := SphereMesh.new()
	seme.radius = 0.006
	seme.height = 0.007
	seme.radial_segments = 8
	seme.rings = 4
	_frutta = MultiMesh.new()
	_frutta.transform_format = MultiMesh.TRANSFORM_3D
	_frutta.use_colors = true
	_frutta.mesh = seme
	_frutta.instance_count = 34
	_frutta.visible_instance_count = 0
	for i in _frutta.instance_count:
		var mandorla := i % 2 == 0
		var forma := Vector3(1.9, 0.8, 1.15) if mandorla else Vector3(1.25, 0.7, 0.7)
		_frutta.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.7).scaled_local(forma), Vector3.ZERO))
		_frutta.set_instance_color(i, Color("8a5a2c") if mandorla else Color("f4e2b0"))
	var mat := Forme.materiale(Color.WHITE, 0.7)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var n := MultiMeshInstance3D.new()
	n.multimesh = _frutta
	n.material_override = mat
	n.custom_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.15, 0.4))
	add_child(n)


func _fai_acqua(colore: Color, velo: float, disco: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://cucina/acqua.gdshader")
	m.set_shader_parameter(&"colore", Color(colore, velo))
	m.set_shader_parameter(&"disco", 1.0 if disco else 0.0)
	m.set_shader_parameter(&"mosso", 0.0 if calmo else 1.0)
	return m


## Quello che si raccoglie, con la tinta e la trasparenza già scelte per il passo
func _fai_versato(come: StandardMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://cucina/versato.gdshader")
	m.set_shader_parameter(&"colore", Color(come.albedo_color, come.albedo_color.a if come.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 1.0))
	m.set_shader_parameter(&"polpa", 1.0 if ha_parola(["salsa", "passata", "pomodor", "sugo", "pelati", "uova"]) else 0.0)
	m.set_shader_parameter(&"mosso", 0.0 if calmo else 1.0)
	return m


func _fai_getto(colore: Color, velo: float, acqua: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://cucina/getto.gdshader")
	m.set_shader_parameter(&"colore", Color(colore, velo))
	m.set_shader_parameter(&"chiaro", 1.0 if acqua else 0.0)
	m.set_shader_parameter(&"mosso", 0.0 if calmo else 1.0)
	return m


## Lo dicono le parole del passo: vasi e bottiglie, stampo, pentola (tutto quello che si versa al focolare), se no la terrina
static func dove_finisce(testo: String, luogo: String) -> StringName:
	if Cibo.dice(testo, "(bottiglie in (una |la )?(caldaia|pentola)|vasett\\w+ in canovacc)"):
		return &"pentola"
	if Cibo.dice(testo, "(invasa|vas[oi]\\b|vasett|capasa|bicchiere in cui)"):
		return &"vaso"
	if Cibo.dice(testo, "(imbottigli|bottigli|fiasco)"):
		return &"bottiglia"
	if Cibo.dice(testo, "(plum[- ]?cake|a cassetta)") and Cibo.dice(testo, "stampo"):
		return &"cassetta"
	if Cibo.dice(testo, "(stampo|sorbettiera)"):
		return &"stampo"
	if luogo == "focolare" or Cibo.dice(testo, "(pentola|pignata|casseruola|coccio|tegame|padella|teglia|dal bordo)"):
		return &"pentola"
	return &"ciotola"


func _fai_recipiente() -> void:
	if ha_parola(["forchetta"]):  # «bucali con la forchetta»: è lì accanto
		var ferro := Forme.materiale(Color("b9b4aa"), 0.35, 0.8)
		var posto := Vector3(R * 1.42, 0.004, 0.03)
		Forme.pezzo(self, _scatola(Vector3(0.011, 0.006, 0.1)), Forme.legno(false), posto + Vector3(0, 0, 0.045))
		Forme.pezzo(self, _scatola(Vector3(0.024, 0.004, 0.018)), ferro, posto + Vector3(0, 0, -0.012))
		for k in 4:
			Forme.pezzo(self, _scatola(Vector3(0.0035, 0.003, 0.04)), ferro, posto + Vector3((k - 1.5) * 0.0068, 0, -0.038))
	var vetro := ShaderMaterial.new()
	vetro.shader = preload("res://cucina/vetro.gdshader")
	vetro.render_priority = 1  # davanti al liquido che contiene
	var orlo := TorusMesh.new()
	orlo.rings = 48
	orlo.ring_segments = 6
	match verso_che:
		&"spianatoia":
			pass  # il piano è il tavolo
		&"pentola" when _ferro:
			(load("res://cucina/gesti/friggi.gd") as GDScript).call(&"ferro_di_padella", self, R * 1.02)
		&"pentola":
			var coccio := Forme.pezzo(self, Forme.tornio(Mescola.tegame(R * (1.2 if _teglia else 1.04)), 48), Forme.coccio())
			if _teglia:
				coccio.scale.y = 0.42
			for lato: float in ([] if _teglia else [-1.0, 1.0]):
				orlo.inner_radius = 0.02
				orlo.outer_radius = 0.034
				Forme.pezzo(self, orlo, Forme.coccio(), Vector3(lato * R * 1.2, 0.085, 0))
			if ha_parola(["bottiglie", "vasetti in canovacci"]):
				_bottiglie(vetro, ha_parola(["vasetti"]))
		&"cassetta":
			# stampo da plum cake: fondo, quattro sponde svasate e la carta forno che sporge
			var latta := Forme.materiale(Color("8f8a82"), 0.32, 0.7)
			var carta := Forme.materiale(Color("e9ddc2"), 0.85)
			Forme.pezzo(self, _scatola(Vector3(0.24, 0.008, 0.116)), latta, Vector3(0, -0.004, 0))
			for lato: float in [-1.0, 1.0]:
				var lunga := Forme.pezzo(self, _scatola(Vector3(0.252, 0.072, 0.007)), latta, Vector3(0, 0.03, lato * 0.063))
				lunga.rotation.x = lato * 0.16
				var corta := Forme.pezzo(self, _scatola(Vector3(0.007, 0.072, 0.13)), latta, Vector3(lato * 0.127, 0.03, 0))
				corta.rotation.z = -lato * 0.16
				var lembo := Forme.pezzo(self, _scatola(Vector3(0.23, 0.014, 0.004)), carta, Vector3(0, 0.069, lato * 0.066))
				lembo.rotation.x = lato * 0.3
		&"stampo":
			Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 0.92, -0.008), Vector2(R * 1.1, 0.058), Vector2(R * 1.04, 0.06), Vector2(R * 0.91, 0.008), Vector2(0.001, 0.008)], 24),
				Forme.materiale(Color("9a958c"), 0.3, 0.7))
		&"vaso", &"bottiglia":
			var sagoma := [Vector2(0.001, -0.006), Vector2(0.06, -0.006), Vector2(0.066, 0.006), Vector2(0.066, 0.11), Vector2(0.054, 0.122), Vector2(0.054, 0.136)]
			if verso_che == &"bottiglia":
				sagoma = [Vector2(0.001, -0.006), Vector2(0.036, -0.006), Vector2(0.041, 0.006), Vector2(0.041, 0.11), Vector2(0.016, 0.145), Vector2(0.015, 0.19)]
			Forme.pezzo(self, Forme.tornio(sagoma, 36), vetro)
			var cima: Vector2 = sagoma[-1]
			orlo.inner_radius = cima.x - 0.001
			orlo.outer_radius = cima.x + 0.007
			Forme.pezzo(self, orlo, Forme.materiale(Color("8fb5ab"), 0.08), Vector3(0, cima.y, 0))
		&"piatto":
			var base := Node3D.new()
			base.scale = Vector3.ONE * Condito.PIATTO
			add_child(base)
			Portata.stoviglia(base, &"piatto", false)
		_:
			var sagoma := [Vector2(0.001, -0.006), Vector2(R * 0.55, -0.005), Vector2(R * 0.9, 0.025), Vector2(R * 1.08, 0.07), Vector2(R * 1.1, 0.078),
				Vector2(R * 1.02, 0.076), Vector2(R * 0.84, 0.032), Vector2(R * 0.5, 0.01), Vector2(0.001, 0.009)]
			# per le polveri e sulla farina la terrina è di coccio: il chiaro ci si legge bene
			Forme.pezzo(self, Forme.tornio(sagoma, 44), Forme.coccio() if modo == &"sprinkle" or ha_parola(["farin"]) else Forme.smalto())
			orlo.inner_radius = R * 1.065
			orlo.outer_radius = R * 1.115
			Forme.pezzo(self, orlo, Forme.materiale(Color("2f5d8c"), 0.25), Vector3(0, 0.075, 0))


## Il bagnomaria: le bottiglie (o i vasetti) pieni in piedi nella caldaia, col tappo
func _bottiglie(vetro: ShaderMaterial, vasetti: bool = false) -> void:
	var sagoma := [Vector2(0.001, 0.0), Vector2(0.028, 0.0), Vector2(0.032, 0.008), Vector2(0.032, 0.085), Vector2(0.013, 0.112), Vector2(0.012, 0.15)]
	if vasetti:  # bassi e larghi di bocca
		sagoma = [Vector2(0.001, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.008), Vector2(0.034, 0.072), Vector2(0.029, 0.082), Vector2(0.029, 0.09)]
	var salsa := Forme.materiale(Color("9e2a12"), 0.35)
	var sughero := Forme.materiale(Color("b98c55"), 0.9)
	var pieno := CylinderMesh.new()
	pieno.top_radius = 0.028
	pieno.bottom_radius = 0.028
	pieno.height = 0.08
	var tappo := CylinderMesh.new()
	tappo.top_radius = 0.031 if vasetti else 0.012
	tappo.bottom_radius = 0.031 if vasetti else 0.011
	tappo.height = 0.01 if vasetti else 0.018
	if vasetti:
		sughero = Forme.materiale(Color("c9a44a"), 0.3, 0.7)  # la capsula di latta
	for k in 4:
		var dove := Vector3(cos(TAU * k / 4.0 + 0.5), 0, sin(TAU * k / 4.0 + 0.5)) * R * 0.55 + Vector3(0, 0.012, 0)
		Forme.pezzo(self, Forme.tornio(sagoma, 24), vetro, dove).add_to_group(&"bottiglie_a_bagno")
		Forme.pezzo(self, pieno, salsa, dove + Vector3(0, 0.045, 0))
		Forme.pezzo(self, tappo, sughero, dove + Vector3(0, 0.094 if vasetti else 0.156, 0))


## Sopra il mucchietto della ciotolina i granelli si vedono uno a uno (senza, pareva una pallina); con i confettini
## sono loro, insieme a mandorle e pinoli
func _grani_in_ciotola(colore: Color, confetti: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var grano := SphereMesh.new()
	grano.radius = 0.0046 if confetti else 0.0024
	grano.height = grano.radius * 1.6
	grano.radial_segments = 6
	grano.rings = 3
	mm.mesh = grano
	mm.instance_count = 48 if confetti else 110
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var tinte: Array = Portata.CONFETTINI + [Color("c99a5b"), Color("f3e3b8"), Color("e8d3a8")]
	for i in mm.instance_count:
		var d := 0.027 * sqrt((i + 0.5) / mm.instance_count)
		var a := i * 2.39996
		var su := 0.015 * (1.0 - pow(d / 0.028, 2.0)) - 0.001
		var giro := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.7, 0.7))
		var forma := Vector3(1.4, 0.8, 1.0) if confetti and i % 8 >= 5 else Vector3.ONE  # le mandorle sono lunghe
		mm.set_instance_transform(i, Transform3D(giro.scaled_local(forma * r.randf_range(0.7, 1.3)), Vector3(cos(a) * d, su, sin(a) * d)))
		var c: Color = tinte[i % tinte.size()] if confetti else colore.darkened(r.randf_range(0.0, 0.22))
		mm.set_instance_color(i, c)
	var mat := Forme.materiale(Color.WHITE, 0.8)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	_scorta.add_child(n)


func _colori_confetti() -> Gradient:
	var g := Gradient.new()
	var tinte: Array = Portata.CONFETTINI + [Color("c99a5b")]
	var posti := PackedFloat32Array()
	for i in tinte.size():
		posti.append(float(i) / tinte.size())
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = posti
	g.colors = PackedColorArray(tinte)
	return g


## La destra regge la brocca per il manico (o la ciotolina per l'orlo) e la segue mentre si inclina
func _mani_al_lavoro(delta: float) -> void:
	var t := _brocca.transform
	var china := _brocca.rotation.z
	if modo == &"sprinkle" or _solidi:
		porta_mano(1, &"pizzico", &"pizzico", t * Vector3(0.046, 0.016, 0.004), ManiNonna.base_mano(1, 62.0, 14.0, -24.0 + rad_to_deg(china) * 0.3), delta, 24.0)
		return
	# il polso piega la metà di quanto piega la brocca, e il braccio arriva da chi versa
	impugna(1, t * Vector3(0.0915, 0.012, 0.0), Basis(Vector3.BACK, china * 0.5) * Vector3.UP, Vector3(-0.6, -0.4, -0.75), delta, 26.0)


## Il mucchio nella terrina: bianco, opaco e granuloso, con le briciole attorno e la conca dove arriva il liquido
func _mucchio_di_farina() -> void:
	var sagoma: Array = []
	for i in 21:  # fitta, perché la conca abbia una forma
		var u := i / 20.0
		sagoma.append(Vector2(lerpf(0.056, 0.0005, u), 0.04 * smoothstep(0.0, 1.0, u * (1.25 - 0.25 * u))))
	var bianca := Forme.farina()
	var mucchio := ShaderMaterial.new()
	mucchio.shader = load("res://cucina/farina_bagnata.gdshader")
	mucchio.set_shader_parameter(&"grana", bianca.albedo_texture)
	_farina = Forme.pezzo(self, Forme.grumi(Forme.tornio(sagoma, 40), 0.009), mucchio, Vector3(0, 0.009, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var briciola := SphereMesh.new()
	briciola.radius = 0.0026
	briciola.height = 0.0036
	briciola.radial_segments = 5
	briciola.rings = 2
	mm.mesh = briciola
	mm.instance_count = 80
	var r := RandomNumberGenerator.new()
	r.seed = 23
	for i in 80:
		var a := r.randf() * TAU
		var d := r.randf_range(0.046, 0.066)
		var p := Vector3(cos(a) * d, 0.011, sin(a) * d)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r.randf_range(0.5, 1.4)), p))
	var briciole := MultiMeshInstance3D.new()
	briciole.multimesh = mm
	briciole.material_override = bianca
	briciole.visible = not Preferenze.leggera()  # in leggera basta il mucchio: un disegno in meno
	add_child(briciole)


## La farina beve: al centro si apre la conca e il bagnato si allarga
func _bagna_farina() -> void:
	(_farina.material_override as ShaderMaterial).set_shader_parameter(&"umido", fatto)


## Che cosa si sta bagnando: lo dice il passo («metti le fave in ammollo») o la ricetta («scolale»)
func _riempi() -> void:
	const BAGNA := ["acqua", "ammollo", "bagno", "scola", "sciacqu", "coccio", "pentola", "lava"]
	# nella pentola e nel vaso si mette quello che il passo nomina; se nomina solo odori («scolale, con l'alloro»)
	# il grosso lo dice la ricetta, come per l'ammollo
	if verso_che in [&"pentola", &"vaso"]:
		var grosso := Cibo.quali(testo_passo(), DENTRO).filter(func(n: StringName) -> bool: return not n in [&"aglio", &"alloro", &"sedano"])
		if not grosso.is_empty() or _di_carne() or _di_mare() != &"" or not ha_parola(BAGNA):
			_gia_dentro()
			return
	# quello che si lava o si mette a strati si vede tutto nella terrina
	var nel_passo := Cibo.quali(testo_passo(), DENTRO)
	if not nel_passo.is_empty() and Cibo.dice(testo_passo(), "(lava|sciacqu|strato)"):
		_dentro = nel_passo[0]
		_gia_dentro()
		return
	if verso_che == &"ciotola" and ha_parola(["farin"]):  # la farina c'è già: ci si versa sopra
		_mucchio_di_farina()
	if not ha_parola(BAGNA):
		return
	const BAGNABILI := [&"frisa", &"uovo", &"arancia", &"lievito", &"fave", &"ceci", &"grano", &"carciofo", &"cicoria"]
	var nominati := Cibo.quali(testo_passo(), BAGNABILI)
	_dentro = nominati[0] if not nominati.is_empty() else cibo(BAGNABILI)
	if _dentro == &"":
		return
	var quanti: int = {&"frisa": 1, &"uovo": 5, &"arancia": 4, &"lievito": 9, &"fave": 46, &"ceci": 80, &"grano": 130, &"carciofo": 13, &"cicoria": 9}[_dentro]
	var n := Cibo.mucchio(self, &"spicchio_cotto" if _dentro == &"carciofo" else _dentro, quanti)
	_ammollo.append(n)
	if _dentro == &"frisa":
		n.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.78), Vector3(0, 0.022, 0)))
	elif _dentro == &"carciofo":  # crudi: più verdi dello spicchio cotto
		Cibo.spargi(n, R * 0.66, 0.02, 0.01, 1.1)
		for i in quanti:
			n.multimesh.set_instance_color(i, Color(0.85, 1.08, 0.9))
	elif _dentro == &"cicoria":
		Cibo.spargi(n, R * 0.45, 0.016, 0.01, 0.62)
	elif _dentro in [&"uovo", &"arancia"]:  # pochi e grossi: in cerchio, senza compenetrarsi
		var giro := 0.052 if _dentro == &"uovo" else 0.044
		for i in quanti:
			var a := TAU * i / quanti + 0.5
			n.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a * 2.3), Vector3(cos(a) * giro, 0.032 if _dentro == &"arancia" else 0.022, sin(a) * giro)))
	else:
		Cibo.spargi(n, R * 0.7, 0.014, 0.008)
	# nel coccio insieme ai legumi ci va quello che il passo nomina
	if _dentro in [&"ceci", &"fave"]:
		var k := 0
		for altro in Cibo.quali(testo_passo(), [&"aglio", &"pomodoro", &"sedano", &"alloro"]):
			var m := Cibo.mucchio(self, altro, 2 if altro != &"alloro" else 1)
			for i in m.multimesh.instance_count:
				k += 1
				var a := k * 2.2
				m.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.055, 0.034, sin(a) * 0.05)))


static func _scatola(misure: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = misure
	return b


func _di_carne() -> bool:
	return verso_che == &"pentola" and Cibo.dice(ricetta_nome, Cibo.PAROLE[&"carne"])


## Il pesce della ricetta («zuppa di pesce»): è in pentola anche quando il passo non lo nomina
func _di_mare() -> StringName:
	var q := Cibo.quali(ricetta_nome, Cibo.PESCI)
	# facendo gli strati il pesce della ricetta arriva solo quando il passo lo nomina
	# nel tegame appena messo al fuoco con l'olio il pesce non c'è ancora
	return q[0] if verso_che == &"pentola" and not q.is_empty() and not ha_parola(["strato", "al fuoco un tegame", "pelati"]) else &""


## Nella pentola e nel vaso c'è già quello che il passo nomina («sulla carne», «nel coccio con le cipolle»)
func _gia_dentro() -> void:
	var k := 0
	var nomi := Cibo.quali(testo_passo(), DENTRO)
	if Cibo.dice(testo_passo(), "(sugo|salsa|conserva|concentrato) di pomodoro") and not ha_parola(["pomodori"]):
		nomi.erase(&"pomodoro")  # è salsa: niente pomodori interi
	# «scolali», «metti tutto»: il grosso lo dice la ricetta (i ceci, le fave, il polpo)
	if Cibo.dice(testo_passo(), "(^scola(li|le|teli|tele)?\\b|metti tutto)"):
		var primo := Cibo.primo([ricetta_nome, ingredienti], DENTRO)
		if primo != &"" and not primo in nomi:
			nomi.push_front(primo)
	if _di_carne() and not &"carne" in nomi:
		nomi.push_front(&"carne")
	var mare := _di_mare()
	if mare != &"" and not nomi.any(func(n: StringName) -> bool: return n in Cibo.PESCI):
		nomi.push_front(mare)
	var legumi := not nomi.is_empty() and nomi[0] in [&"ceci", &"fave"]
	for nome: StringName in nomi.slice(0, 5 if legumi else 3):
		var quanti: int = {&"carota": 7, &"cipolla": 6, &"carne": 5, &"uovo": 3, &"arancia": 2, &"fave": 30, &"ceci": 80, &"grano": 60, &"aglio": 3, &"alloro": 2, &"pesce": 4, &"triglia": 3, &"baccala": 5, &"polpo": 5, &"orecchietta": 26, &"sedano": 3}.get(nome, 8)
		if verso_che == &"vaso":
			quanti = mini(quanti, 5)
		var n := Cibo.mucchio(self, nome, quanti)
		_ammollo.append(n)
		if nome == &"carne" and Cibo.dice(ricetta_nome, "poll"):  # il pollo è più chiaro e dorato
			for i in quanti:
				n.multimesh.set_instance_color(i, Color(1.5, 1.3, 0.9))
		if nome == &"carne" and ha_parola(["quasi nera"]):  # già rosolata a fondo
			for i in quanti:
				n.multimesh.set_instance_color(i, Color(0.45, 0.25, 0.15))
		for i in quanti:
			k += 1
			var r: float = {&"vaso": 0.038, &"ciotola": 0.052}.get(verso_che, 0.08) * sqrt(fmod(k * 0.618, 1.0))
			var a := k * 2.39996
			var su := 0.018 + 0.007 * (k % 3) + (0.02 * (i % 4) if verso_che == &"vaso" else 0.0)
			if nome in [&"ceci", &"fave", &"grano"] and verso_che != &"vaso":  # tanti e piccoli: a girasole, non in file
				r = 0.084 * sqrt((i + 0.5) / quanti)
				a = i * 2.39996
			elif legumi:
				r = 0.03 + 0.04 * fmod(k * 0.414, 1.0)
				su = 0.038 + 0.004 * (k % 3)
			var posto := Transform3D(Basis(Vector3.UP, a * 1.7).scaled_local(Vector3.ONE * (0.7 if nome in [&"cicoria", &"arancia", &"sedano"] else (1.5 if nome == &"triglia" else 1.0))), Vector3(cos(a) * r, su, sin(a) * r))
			if _solidi:  # ancora nella ciotola: fuori vista finché non cade
				_cade.append([n.multimesh, i, posto, -1.0, Vector3.ZERO])
				posto.origin.y = -5.0
			n.multimesh.set_instance_transform(i, posto)


func guida(t: float) -> Vector3:
	return Vector3(cos(t * 1.8) * 0.045, piano, sin(t * 2.6) * 0.04)


## Spargendo la mano fa un giro largo sopra la terrina; versando sta ferma e preme
func accenno(_t: float) -> Vector3:
	if modo != &"sprinkle":
		return guida(0.0)
	return Vector3(cos(_t * 4.6) * 0.07, piano, sin(_t * 4.6) * 0.055)


func _process(delta: float) -> void:
	var misure: Array = MISURE[verso_che if modo != &"sprinkle" else &"ciotola"]
	if _teglia:
		misure = [0.1, 0.125, 0.012, R * 0.5, 0.0]
	elif _ferro:
		misure = [0.096, 0.112, 0.01, R * 0.5, 0.025]
	_dove = _dove.lerp(Vector3(dito.x, 0, dito.z).limit_length(misure[3]), 1.0 - exp(-delta * 9.0))
	_china = move_toward(_china, 1.0 if premuto and fatto < 1.0 else 0.0, delta * 3.5)
	var spruzzo := modo != &"sprinkle" and not _solidi
	# il beccuccio (a sinistra della brocca) sta sopra il punto scelto
	# in attesa sta più sopra la pentola, sennò sul telefono il manico e la mano uscivano dallo schermo
	var meta := _dove + Vector3(lerpf(0.04, 0.075, _china) if spruzzo else 0.035, (0.19 + float(misure[4])) if spruzzo else 0.16, 0)
	if fatto >= 1.0:  # finito: la mano si raddrizza e porta via la brocca, non restano a mezz'aria
		_via += delta
		if _via > 0.35:
			meta = Vector3(2.2, 0.7, 0.04)  # ben oltre il bordo anche sugli schermi larghi
	_brocca.position = _brocca.position.lerp(meta, 1.0 - exp(-delta * (6.0 if _via > 0.35 else 10.0)))
	_brocca.rotation.z = _china * deg_to_rad(68.0 if spruzzo else 62.0)
	if not spruzzo and premuto and not calmo:
		_brocca.rotation.z += sin(Time.get_ticks_msec() * 0.03) * 0.1
	_mani_al_lavoro(delta)
	var cola := _china > 0.75
	var bocca := _brocca.transform * (Vector3(-0.028, 0.062, 0) if spruzzo else Vector3(-0.045, 0.016, 0))
	var livello := 0.012 + fatto * float(misure[2])
	if _pioggia:
		_pioggia.emitting = cola and not calmo
		_pioggia.position = bocca if not spruzzo else Vector3(bocca.x, livello + 0.004, bocca.z)
	if _filo:
		_filo.visible = cola
		var lungo := maxf(0.01, bocca.y - livello)
		_filo.position = Vector3(bocca.x, livello + lungo / 2.0, bocca.z)
		_filo.scale = Vector3(1.0 + sin(Time.get_ticks_msec() * 0.04) * 0.12, lungo, 1.0)
		_fondo.visible = fatto > 0.01
		_fondo.position.y = livello
		for n in _galla:
			n.position.y = maxf(0.0, livello - (0.013 if _ferro else 0.03)) if _fondo.visible else 0.0
		if _filetti:
			for f: Node3D in _filetti.get_children():
				f.visible = f.position.y < livello
		for k in _colanti.size():
			var u := fmod(Time.get_ticks_msec() * 0.0012 + k * 0.25, 1.0)
			_colanti[k].visible = cola
			_colanti[k].position = Vector3(bocca.x + sin(k * 2.4) * 0.006, lerpf(bocca.y, livello, u), bocca.z + cos(k * 2.4) * 0.006)
			_colanti[k].rotation = Vector3(0, k * 1.9, 1.2 + 0.5 * sin(k * 3.0))
		if _colonna:
			_colonna.visible = _fondo.visible
			_colonna.position.y = livello / 2.0
			_colonna.scale.y = livello
		if _dentro == &"lievito":
			# il lievito si scioglie nell'acqua tiepida
			var mm := _ammollo[0].multimesh
			for i in mm.instance_count:
				var p := mm.get_instance_transform(i)
				mm.set_instance_transform(i, Transform3D(p.basis.orthonormalized().scaled(Vector3.ONE * maxf(0.001, 1.0 - fatto)), p.origin))
		# il raggio segue la parete della terrina
		var k := clampf(fatto * 1.4, 0.0, 1.0)
		var largo := lerpf(misure[0], misure[1], k) * clampf(fatto * 8.0, 0.2, 1.0)
		_fondo.scale = Vector3(largo, 1.0, 0.1 + 0.012 * k if verso_che == &"cassetta" else largo)
		if _specchio:
			var nel_disco := Vector2(bocca.x, bocca.z) / maxf(0.001, largo)
			_specchio.set_shader_parameter(&"dove", nel_disco.limit_length(0.9))
			_specchio.set_shader_parameter(&"forza", 1.0 if cola else maxf(0.0, _china - 0.2))
	_increspa(delta, cola and not calmo, Vector3(bocca.x, livello + 0.003, bocca.z))
	if _farina:
		_bagna_farina()
	continuo(&"versa", 0.8 if cola and spruzzo else 0.0)
	continuo(&"spargi", 0.85 if cola and not spruzzo else 0.0)
	if _polvere:
		var sotto := _fondo_polvere if _letto.is_empty() else Condito.altezza(_letto, Vector2(bocca.x, bocca.z))
		_polvere.scende(bocca, sotto, cola, delta)
	if _solidi:
		_cadi(delta, bocca, cola or fatto >= 1.0)
	if not cola:
		return
	avanza(delta / 9.0)
	vibra_piano()
	if spruzzo:
		_spruzza(Vector3(bocca.x, livello + 0.004, bocca.z))
		return
	if _solidi:
		return
	_scorta.scale = Vector3(1.0 - 0.3 * fatto, 1.0 - 0.7 * fatto, 1.0 - 0.3 * fatto)
	if _cumulo:
		# la farina fa un monte solo: sparsa dove passa la mano veniva un cuscino squadrato
		_cumulo.cade(Vector2(bocca.x, bocca.z) * (0.55 if ha_parola(["farin"]) else 1.0), _da_posare * delta / 9.0, R * 0.5)
	else:
		var mm := _granelli.multimesh
		var voluti := int(fatto * mm.instance_count)
		for i in range(maxi(0, mm.visible_instance_count), voluti):
			var a := randf() * TAU
			var d := sqrt(randf()) * 0.032
			var qui := Vector2(bocca.x + cos(a) * d, bocca.z + sin(a) * d).limit_length(R * (0.58 if _letto.is_empty() else 0.72))
			var su := 0.0135 + randf() * 0.003 if _letto.is_empty() else Condito.altezza(_letto, qui) + randf() * 0.0012
			var t := mm.get_instance_transform(i)
			t.origin = Vector3(qui.x, su, qui.y)
			mm.set_instance_transform(i, t)
		mm.visible_instance_count = maxi(0, voluti)
		if _frutta:
			var quante := int(fatto * _frutta.instance_count)
			for i in range(maxi(0, _frutta.visible_instance_count), quante):
				var qui := Vector2(bocca.x, bocca.z) + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 0.04
				qui = qui.limit_length(R * 0.55)
				var t := _frutta.get_instance_transform(i)
				t.origin = Vector3(qui.x, (0.022 if _letto.is_empty() else Condito.altezza(_letto, qui) + 0.005), qui.y)
				_frutta.set_instance_transform(i, t)
			_frutta.visible_instance_count = maxi(0, quante)


## I pezzi lasciano la ciotola uno dopo l'altro, nell'ordine del passo («le seppie, poi le cozze»)
func _cadi(delta: float, bocca: Vector3, escono: bool) -> void:
	var voluti := int(ceil(fatto * 1.15 * _cade.size()))
	for k in _cade.size():
		var c: Array = _cade[k]
		if c[3] < 0.0:
			if not escono or k >= voluti:
				continue
			c[3] = 0.0
			c[4] = bocca
		elif c[3] >= 1.0:
			continue
		c[3] = minf(1.0, c[3] + delta * 3.0)
		var posto: Transform3D = c[2]
		var u: float = c[3]
		(c[0] as MultiMesh).set_instance_transform(c[1], Transform3D(posto.basis, (c[4] as Vector3).lerp(posto.origin, u * u)))


## Due cerchi che si allargano e svaniscono uno dopo l'altro dove arriva il liquido
func _increspa(delta: float, si: bool, p: Vector3) -> void:
	_t_onda += delta
	for i in _onde.size():
		var o := _onde[i]
		o.visible = si
		if si:
			var u := fmod(_t_onda * 1.7 + i * 0.5, 1.0)
			o.position = p
			o.scale = Vector3.ONE * (0.008 + u * 0.032)
			(o.material_override as StandardMaterial3D).albedo_color.a = (1.0 - u) * 0.6


var _ronzio := 0
var _schizzo := 0


func _spruzza(p: Vector3) -> void:
	if Effetti.attivo and Time.get_ticks_msec() - _schizzo > 350:
		_schizzo = Time.get_ticks_msec()
		Effetti.attivo.schizzo(to_global(p), _tinta_filo, 0.25, to_global(p).y - 0.004)


func _exit_tree() -> void:
	continuo(&"versa", 0.0)
	continuo(&"spargi", 0.0)


func vibra_piano() -> void:
	if Time.get_ticks_msec() - _ronzio > 500:
		_ronzio = Time.get_ticks_msec()
		vibra(6)
