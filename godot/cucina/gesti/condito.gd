extends RefCounted
## Il cibo che c'è già: quando si sparge sale o formaggio, o si versa sopra qualcosa di pronto, è lì nel recipiente
## che dice il passo, e il condimento gli resta sopra.

const Cibo := preload("res://cucina/cibo.gd")
const Portata := preload("res://cucina/portata.gd")
const Forme := preload("res://cucina/forme.gd")
const ACQUA := "acqua"  ## al posto del sugo: nel recipiente c'è solo acqua (lo sciroppo)
const PIATTO := 0.82  ## il piatto di maiolica, rimpicciolito alla misura della terrina

## [parola del titolo, recipiente, colore del sugo («» = asciutto), [[cibo, quanti, grandezza, tinta facoltativa], …]]
## Al posto della lista, «portata» = il piatto com'è in tavola.
const PRONTI := [
	["agnello al forno", &"pentola", "", [[&"carne", 5, 1.0], [&"patata", 9, 0.9], [&"pomodoro", 6, 0.7]]],
	["carciofi in umido", &"pentola", "7d6a2c", [[&"carciofo_cotto", 10, 1.0]]],
	["(ciambell|buccellat)", &"piatto", "", [[&"ciambella", 4, 0.92]]],
	["costolette", &"piatto", "", [[&"carne_cotta", 5, 1.0]]],
	["cotognata", &"pentola", ACQUA, []],
	["minestrone", &"pentola", "8c6a24", [[&"fagiolo", 16, 1.0], [&"cicoria", 4, 0.45], [&"riso", 90, 1.3]]],
	["ossobuco", &"pentola", "8a3a18", [[&"ossobuco", 4, 1.05]]],
	["marengo", &"pentola", "9a5a1c", [[&"carne_cotta", 5, 1.0, Color(1.4, 1.22, 0.9)]]],
	["purc?edd", &"piatto", "", "portata"],
	["risotto al pomodoro", &"pentola", "c4521f", [[&"riso", 220, 1.35]]],
	["risotto coi funghi", &"pentola", "a8782f", [[&"riso", 200, 1.35], [&"cipolla_cotta", 12, 1.0, Color(0.55, 0.42, 0.34)]]],
	["risotto coi piselli", &"pentola", "c7b45a", [[&"riso", 200, 1.35], [&"cappero", 36, 1.35, Color(0.9, 1.7, 0.6)]]],
	["scaloppine", &"pentola", "9a5a22", [[&"carne_cotta", 5, 0.95]]],
	["stracotto", &"pentola", "7a2c14", [[&"carne_cotta", 3, 1.5]]],
	["tiella", &"pentola", "", [[&"riso", 260, 1.35], [&"patata", 9, 0.9], [&"cozza", 9, 0.95], [&"pomodoro", 6, 0.65]]],
	["triglie", &"pentola", "a8341a", [[&"triglia", 4, 1.1]]],
	["uova", &"piatto", "e8b93a", []],
]


## Versando: [parola del titolo, recipiente, colore del sugo, cibi, parola del passo]. Senza cibi e senza colore il
## recipiente resta vuoto (e nessuno ci mette dentro altro).
const VERSANDO := [
	["besciamella", &"pentola", "b8894a", [], "latte"],
	["charlotte", &"stampo", "e2b862", [], "sciroppo"],  # il pan di Spagna da inzuppare, nello stampo
	["piselli alla francese", &"pentola", "d9b45a", [[&"cipolla_cotta", 8, 0.8]], "mettile al fuoco"],
	["cipolline", &"pentola", "9a4e24", [[&"cipolla", 14, 0.7]], "aceto"],
	["composta", &"ciotola", "", [[&"spicchio_cotogna", 12, 1.0]], "sciroppo"],  # le cotogne
	["conserva di pomodoro", &"pentola", "a82c14", [], "succo di limone"],
	["maionese", &"ciotola", "f0b830", [], "olio"],  # i tuorli
	["aranc", &"ciotola", "", [[&"arancia", 4, 0.9]], "a bagno"],
	["minestra di pangrattato", &"pentola", "c9a04a", [], "nel brodo"],
	["pasticciotto", &"pentola", "eec25a", [], "latte caldo"],
	["risotto alla milanese", &"pentola", "ddc98c", [[&"riso", 200, 1.35]], "zafferano"],
	["risotto al pomodoro", &"pentola", "ddc98c", [[&"riso", 220, 1.35]], "salsa"],
	["risotto coi piselli", &"pentola", "cdbb80", [[&"riso", 200, 1.35], [&"cappero", 24, 1.35, Color(0.9, 1.7, 0.6)]], "acqua"],
	["piselli alla francese", &"pentola", "8c9a34", [[&"cappero", 70, 1.4, Color(0.9, 1.7, 0.6)]], "brodo"],
	["salsa verde", &"ciotola", "5c7a2c", [], "olio"],
	["tiella", &"pentola", "", [[&"riso", 260, 1.35], [&"patata", 9, 0.9], [&"cozza", 9, 0.95], [&"pomodoro", 6, 0.65]], "acqua delle cozze"],
	["scaloppine", &"pentola", "9a5a22", [[&"carne_cotta", 5, 0.95]], "marsala"],
	["stracotto", &"pentola", "7a2c14", [], "passa il sugo"],
	["zeppole", &"pentola", "", [], "acqua"],
	["acetosa", &"ciotola", "8e9a38", [[&"patata_rosolata", 10, 0.45]], "brodo"],
	["fagi(uo|o)li\\b", &"pentola", "8e5a30", [[&"fagiolo", 30, 1.15]], "soffritto"],
	["lenticchie", &"pentola", "7a4a22", [[&"fagiolo", 60, 0.55, Color(0.8, 0.75, 0.55)]], "cottura"],
	["uova strapazzate", &"pentola", "e8c860", [], "sbattute"],  # il burro che soffrigge
	["frittata di cipolle", &"pentola", "", [[&"cipolla_cotta", 18, 1.0]], "uova"],
	["frittata di spinaci", &"pentola", "", [[&"foglia_cotta", 9, 0.8]], "uova"],
	["cardi in teglia", &"pentola", "", [[&"sedano", 14, 0.9]], "uova"],  # i cardi
	["insalata russa", &"stampo", "", [], "stampo"],
]


## Cibi che restano in pentola da un passo all'altro: maglia, parola con cui il passo li nomina, quanti, grandezza
const RESTANO := [
	[&"ossobuco", "(osso ?buco|ossibuchi)", 4, 1.05], [&"cipolla_cotta", "cipoll", 14, 1.0], [&"aglio", "(aglio\\b|spicchi[o]? d'aglio)", 3, 1.0], [&"carne_cotta", "(vitella|carne\\b|agnello|coniglio|poll[oi]\\b|pollo|scaloppin)", 5, 1.0],
	[&"pomodoro", "(pomodorini|pomodori (a pezzi|freschi))", 7, 0.7], [&"spicchio_cotto", "carciof", 9, 1.0], [&"fungo", "fungh", 8, 1.0],
	[&"patata", "patat", 9, 0.9], [&"sedano", "sedano", 5, 0.7], [&"riso", "riso\\b", 180, 1.35], [&"fagiolo", "(fagiu?ol[oi]\\b|lenticchie)", 26, 1.0],
	[&"ceci", "ceci\\b", 46, 1.1], [&"cozza", "cozz", 8, 0.9], [&"seppia", "sepp", 6, 0.9], [&"triglia", "trigli", 4, 1.0], [&"peperoncino", "peperoncin", 3, 1.0],
]
const ALTRO_VASO := "(a parte\\b|altr[ao] (pentola|casseruola|tegame|padella)|pentolino|ciotola)"


## Quello che c'è già in pentola dai passi di prima al focolare: la riga per `metti`, o vuota. Senza, chi aggiungeva
## i pomodorini al soffritto li vedeva cadere in una pentola vuota.
static func ricordo(titolo: String, testo: String) -> Array:
	if Cibo.dice(testo, ALTRO_VASO):
		return []
	var prima := _prima(titolo, testo)
	var cibi: Array = []
	var presi: Array = []
	var sugo := ""
	var passato := false  # dopo «passa il sugo» i pezzi di prima non ci sono più
	for t: String in prima:
		passato = passato or Cibo.dice(t, "passa (poi )?(il )?sugo")
		for c: Array in (RESTANO if not passato else []):
			# quello che il passo di adesso aggiunge non c'è ancora; quello tolto non c'è più
			if c[0] in presi or cibi.size() >= 4 or not Cibo.dice(t, c[1]) or Cibo.dice(testo, c[1]) \
					or prima.any(func(x: String) -> bool: return Cibo.dice(x, "(togli|gett[ai] via|scarta)( \\w+)? " + c[1])):
				continue
			presi.append(c[0])
			cibi.append([c[0], c[2], c[3]])
		if Cibo.dice(t, "(sugo|passata|conserva|salsa di pomodoro|pelati)"):
			sugo = "a8361a"
		elif sugo == "" and Cibo.dice(t, "(olio|burro|strutto|lardo|soffrig|imbiond|appassi)"):
			sugo = "d9a41e"
	return [] if cibi.is_empty() and sugo == "" else ["", &"pentola", sugo, cibi]


## I testi dei passi di seguito al focolare prima di questo, dal più vicino
static func _prima(titolo: String, testo: String) -> Array:
	for r: Dictionary in Ricettario.ricette:
		if str(r.get("titolo", "")).to_lower() != titolo.to_lower():
			continue
		var passi: Array = r.get("passi", [])
		for i in passi.size():
			if str(passi[i].get("testo", "")).to_lower() != testo.to_lower():
				continue
			var trovati: Array = []
			while i > 0 and str(passi[i - 1].get("luogo", "")) == "focolare":
				i -= 1
				var t := str(passi[i].get("testo", ""))
				if Cibo.dice(t, ALTRO_VASO):
					break
				trovati.append(t)
			return trovati
	return []


## La riga di quello che c'è già, o vuota se il passo non condisce niente. Per una ricetta fuori elenco valgono i cibi
## che si nominano: se non ce n'è nessuno la riga resta senza nome e senza cibi (un fondo e basta).
static func per(passo: Dictionary, nome: String, ingredienti: String) -> Array:
	var azione := str(passo.get("azione", ""))
	var testo := str(passo.get("testo", "")).to_lower()
	if azione == "pour" or azione == "water":
		for r: Array in VERSANDO:
			if Cibo.dice(nome, r[0]) and Cibo.dice(testo, r[4]):
				return r
		return []
	if azione != "sprinkle":
		return []
	for r: Array in PRONTI:
		if Cibo.dice(nome, r[0]):
			return r
	var riga := Portata.riga_di(nome, testo, ingredienti)
	var fuoco := str(passo.get("luogo", "")) == "focolare" or Cibo.dice(testo, "(fuoco|pentola|teglia|tegame|padella)")
	var cibi: Array = []
	for c: Array in riga[2]:
		cibi.append([c[0], mini(c[1], 24), c[2]])
	return ["", &"pentola" if fuoco else &"piatto", riga[1], cibi]


## Mette il cibo sotto `padre` (il recipiente c'è già) e rende il «letto» su cui si posa il condimento:
## la forma di ogni pezzo e la quota del fondo, per `altezza()`.
static func metti(padre: Node3D, riga: Array, acqua: Callable) -> Dictionary:
	var letto := {"pezzi": [], "fondo": 0.012, "colle": []}
	var nel_piatto: bool = riga[1] == &"piatto"
	# [raggio del sugo, raggio dei pezzi, quota del sugo]
	var vaso: Array = {&"ciotola": [0.094, 0.064, 0.026], &"stampo": [0.104, 0.07, 0.014]}.get(riga[1], [0.108, 0.082, 0.024])
	if nel_piatto:
		var piatto := Node3D.new()
		piatto.scale = Vector3.ONE * PIATTO
		padre.add_child(piatto)
		letto.fondo = 0.0065 * PIATTO
		if riga[3] is String:  # la piramide e le altre portate intere
			var portata := Portata.riga_di("purceddhruzzi", "", "")
			for n: MultiMeshInstance3D in Portata.porzione(piatto, portata)["pezzi"]:
				var mm := n.multimesh
				for i in mm.instance_count:
					_segna(letto, mm.mesh.get_aabb(), piatto.transform * mm.get_instance_transform(i))
			return letto
		if riga[2] != "":  # il mucchio morbido nel mezzo del piatto
			var mucchio := ["", riga[2], [], "", &"piatto"]
			Portata.porzione(piatto, mucchio)
			letto.colle = mucchio
	elif riga[2] != "":
		var livello: float = 0.03 if riga[2] == ACQUA else vaso[2]
		var disco := Forme.tornio([Vector2(vaso[0], 0.0), Vector2(vaso[0] * 0.65, 0.001), Vector2(0.001, 0.0015)], 40)
		var m: Material
		if riga[2] == ACQUA:
			m = acqua.call()
		else:
			var sugo := Forme.materiale(Color.WHITE, 0.14)
			sugo.albedo_texture = Forme.tessitura.callv(Portata.grana_fondo(str(riga[2])))
			sugo.uv1_triplanar = true
			sugo.uv1_scale = Vector3.ONE * 6.0
			m = sugo
		Forme.pezzo(padre, disco, m, Vector3(0, livello, 0))
		letto.fondo = livello + 0.001
	# i pezzi a spirale, i cibi mescolati fra loro
	var raggio: float = 0.075 * PIATTO if nel_piatto else vaso[1]
	# i posti (a girasole) si danno a caso, sennò ogni cibo resta nel suo anello
	var posti: Array = []
	for c: Array in riga[3]:
		for i in int(c[1]):
			posti.append(posti.size())
	var totale := posti.size()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 11
	for i in range(totale - 1, 0, -1):
		var j := sorte.randi_range(0, i)
		var tolto: int = posti[i]
		posti[i] = posti[j]
		posti[j] = tolto
	var k := 0
	for c: Array in riga[3]:
		var n := Cibo.mucchio(padre, c[0], c[1])
		var mm := n.multimesh
		for i in mm.instance_count:
			var posto: int = posti[k]
			k += 1
			# pochi e grossi stanno in cerchio; quando sono tanti riempiono il tondo
			var r := raggio * (sqrt((posto + 0.5) / totale) if totale > 8 else (0.62 if totale > 1 else 0.0))
			var a := posto * 2.39996 if totale > 8 else TAU * posto / totale + 0.4
			var su: float = letto.fondo + (0.0 if riga[2] == "" else -0.004) + 0.004 * (k % 3)
			if not (letto.colle as Array).is_empty():
				su = Portata.su(letto.colle, r / PIATTO) * PIATTO
			var base := Basis(Vector3.UP, a * 1.7 + Cibo.caso(i, 41)).scaled_local(Cibo.misura(i) * float(c[2]))
			var t := Transform3D(base, Vector3(cos(a) * r, su, sin(a) * r))
			mm.set_instance_transform(i, t)
			if c.size() > 3:
				mm.set_instance_color(i, c[3])
			_segna(letto, mm.mesh.get_aabb(), t)
	return letto


## L'ingombro di un pezzo visto dall'alto, e quanto arriva in su
static func _segna(letto: Dictionary, scatola: AABB, t: Transform3D) -> void:
	var meta := scatola.size * 0.5
	var c := t * scatola.get_center()
	var mezzo: Vector3 = t.basis.x.abs() * meta.x + t.basis.y.abs() * meta.y + t.basis.z.abs() * meta.z
	(letto.pezzi as Array).append([Vector2(c.x, c.z), Vector2(maxf(0.002, mezzo.x), maxf(0.002, mezzo.z)) * 0.9, c.y, mezzo.y])


## La quota di ciò che sta in quel punto: il pezzo più alto, se no il fondo
static func altezza(letto: Dictionary, dove: Vector2) -> float:
	var h: float = letto.fondo
	if not (letto.colle as Array).is_empty() and dove.length() < 0.104 * PIATTO:
		h = maxf(h, Portata.su(letto.colle, dove.length() / PIATTO) * PIATTO)
	for p: Array in letto.pezzi:
		var d: Vector2 = (dove - p[0]) / p[1]
		var q := d.length_squared()
		if q < 1.0:
			h = maxf(h, p[2] + p[3] * sqrt(1.0 - q))
	return h
