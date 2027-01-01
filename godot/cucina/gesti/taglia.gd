extends GestoMani
## Tagliare: il coltello segue il dito; a ogni passata sull'ortaggio si stacca una fetta che cade di lato.
## Che cosa si taglia lo dicono le parole del passo (taglio_scelta.gd); com'è fatto, taglio_forme.gd.

const Scelta := preload("res://cucina/taglio_scelta.gd")
const Cose := preload("res://cucina/taglio_forme.gd")
const FETTE := Cose.FETTE

var quale: StringName = &"ortaggio"
var _forma := 0
var _fette: Array[MeshInstance3D] = []
var _coltello := Node3D.new()
var _lunetta := false  ## il passo vuole la mezzaluna: due pomoli, una mano per parte
var _grattugia := false  ## «grattugiala»: la grattugia al posto del coltello, e sotto cresce il grattato
var _tocchetti := false  ## «a tocchetti»: la fetta staccata si fa a dadi
var _succo: CPUParticles3D
var _ombra: MeshInstance3D
var _lato := 0.0  ## da che parte del filo stava il dito
var _colpo := 0.0
var _lungo := 0.18
var _alto := 0.09  ## quanto è alto sul tagliere
var _fondo := 0.045  ## mezza misura da davanti a dietro
var _tagliate := 0
var _insieme: MeshInstance3D  ## i pezzi fermi, uniti in un disegno solo
var _ferme: Array[MeshInstance3D] = []


static func scegli(testo: String) -> StringName:
	return Scelta.scegli(testo)


## «tagliale per il lungo»: di che cosa lo dice la ricetta
static func di_che_cosa(testo: String, nome: String, ingredienti_ricetta: String) -> StringName:
	return Scelta.di_che_cosa(testo, nome, ingredienti_ricetta)


## Le fette in anticipo (vedi scalda.gd)
static func scalda(nome: StringName) -> bool:
	return Cose.scalda(nome)


func prepara() -> void:
	istruzione = "Taglia: coltello avanti e indietro"
	alto = 0.135
	elevazione = 55.0
	piano = 0.04
	quale = di_che_cosa(testo_passo(), ricetta_nome, ingredienti)
	if quale == &"spinaci" and ha_parola(["mezzaluna"]):  # lessi e strizzati: un mucchio di verde da tritare
		quale = &"prezzemolo"
	var stecca := Cibo.dice(testo_passo(), "stecca la carne")  # sul tagliere c'è la carne, con le acciughe accanto
	if stecca:
		quale = &"carne"
	_forma = Cose.forma(quale)
	_lungo = Cose.lungo(quale)
	_alto = Cose.alto(quale)
	_fondo = Cose.fondo(quale)
	var intero := _forma in [Cose.TONDA, Cose.LUNGA]
	_grattugia = intero and Cibo.dice(testo_passo(), "grattug")
	_tocchetti = intero and Cibo.dice(testo_passo(), "(tocchett|a pezzett|a dadi|dadi\\b|cubett)")
	if _grattugia:
		istruzione = "Grattugia: avanti e indietro"
	if _forma == Cose.MUCCHIO:
		istruzione = ("Spezza" if quale == &"biscotti_secchi" else "Trita") + ": coltello avanti e indietro"
		_lunetta = Cibo.dice(testo_passo(), "(lunetta|mezzaluna)")
		if _lunetta:
			istruzione = "Trita con la lunetta: avanti e indietro"
	elif _forma == Cose.RICCI:
		istruzione = "Apri %s: coltello avanti e indietro" % ("le cozze" if quale == &"cozze" else "i ricci")
		if quale == &"frisa":
			istruzione = "Taglia le friselle a metà: coltello avanti e indietro"
	# la vista sta su quello che succede: la cosa intera e le fette che si coricano alla sua destra
	var da := -_lungo / 2.0 - 0.02
	var a := 0.2
	if intero:  # le fette coricate sporgono di quasi tutto il loro raggio oltre il punto in cui posano
		a = maxf(a, minf(_lungo / 2.0 + 0.022 + 0.12, 0.19) + _fondo)
	centro = Vector3((da + a) / 2.0, 0.035, 0.0)
	raggio = (a - da) / 2.0 + 0.032
	var largo_tagliere := maxf(0.3, _fondo * 2.0 + 0.09)
	Forme.pezzo(self, Forme.lastra(0.48, largo_tagliere, 0.035, 0.035, 0.008), Forme.legno(), Vector3(0.02, -0.0175, 0))
	Forme.ombra(self, 0.58, largo_tagliere + 0.1, Vector3(0.02, -0.034, 0))
	_ombra = Forme.ombra(self, _lungo * 1.3, _fondo * 2.6, Vector3(-0.01, 0.001, 0), 0.5)
	var mat := Cose.veste(quale)
	var passo_x := _lungo / FETTE
	if _forma == Cose.RICCI:  # tre ricci: si aprono uno alla volta, da destra
		for k in 3:
			_fette.append(Forme.pezzo(self, Cose.da_aprire(quale, false), mat, Vector3((k - 1) * 0.078, 0, 0.012 if k == 1 else -0.012)))
	else:
		for i in FETTE:
			_fette.append(Forme.pezzo(self, Cose.fetta(quale, i), mat, Vector3(-_lungo / 2.0 + passo_x * (i + 0.5), 0, 0)))
	_ferme = _fette.duplicate()
	_unisci()
	_fai_coltello()
	if quale == &"verza":  # due foglie esterne aperte sul tagliere: senza, il cespo pareva un frutto
		for k in 2:
			var lato := 1.0 if k == 0 else -1.0
			var f := Forme.pezzo(self, Cibo.foglia(0.11, 0.085, Color("3f6e30"), Color("d8e8b0"), 0.16, 3 + k), Cibo.materiale(0.6),
				Vector3(-0.03, 0.004, 0.072 * lato))
			f.rotation.y = (0.35 if k == 0 else PI + 0.45)
	if quale != &"cotognata":
		_fai_dadini()
	if Cibo.dice(testo_passo(), "mozzarell"):
		_fai_mozzarella()
	if stecca:
		_fai_filetti()
	_fai_compagni()
	if quale == &"aglio":  # due spicchi già staccati dietro la testa: così si capisce che cos'è
		for k in 2:
			var spicchio := Forme.pezzo(self, Cibo.maglia(&"aglio"), Cibo.materiale(0.5), Vector3(-0.022 + k * 0.042, 0.01, 0.058 + k * 0.008))
			spicchio.rotation.y = 0.6 + k * 1.9
			spicchio.scale = Vector3.ONE * 1.7
	if quale in [&"pomodoro", &"peperone", &"peperone_giallo", &"melanzana", &"zucchina"]:
		_fai_picciolo()
	# pochi schizzi piccoli della polpa: le briciole del mondo, così da vicino, sembravano coriandoli
	_succo = Forme.nuvola(self, 14, 0.42, 0.0065, Color(str(Cose.COSE[quale][4])), Vector3(0, -1.5, 0), 0.36, 70.0)
	_succo.one_shot = true
	_succo.explosiveness = 1.0


func _fai_coltello() -> void:
	add_child(_coltello)
	if _grattugia:
		_fai_grattugia()
		return
	if _lunetta:
		_fai_lunetta()
		return
	var lama := Forme.pezzo(_coltello, Forme.lastra(0.19, 0.05, 0.0035, 0.018, 0.0012), Forme.acciaio(), Vector3(0, 0.025, -0.015))
	lama.rotation = Vector3(deg_to_rad(90.0), deg_to_rad(90.0), 0)
	Forme.pezzo(_coltello, Forme.lastra(0.026, 0.11, 0.022, 0.011), Forme.legno(false), Vector3(0, 0.035, 0.13))
	_coltello.position = Vector3(_taglio_x(), _sotto_lama(), 0.03)
	# appena inclinato: coricato di più, il piatto della lama finiva accanto alla cosa
	_coltello.rotation.z = -0.14


## La grattugia di latta in piedi contro la cosa, coi denti dalla sua parte
func _fai_grattugia() -> void:
	var latta := Node3D.new()
	latta.position.y = 0.052
	latta.rotation.z = PI / 2.0
	latta.scale = Vector3.ONE * 1.5
	_coltello.add_child(latta)
	for p: Array in (load("res://cucina/forma_forme.gd") as GDScript).call(&"grattugia"):
		Forme.pezzo(latta, p[0], p[1], p[2] if p.size() > 2 else Vector3.ZERO)
	_coltello.position = Vector3(_taglio_x() + _lungo / FETTE + 0.008, 0.0, 0.0)


## La mezzaluna: una lama curva con un pomolo di legno a ciascun capo
func _fai_lunetta() -> void:
	const MEZZA := 0.085
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var filo := func(k: float) -> Vector3: return Vector3(0, 0.004 + 0.056 * k * k, -0.015 + k * MEZZA)
	var dorso := func(k: float) -> Vector3: return Vector3(0, 0.046 + 0.022 * k * k, -0.015 + k * MEZZA)
	for i in 16:
		var a := -1.0 + i / 8.0
		var b := a + 0.125
		var q: Array[Vector3] = [filo.call(a), filo.call(b), dorso.call(b), dorso.call(a)]
		for giro: Array in [[0, 1, 2, 0, 2, 3], [0, 2, 1, 0, 3, 2]]:  # le due facce
			for v: int in giro:
				st.set_normal(Vector3.RIGHT if giro[1] == 1 else Vector3.LEFT)
				st.add_vertex(q[v])
	Forme.pezzo(_coltello, st.commit(), Forme.acciaio())
	var pomolo := Forme.tornio([Vector2(0.001, -0.026), Vector2(0.01, -0.024), Vector2(0.012, 0.0), Vector2(0.015, 0.02), Vector2(0.001, 0.028)], 16)
	for capo: float in [-1.0, 1.0]:
		Forme.pezzo(_coltello, pomolo, Forme.legno(false), Vector3(0, 0.085, -0.015 + capo * MEZZA))
	_coltello.position = Vector3(_taglio_x(), _sotto_lama(), 0.03)
	_coltello.rotation.z = -1.05  # coricata quasi di piatto: da sopra si vede la mezzaluna, non il dorso


## «mozzarella e pomodori»: la mozzarella intera dietro e qualche suo dado già pronto davanti
func _fai_mozzarella() -> void:
	var latte := Color("f4f1e6")
	var bianco := Forme.materiale(latte, 0.45)
	var dove := Vector3(-_lungo / 2.0 + 0.035, 0.031, -_fondo - 0.05)
	Forme.ombra(self, 0.085, 0.075, Vector3(dove.x, 0.001, dove.z), 0.45)
	Forme.pezzo(self, Cibo._palla(Vector3(0.042, 0.032, 0.039), latte.darkened(0.04), Color.WHITE, 0.05, 91, 20), Cibo.materiale(0.4), dove)
	for k in 8:
		var dado := Forme.pezzo(self, Forme.lastra(0.015, 0.015, 0.015, 0.004), bianco,
			Vector3(dove.x + 0.058 + 0.017 * (k % 4) + 0.003 * Cibo.caso(k, 67), 0.0075, dove.z + 0.018 * (k / 4) - 0.008 + 0.003 * Cibo.caso(k, 68)))
		dado.rotation = Vector3(0.25 * (Cibo.caso(k, 72) - 0.5), 1.4 * Cibo.caso(k, 69), 0)
		dado.scale = Vector3(0.8 + 0.4 * Cibo.caso(k, 73), 0.7 + 0.35 * Cibo.caso(k, 74), 0.8 + 0.4 * Cibo.caso(k, 75))


## Due acciughe aperte, dietro la carne
func _fai_filetti() -> void:
	for k in 4:
		var filetto := Forme.pezzo(self, Cose._pezzetto(&"acciughe", false, k % 3), Cibo.materiale(0.45),
			Vector3(-0.06 + k * 0.022, 0.003, -_fondo - 0.055))
		filetto.rotation.y = 0.12 * (k - 1.5)
		filetto.scale = Vector3.ONE * 1.25


## «sedano, carota, patata…»: gli altri ortaggi del passo aspettano dietro quello che si sta tagliando
func _fai_compagni() -> void:
	var nominati := Cibo.quali(testo_passo(), [&"carota", &"sedano", &"patata", &"cipolla"])
	if nominati.size() < 3 or _forma == Cose.MUCCHIO:
		return
	var i := 0
	for nome: StringName in nominati:
		for k in 2:
			var pezzo := Forme.pezzo(self, Cibo.maglia(nome, k), Cibo.materiale(0.55),
				Vector3(-_lungo / 2.0 + 0.01 + i * 0.062 + k * 0.018, 0.016, -_fondo - 0.045 - k * 0.026))
			pezzo.rotation.y = 0.5 + i * 0.8 + k * 1.9
			pezzo.scale = Vector3.ONE * 1.35
		i += 1


## La cotognata e il candito «a dadini», se il passo li nomina insieme a ciò che si taglia: già pronti davanti
func _fai_dadini() -> void:
	if not Cibo.dice(testo_passo(), "dadin"):
		return
	var da := -_lungo / 2.0 + 0.01
	if Cibo.dice(testo_passo(), "cotognata"):
		var cotognata := Forme.materiale(Color("8f3410"), 0.7)
		Forme.pezzo(self, Forme.lastra(0.042, 0.032, 0.02, 0.003), cotognata, Vector3(da, 0.01, _fondo + 0.05)).rotation.y = 0.2
		for k in 7:
			var dado := Forme.pezzo(self, Forme.lastra(0.011, 0.011, 0.011, 0.0015), cotognata,
				Vector3(da + 0.034 + 0.011 * (k % 3) + 0.003 * Cibo.caso(k, 61), 0.0055, _fondo + 0.036 + 0.013 * (k / 3) + 0.003 * Cibo.caso(k, 62)))
			dado.rotation.y = 1.4 * Cibo.caso(k, 63)
	if Cibo.dice(testo_passo(), "candit"):
		for k in 7:
			var candito := Forme.materiale(Color(["d9861a", "7d9a2c", "d9a21c"][k % 3]), 0.45)
			var dado := Forme.pezzo(self, Forme.lastra(0.01, 0.01, 0.01, 0.0015), candito,
				Vector3(da + 0.082 + 0.012 * (k % 3) + 0.003 * Cibo.caso(k, 64), 0.005, _fondo + 0.04 + 0.012 * (k / 3) + 0.003 * Cibo.caso(k, 65)))
			dado.rotation.y = 1.4 * Cibo.caso(k, 66)


## Il picciolo con le sue foglioline, in punta: è quello che fa di una palla rossa un pomodoro
func _fai_picciolo() -> void:
	var ciuffo := Node3D.new()
	ciuffo.position = Vector3(-_lungo / 2.0 + _lungo * 0.09, _alto * 0.81, _fondo * 0.2)
	ciuffo.rotation.z = deg_to_rad(48.0)
	add_child(ciuffo)
	var verde := Forme.materiale(Color("3f6a20"), 0.7)
	verde.cull_mode = BaseMaterial3D.CULL_DISABLED
	var foglia := Cibo.foglia(0.031, 0.0065, Color("2f5416"), Color("5b8a2e"), 0.0, 0)
	for k in 6:  # i sepali stretti a stella, con la punta un poco alzata
		var f := Forme.pezzo(ciuffo, foglia, Cibo.materiale(0.7))
		f.rotation = Vector3(-0.22 - 0.12 * (k % 2), TAU * k / 6.0 + 0.3, 0)
		f.position = f.basis.z * 0.0145
	var gambo := CylinderMesh.new()
	gambo.top_radius = 0.0028
	gambo.bottom_radius = 0.0042
	gambo.height = 0.017
	gambo.radial_segments = 8
	Forme.pezzo(ciuffo, gambo, verde, Vector3(0, 0.008, 0)).rotation.z = 0.25


## La sinistra tiene fermo l'ortaggio con le dita a uncino, la destra impugna il coltello
func _mani_al_lavoro(delta: float) -> void:
	# le dita tengono la coda, da dietro, col braccio che esce di lato: la cosa che si taglia resta in vista
	var x := maxf(_taglio_x() - 0.03, -_lungo / 2.0) if _forma == Cose.RICCI else lerpf(-_lungo / 2.0, _taglio_x(), 0.2)
	if fatto >= 1.0:
		scosta(-1, delta)
	elif not _lunetta:
		porta_mano(-1, &"artiglio", &"punta", Vector3(x, maxf(0.018, _alto * 0.86), -_fondo * 0.3), ManiNonna.base_mano(-1, 84.0, 14.0, 6.0), delta, 12.0)
	var b := _coltello.basis
	if _lunetta:
		impugna(1, _coltello.position + b * Vector3(0, 0.083, 0.07), b * Vector3.UP, Vector3(-0.8, -0.55, -0.4), delta, 30.0)
		impugna(-1, _coltello.position + b * Vector3(0, 0.083, -0.1), b * Vector3.UP, Vector3(0.8, -0.55, 0.4), delta, 30.0)
		return
	var manico := Vector3(-0.007, 0.052, 0.142) if _grattugia else Vector3(0, 0.035, 0.138)
	impugna_attrezzo(1, _coltello.position + b * manico, b * Vector3.FORWARD, delta, 30.0)


## La quota a cui il filo sta appoggiato sulla cosa, lì dove taglierà: non per aria
func _sotto_lama() -> float:
	var alta := 0.0
	if _forma == Cose.RICCI:
		alta = _alto
	else:
		for i in [FETTE - 2 - _tagliate, FETTE - 1 - _tagliate]:
			var f := _fette[clampi(i, 0, FETTE - 1)]
			if f.mesh.get_surface_count() > 0:
				var scatola := f.transform * f.mesh.get_aabb()
				alta = maxf(alta, scatola.end.y)
	return maxf(0.004, alta - 0.004)


## La x del prossimo taglio (si comincia dalla coda, a destra)
func _taglio_x() -> float:
	if _forma == Cose.RICCI:
		return _fette[maxi(0, 2 - int(_tagliate / 6.0))].position.x
	return _lungo / 2.0 - _lungo / FETTE * (_tagliate + 1)


## Una fetta arrivata al suo posto torna nel disegno unico
func _posata(f: MeshInstance3D) -> void:
	_ferme.append(f)
	_unisci()


## Tutte le fette ferme (e la cosa ancora intera) diventano una maglia sola: diciotto disegni sarebbero troppi
func _unisci() -> void:
	if _insieme == null:
		_insieme = MeshInstance3D.new()
		_insieme.material_override = _fette[0].material_override
		_insieme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_insieme)
	var st := SurfaceTool.new()
	for f in _ferme:
		f.visible = false
		st.append_from(f.mesh, 0, f.transform)
	_insieme.mesh = st.commit() if not _ferme.is_empty() else null


func premi(p: Vector3) -> void:
	super(p)
	_lato = signf(p.z)


func muovi(p: Vector3) -> void:
	super(p)
	if not premuto or absf(p.z) < 0.018:
		return
	var lato := signf(p.z)
	if _lato != 0.0 and lato != _lato:
		taglia()
	_lato = lato


func taglia() -> void:
	if _tagliate >= FETTE - 1:
		return
	var x := _taglio_x()
	_tagliate += 1
	_colpo = 1.0
	var passo_x := _lungo / FETTE
	if _forma == Cose.RICCI:
		if _tagliate % 6 == 5:  # sei colpi a riccio: al sesto giro si apre
			var k := 2 - int(_tagliate / 6.0)
			_fette[k].mesh = Cose.da_aprire(quale, true)
			_unisci()
			pezzo_fatto(_fette[k].position + Vector3(0, _alto, 0))
	else:
		var i := FETTE - _tagliate
		if _grattugia:
			_grattato(i)
		elif _tocchetti:
			_a_dadi(i)
		elif _forma == Cose.MUCCHIO:
			_trita(i)
			if _tagliate == FETTE - 1:
				_trita(0)  # l'ultima striscia non resta intera
		else:
			_corica(i)
			if _tagliate == FETTE - 1 and quale in [&"sfoglia", &"sfoglia_verde"] and ha_parola(["tagliatell", "taglierin", "pappardell"]):
				_srotola()
	if not calmo and _forma != Cose.RICCI:
		_succo.position = Vector3(x + passo_x, _alto * 0.5, 0)
		_succo.restart()
	suono(&"coltello", 100)
	vibra(18)
	if _forma != Cose.RICCI:
		var resta := 1.0 - float(_tagliate) / FETTE
		_ombra.scale.x = resta
		_ombra.position.x = -_lungo / 2.0 * (1.0 - resta) - 0.01
	avanza(1.01 / (FETTE - 1))


## La fetta si corica in fila, ognuna appoggiata alla precedente, come sul tagliere di chi sa tagliare
func _corica(i: int) -> void:
	var passo_x := _lungo / FETTE
	var meta := Vector3(_lungo / 2.0 + 0.022 + (_tagliate - 1) * minf(passo_x, 0.12 / FETTE), passo_x / 2.0 + 0.0008, 0.0)
	meta.x = minf(meta.x, 0.19)
	_porta(_fette[i], meta, Vector3(0, 0, deg_to_rad(-72.0)))


## Tagliate, le rondelle si sciolgono: al loro posto i nidi di tagliatelle
func _srotola() -> void:
	if not calmo and is_inside_tree():
		await get_tree().create_timer(0.6).timeout
	_ombra.visible = false
	_insieme.visible = false
	for f in _fette:
		f.visible = false
	var mat := Cibo.materiale(0.6).duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = false
	mat.albedo_color = Color("90b050" if quale == &"sfoglia_verde" else "ecd27c")
	var posti := [Vector2(-0.07, -0.038), Vector2(0.015, 0.032), Vector2(0.1, -0.034), Vector2(-0.065, 0.055), Vector2(0.105, 0.052)]
	for i in posti.size():
		var p: Vector2 = posti[i]
		var nido := Forme.pezzo(self, Cibo.maglia(&"nido_spaghetti"), mat, Vector3(p.x, 0.002, p.y))
		nido.rotation.y = i * 2.3
		nido.scale = Vector3.ONE * 1.25


## La fetta passata sulla grattugia diventa filini, che si ammucchiano a destra
func _grattato(i: int) -> void:
	var f := _fette[i]
	f.mesh = Cose.grattato(quale, i)
	var caso := Vector2(Cibo.caso(i, 33), Cibo.caso(i, 34))
	_porta(f, Vector3(_lungo / 2.0 + 0.08 + caso.x * 0.034, 0.0016 * (i % 6), caso.y * 0.034), Vector3.ZERO)


## La fetta si fa a tocchetti e va nel mucchio
func _a_dadi(i: int) -> void:
	var f := _fette[i]
	f.mesh = Cose.tocchetti(quale, i)
	var caso := Vector2(Cibo.caso(i, 35), Cibo.caso(i, 36))
	var k := _tagliate - 1
	_porta(f, Vector3(_lungo / 2.0 + 0.045 + (k % 3) * 0.024 + caso.x * 0.008, 0.012 * (k / 9), ((k / 3) % 3 - 1) * 0.03 + caso.y * 0.008), Vector3.ZERO)


## La striscia del mucchio diventa trito e il coltello lo spinge da parte, in un monticello
func _trita(i: int) -> void:
	var f := _fette[i]
	f.mesh = Cose.fetta(quale, i, true)
	var caso := Vector2(Cibo.caso(i, 31), Cibo.caso(i, 32)) * 0.5
	var meta := Vector3(_lungo / 2.0 + 0.055 + caso.x * 0.05, 0.0012 * (i % 4), caso.y * 0.04)
	_porta(f, meta, Vector3.ZERO)


## Porta un pezzo al suo posto con un saltello, poi torna nel disegno unico
func _porta(f: MeshInstance3D, meta: Vector3, giro: Vector3) -> void:
	_ferme.erase(f)
	f.visible = true
	_unisci()
	if calmo:
		f.position = meta
		f.rotation = giro
		_posata(f)
		return
	var t := create_tween().set_parallel()
	var da := f.position
	# salta un poco, si corica e rimbalza
	var salto := func(u: float) -> void: f.position = da.lerp(meta, u) + Vector3(0, sin(u * PI) * 0.045, 0)
	t.tween_method(salto, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_SINE)
	t.tween_property(f, "rotation", giro, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_property(f, "position:y", meta.y + 0.008, 0.07)
	t.chain().tween_property(f, "position:y", meta.y, 0.07)
	t.chain().tween_callback(_posata.bind(f))


func guida(t: float) -> Vector3:
	return Vector3(_taglio_x(), piano, sin(t * 7.0) * 0.07)


func _process(delta: float) -> void:
	_colpo = maxf(0.0, _colpo - delta * 5.0)
	if _grattugia:
		var avanti := dito.z * 0.7 if premuto else 0.0
		var qui := Vector3(_taglio_x() + _lungo / FETTE + 0.008, 0.0, avanti)
		_coltello.position = _coltello.position.lerp(qui, 1.0 - exp(-delta * 22.0))
		_mani_al_lavoro(delta)
		return
	var su := _sotto_lama()
	var meta := Vector3(clampf(dito.x, _taglio_x() - 0.015, _taglio_x() + 0.015) if premuto else _taglio_x(), su, 0.03)
	if premuto:
		# il filo scende quando il dito ci passa sopra
		meta.y = lerpf(0.004, su, clampf(absf(dito.z) / 0.08, 0.0, 1.0))
		meta.z = 0.03 + dito.z * 0.35
	if _colpo > 0.4:
		meta.y = 0.002
	_coltello.position = _coltello.position.lerp(meta, 1.0 - exp(-delta * 22.0))
	_mani_al_lavoro(delta)
