extends GutTest
## Nel fumetto stretto, se lo spazio cambia mentre si aspetta il boccone dopo e le
## pagine diventano meno, `_boccone` chiede una pagina che non c'è più (errore «Out of bounds» in ui/fumetto.gd).
## Trovato dal giocatore finto a 390x844 toccando i filtri del ricettario.

const FRASE := "Ecco la cucina, figlio mio: qui si impasta piano, con la pazienza che ci vuole. Siediti e guarda. " \
	+ "Poi il fuoco si accende con i tralci della vigna, e la pignata si mette accanto, mai sopra la fiamma."

var _movimento: String


func before_all() -> void:
	_movimento = str(Preferenze.scelte.movimento)
	Preferenze.scelte.movimento = "ridotto"


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento
	Memoria.togli(Pannello.CHIAVE_STATO)


func test_meno_pagine_mentre_aspetta_il_boccone_dopo() -> void:
	var finestra := SubViewport.new()
	finestra.size = Vector2i(320, 568)
	add_child_autofree(finestra)
	var ui: Control = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	finestra.add_child(ui)
	await wait_process_frames(6)
	Eventi.battuta.emit(FRASE, 1, 1)
	await wait_process_frames(2)
	var f: Fumetto = ui.fumetto
	f._stretto = true
	f.ingombri.clear()
	f.limiti(Rect2(54, 58, 258, 150))  # poco posto, qualunque siano foglio e barra
	f._misura()
	var prima := f._pezzi.size()
	assert_gt(prima, 2, "serve una frase di almeno tre bocconi")
	f.avanti()
	assert_gt(f._sosta, 0.0, "aspetta il boccone dopo")
	finestra.size = Vector2i(1200, 800)
	f._limiti = Rect2(0, 0, 1200, 800)
	f.ingombri.clear()
	f._misura()
	assert_lt(f._pezzi.size(), prima, "con più spazio i bocconi diminuiscono")
	f._sosta = minf(f._sosta, 0.05)
	await wait_seconds(0.3)
	assert_lt(f._pezzo, f._pezzi.size(), "il boccone mostrato esiste")


## Premuto e lasciato davvero: il tocco su «Avanti» non vale anche come tocco sul cartoncino
func test_avanti_va_avanti_di_una_pagina_sola() -> void:
	var finestra := SubViewport.new()
	finestra.size = Vector2i(320, 568)
	add_child_autofree(finestra)
	var ui: Control = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	finestra.add_child(ui)
	await wait_process_frames(6)
	Eventi.battuta.emit(FRASE, 1, 1)
	await wait_process_frames(2)
	var f: Fumetto = ui.fumetto
	f._stretto = true
	f.ingombri.clear()
	f.limiti(Rect2(54, 58, 258, 150))
	f._misura()
	assert_gt(f._pezzi.size(), 2, "serve una frase di almeno tre bocconi")
	await wait_process_frames(2)
	f._pezzo = 0
	var dove := f._avanti.get_global_rect().get_center()
	for giu: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if giu else 0
		e.pressed = giu
		e.position = dove
		e.global_position = dove
		finestra.push_input(e, true)
	assert_eq(f._pezzo, 1, "un tocco, una pagina")


## Una parola sola in fondo si porta dietro la precedente, se c'è posto
func test_niente_parola_sola_nell_ultimo_boccone() -> void:
	var font := ThemeDB.fallback_font
	for largo: float in [120.0, 150.0, 180.0, 210.0, 240.0]:
		var b := Fumetto.spezza(FRASE, font, 16, largo, 2)
		assert_eq(" ".join(b), FRASE, "non si perde niente")
		if b.size() > 1:
			assert_gt(b[-1].split(" ").size(), 1, "largo %d: «%s»" % [largo, b[-1]])


func test_niente_parola_sola_nell_ultima_pagina_della_nonna() -> void:
	const Parlato := preload("res://nonna/parlato.gd")
	var dialoghi: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/dialoghi.json"))
	var tutte: Array[String] = []
	_raccogli(dialoghi, tutte)
	assert_gt(tutte.size(), 50)
	for t in tutte:
		var p := Parlato.pagine(t)
		for i in range(1, p.size()):
			# corta va bene se è una frase sua («Assaggia.»), non se è la coda di quella prima
			assert_true(p[i].contains(" ") or p[i - 1].right(1) in [".", "!", "?"], "«%s» → «%s»" % [t, p[i]])


func _raccogli(v: Variant, dove: Array[String]) -> void:
	if v is String:
		dove.append(v)
	elif v is Array:
		for x: Variant in v:
			_raccogli(x, dove)
	elif v is Dictionary:
		for x: Variant in (v as Dictionary).values():
			_raccogli(x, dove)
