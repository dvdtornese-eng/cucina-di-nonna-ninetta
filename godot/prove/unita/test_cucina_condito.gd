extends GutTest
## Nessun passo condisce il vuoto: dove si sparge, il cibo è già nel recipiente e il condimento gli resta sopra.

const Condito := preload("res://cucina/gesti/condito.gd")

var _mani: CucinaMani


func _ricette() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/passi-da-condire.json")) as Dictionary).ricette


func test_in_tutte_le_ricette_si_condisce_qualcosa() -> void:
	var vuoti: Array[String] = []
	var quanti := 0
	for r: Dictionary in _ricette():
		for p: Dictionary in r.passi:
			if p.azione != "sprinkle":
				continue
			quanti += 1
			var riga := Condito.per(p, str(r.titolo).to_lower(), str(r.ingredienti).to_lower())
			# in elenco, oppure con dei cibi nominati: il fondo generico da solo non basta
			var cibi: bool = not riga.is_empty() and (riga[3] is String or not (riga[3] as Array).is_empty())
			if riga.is_empty() or (not cibi and (riga[0] == "" or riga[2] == "")):
				vuoti.append("%s %d" % [r.slug, int(p.n)])
	assert_eq(_ricette().size(), 93)
	assert_gt(quanti, 0)
	assert_eq(vuoti, [] as Array[String], "passi che condiscono il vuoto")


## il gesto vero: il recipiente segue il passo, e sale, formaggio e zucchero finiscono sopra il cibo
func test_il_condimento_resta_sul_cibo() -> void:
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)
	var casi := {
		"Costolette d'agnello vestite": ["Condisci le costolette calde con sale e pepe.", "tavola", &"piatto"],
		"Risotto coi piselli": ["Aggiungi un buon pugno di parmigiano.", "focolare", &"pentola"],
		"Uova strapazzate": ["Spolvera con il parmigiano e porta in tavola.", "sala", &"piatto"],
		"Purceddhruzzi": ["Coprili di mandorle, pinoli e confettini.", "sala", &"piatto"],
	}
	for titolo: String in casi:
		var c: Array = casi[titolo]
		_mani.prova_gesto("sprinkle", c[0], titolo, c[1])
		var g := _mani.gesto
		assert_eq(g.get(&"verso_che"), c[2], titolo)
		var letto: Dictionary = g.get(&"_letto")
		assert_false(letto.is_empty(), "%s: il cibo c'è" % titolo)
		g.premi(Vector3(0, g.piano, 0))
		for i in 60:
			g.call(&"_process", 0.05)
		var mm: MultiMesh = (g.get(&"_granelli") as MultiMeshInstance3D).multimesh
		assert_gt(mm.visible_instance_count, 0, "%s: il condimento scende" % titolo)
		# senza schermo le posizioni dei granelli non si rileggono: si guarda il letto su cui si posano
		var piu_alto := 0.0
		for x in range(-7, 8):
			for y in range(-7, 8):
				piu_alto = maxf(piu_alto, Condito.altezza(letto, Vector2(x, y) * 0.01))
		assert_gt(piu_alto, float(letto.fondo) + 0.004, "%s: sotto c'è del cibo" % titolo)
		assert_null(g.get(&"_cumulo"), "%s: sul cibo un velo, non il mucchio" % titolo)
		_mani.lascia()


## sulla spianatoia vuota la farina continua a fare il suo mucchio
func test_la_farina_sul_vuoto_fa_il_mucchio() -> void:
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)
	_mani.prova_gesto("pour", "Metti la farina sulla spianatoia con il sale.", "Purceddhruzzi", "tavola")
	assert_true((_mani.gesto.get(&"_letto") as Dictionary).is_empty())
	assert_not_null(_mani.gesto.get(&"_cumulo"))
	_mani.lascia()


## versando: ogni riga trova il suo passo, e dove c'è un cibo pronto il gesto lo mette nel recipiente
func test_versando_sul_cibo_pronto() -> void:
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)
	var trovate := {}
	for r: Dictionary in _ricette():
		for p: Dictionary in r.passi:
			var riga := Condito.per(p, str(r.titolo).to_lower(), str(r.ingredienti).to_lower())
			if p.azione == "sprinkle" or riga.is_empty():
				continue
			trovate[riga[0] + riga[4]] = true
			_mani.comincia({"azione": p.azione, "testo": p.testo, "luogo": p.luogo, "ricetta": r.titolo, "ingredienti": r.ingredienti}, Callable())
			var g := _mani.gesto
			var chi := "%s %d" % [r.slug, int(p.n)]
			assert_eq(g.get(&"verso_che"), riga[1], chi)
			if riga[2] != "" or riga[3] is String or not (riga[3] as Array).is_empty():
				assert_false((g.get(&"_letto") as Dictionary).is_empty(), "%s: il cibo c'è" % chi)
			assert_eq((g.get(&"_ammollo") as Array).size(), 0, "%s: nient'altro nel recipiente" % chi)
			_mani.lascia()
	assert_eq(trovate.size(), Condito.VERSANDO.size(), "nessuna riga a vuoto")


## Un passo al fuoco ricorda che cosa c'era già nel coccio al passo prima
func test_il_coccio_ricorda_il_soffritto() -> void:
	var prima := Ricettario.ricette
	Ricettario.ricette = [{"titolo": "Pomodori di prova", "passi": [
		{"luogo": "focolare", "testo": "Fai appassire la cipolla nell'olio con il peperoncino."},
		{"luogo": "focolare", "testo": "Versa i pomodorini nella padella."}]}]
	var resta: Array = preload("res://cucina/gesti/condito.gd").ricordo("pomodori di prova", "versa i pomodorini nella padella.")
	Ricettario.ricette = prima
	assert_false(resta.is_empty(), "il soffritto del passo prima resta")
	if resta.is_empty():
		return
	var nomi: Array = resta[3].map(func(c: Array) -> StringName: return c[0])
	assert_has(nomi, &"cipolla_cotta")
	assert_has(nomi, &"peperoncino")


## La pasta lievita al caldo vicino al focolare, anche se un server fermo dice ancora cantina
func test_la_pasta_non_lievita_in_cantina() -> void:
	var prima := Ricettario.ricette
	Ricettario.usa({"ricette": [{"slug": "pane-di-prova", "titolo": "Pane di prova", "passi": [{"luogo": "cantina", "testo": "Copri e lascia lievitare."}]}]})
	assert_eq(str(Ricettario.ricette[0]["passi"][0]["luogo"]), "tavola")
	Ricettario.ricette = prima
