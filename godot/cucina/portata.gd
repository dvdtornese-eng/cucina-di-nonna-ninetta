extends RefCounted
## Il piatto finito: la stoviglia dipinta (maiolica) o il coccio, il cibo di quella ricetta e il condimento.
## Lo usano il gesto «impiatta» e la tavola della fine ricetta, così il piatto è lo stesso nei due posti.

const PortataForme := preload("res://cucina/portata_forme.gd")
const Cibo := preload("res://cucina/cibo.gd")

## Il piatto di ogni ricetta, dalla parola che lo riconosce (vale la prima che combacia):
## [parola, colore del fondo («» = niente), [[cibo, quanti, grandezza], …], che cosa ci va sopra, in che cosa si serve]
const PIATTI := [
	# nomi interi: torte, dolci al cucchiaio, salse e vasetti hanno la loro forma (portata_forme.gd)
	["^torta di ricotta$", "", [], "", &"piatto", ["torta", "e6a640", "cc8a34", "fcefc2", "zucchero"]],
	["^torta di zucca", "", [], "", &"piatto", ["torta", "d8821c", "b0661c", "e89a2a"]],
	["^crostate?$", "", [], "", &"piatto", ["torta", "9c1c22", "cf9140", "ecd08a", "grata"]],
	["^pasta frolla$", "", [], "", &"piatto", ["torta", "f0c468", "d89c44", "f6dc98", "pinoli"]],
	["^pan di spagna$", "", [], "", &"piatto", ["torta", "eab250", "d08c36", "fbe08a", "zucchero"]],
	["^ciambelle", "", [], "", &"piatto", ["anello", "d9a048", "zucchero"]],
	["^latte br", "", [], "", &"piatto", ["cupola", "eccf82", "6a2c0a", "b86a14"]],
	["^budino di riso$", "", [], "", &"piatto", ["cupola", "eac468", "c48a2a", "c98a2c", "riso"]],
	["^charlotte$", "", [], "", &"piatto", ["cupola", "e8c884", "f4ead0", "8a2a2a"]],
	["^crema inglese$", "", [], "", &"piatto", ["coppa", "eab93a", "f2ca52", "7a3a14"]],
	["^zabaione$", "", [], "", &"piatto", ["coppa", "e6a828", "f0bc3c", "f8dc80", "7a4a20"]],
	["^zuppa inglese$", "", [], "", &"piatto", ["coppa", "a81c3a", "f0c84a", "c9a060", "4a2412", "f0c84a", "b01830"]],
	["^sorbetto", "", [], "", &"piatto", ["coppa", "f4ecb0", "faf4c8", "7aa030"]],
	["^besciamella$", "", [], "", &"piatto", ["ciotola", "f4ecd4"]],
	["^maionese$", "", [], "", &"piatto", ["ciotola", "f2d860"]],
	["^salsa verde$", "", [], "", &"piatto", ["ciotola", "4a6a1c", "basilico"]],
	["^sugo di pomodoro$", "", [], "", &"piatto", ["ciotola", "b02410", "basilico"]],
	["^sapa$", "", [], "", &"piatto", ["vasetto", "3a1408"]],
	["^marmellata di aran", "", [], "", &"piatto", ["vasetto", "d86a0c"]],
	["^conserva di pomodoro", "", [], "", &"piatto", ["vasetto", "a81c0c"]],
	["^nocino$", "", [], "", &"piatto", ["liquore", "2a1406"]],
	["^rosolio", "", [], "", &"piatto", ["liquore", "d8d048"]],
	["^amaretti$", "", [], "", &"piatto", ["mucchio", "tondo", 15, "c98a40"]],
	["^biscotti", "", [], "", &"piatto", ["mucchio", "bislungo", 13, "d49a48"]],
	["^ricciarelli", "", [], "", &"piatto", ["ricciarelli"]],
	["^cavallucci", "", [], "", &"piatto", ["mucchio", "tondo", 13, "e0c08a"]],
	["^taralli", "", [], "", &"piatto", ["mucchio", "anello", 13, "d8a04a"]],
	["^cotognata$", "", [], "", &"piatto", ["mucchio", "quadro", 12, "b0500c"]],
	["^cipolline", "", [], "", &"piatto", ["mucchio", "tondo", 20, "b86a24"]],
	["^cuddhura", "", [], "", &"piatto", ["cuddhura"]],
	["^cappelletti", "", [], "", &"coccio", ["cappelletti"]],
	["^minestrone$", "", [], "", &"coccio", ["minestrone"]],
	["^pesce lesso$", "", [], "", &"piatto", ["pesce"]],
	["^frittata di cipolle$", "", [], "", &"piatto", ["frittata", "cipolla_cotta", 14]],
	["^frittata di spinaci$", "", [], "", &"piatto", ["frittata", "foglia_cotta", 9]],
	["^ossobuco$", "", [], "", &"piatto", ["ossobuco"]],
	# il riso e gli altri ingredienti che danno il nome, sennò restava il mucchio col pomodoro
	["^risotto coi piselli$", "e6d8a0", [[&"riso", 130, 1.2], [&"pisello", 40, 1.1]], "formaggio", &"piatto", ["foto"]],
	["^risotto coi funghi$", "d8c088", [[&"riso", 130, 1.2], [&"fungo", 13, 1.0]], "formaggio", &"piatto", ["foto"]],
	["^risotto al pomodoro$", "d8703c", [[&"riso", 150, 1.2], [&"basilico", 3, 0.6]], "formaggio", &"piatto", ["foto"]],
	["^funghi in umido$", "8a4420", [[&"fungo", 24, 1.2], [&"pomodoro", 3, 0.6]], "prezzemolo", &"piatto", ["foto"]],
	["^melanzane in umido$", "", [], "", &"piatto", ["melanzane"]],
	["^patate sauté$", "", [], "", &"piatto", ["patate"]],
	["^crocchette", "", [], "", &"piatto", ["crocchette"]],
	["^fagiolini", "e6c454", [[&"fagiolino", 40, 1.0]], "", &"piatto", ["foto"]],
	["^tagliatelle verdi$", "", [[&"nido_spaghetti", 9, 1.15, "90b050"]], "formaggio", &"piatto", ["foto"]],
	["^pappardelle", "7a3414", [[&"nido_spaghetti", 7, 1.25], [&"carne", 3, 0.7], [&"ragu", 26, 0.9]], "", &"piatto", ["foto"]],
	["^passatelli", "c99a3a", [[&"maccherone", 34, 0.75]], "", &"coccio", ["foto"]],
	["^minestra di pangrattato$", "c99a3a", [[&"grano", 110, 1.1]], "prezzemolo", &"coccio", ["foto"]],
	["^zuppa di lenticchie$", "6e4220", [[&"cappero", 100, 1.15, "b0743c"], [&"sedano", 3, 0.4]], "olio", &"coccio", ["foto"]],
	["^cardi in teglia$", "e0bc50", [[&"sedano", 15, 1.1]], "formaggio", &"coccio", ["foto"]],
	["^insalata russa$", "eee2a8", [[&"pisello", 24, 1.1], [&"carota", 10, 0.7], [&"patata", 9, 0.65]], "", &"piatto", ["foto"]],
	["^pollo alla marengo$", "c8902c", [[&"carne", 6, 1.15]], "prezzemolo", &"piatto"],
	["^stracotto", "6a2e12", [[&"carne", 4, 1.35], [&"carota", 5, 0.8], [&"sedano", 3, 0.5]], "", &"piatto"],
	["^scaloppine", "8a5020", [[&"fettina", 5, 1.2, "b87a48"]], "prezzemolo", &"piatto", ["foto"]],
	["^triglie alla livornese$", "a82c14", [[&"triglia", 4, 1.7]], "prezzemolo", &"piatto", ["foto"]],
	["pasticciott", "", [[&"pasticciotto", 2, 1.55], [&"pasticciotto_aperto", 1, 1.55]], "", &"piatto"],
	["pittul", "", [[&"pittula", 9, 0.9]], "", &"piatto"],
	["fris", "", [[&"frisa", 1, 1.0], [&"pomodoro", 8, 0.9]], "olio", &"piatto"],
	["mustazz", "", [[&"mustazzolo", 11, 1.0]], "", &"piatto"],
	["(ciceri|tria\\b)", "b47c2c", [[&"ceci", 64, 1.35], [&"tria", 13, 1.15], [&"tria_fritta", 9, 1.2]], "olio", &"coccio"],
	["fav.*pane", "d8c46c", [[&"pane", 1, 1.0], [&"foglia_cotta", 14, 0.75]], "olio", &"coccio"],
	["fav", "d8c46c", [[&"foglia_cotta", 20, 0.8]], "olio", &"coccio"],
	["sagn", "8e1f0e", [[&"sagna_arco", 11, 1.0], [&"sagna_cappio", 10, 1.0], [&"pomodoro_scoppiato", 6, 0.65], [&"basilico", 2, 0.7]], "formaggio", &"piatto"],
	["gnocch", "a8341a", [[&"gnocchi", 20, 0.95]], "formaggio", &"piatto"],
	# con le cime di rapa sono verdi e senza pomodoro: olio, niente formaggio
	["orecchiett.*rapa", "", [[&"orecchietta", 38, 1.38], [&"foglia_cotta", 7, 0.66], [&"cima", 6, 0.95], [&"peperoncino", 8, 1.0]], "olio", &"piatto"],
	["orecchiett", "a8341a", [[&"orecchietta", 26, 0.95]], "formaggio", &"piatto"],
	["grano", "", [[&"grano", 170, 1.0], [&"ceci", 16, 1.0], [&"peperone", 10, 0.8]], "prezzemolo", &"coccio"],
	["zuppa di ceci", "b7843a", [[&"ceci", 46, 1.0], [&"pomodoro", 3, 0.7], [&"sedano", 3, 0.5]], "olio", &"coccio"],
	["crema di melanzane", "8d7a45", [[&"pane", 1, 0.8], [&"pomodoro", 4, 0.6], [&"basilico", 2, 0.6]], "olio", &"piatto"],
	["^carciofi fritti$", "", [[&"carciofo_fritto", 22, 1.2]], "", &"piatto", ["limoni"]],
	["carciof.*agrodolce", "", [[&"carciofo", 12, 1.15]], "zucchero", &"piatto"],
	# la carne macinata arriva in polpette, il brodo ripieno con le polpettine: senza queste righe cadevano
	# nel «mucchio di quello che si nomina» e in tavola c'erano le cosce
	["polpett", "a8341a", [[&"polpetta", 13, 1.0]], "formaggio", &"piatto"],
	["brodo ripieno", "c99a3a", [[&"polpetta", 16, 0.55], [&"sedano", 4, 0.45]], "prezzemolo", &"coccio"],
	["^brodo( di carne)?$", "c99a3a", [[&"sedano", 5, 0.55]], "prezzemolo", &"coccio"],
	["cacciucco", "a8341a", [[&"pesce", 3, 1.6], [&"triglia", 3, 1.35], [&"seppia", 6, 1.0], [&"gambero", 4, 1.2]], "", &"coccio", ["foto"]],
	["sugo di carne", "3c1806", [], "", &"coccio"],  # passato al setaccio: scuro e liscio
	["(maccheron|pizzarieddh|pasticcio di macch)", "8e1f0e", [[&"maccherone", 62, 1.05], [&"ragu", 42, 1.1]], "formaggio", &"piatto"],
	["spinaci", "2c4a14", [[&"foglia_cotta", 22, 0.75]], "formaggio", &"piatto"],
	# il coniglio con le patate sta nel suo letto di cipolla al vino rosso
	["coniglio.*patat", "6e2c14", [[&"carne", 5, 1.0], [&"cipolla_cotta", 16, 1.1], [&"patata_rosolata", 9, 0.95]], "", &"piatto"],
	["agnello.*patat", "", [[&"carne", 5, 1.05], [&"patata_rosolata", 10, 1.0], [&"pomodoro", 5, 0.75]], "", &"piatto"],
	# dolci, minestre e secondi che cadevano nel mucchio generico: in tavola c'era un disco di sugo rosso
	["purc?edd", "", [[&"purceddhruzzo", 109, 0.5]], "confettini", &"piatto"],  # la piramide di Natale
	["composta", "c4702e", [[&"spicchio_cotogna", 18, 1.1]], "", &"coccio"],
	["acetosa", "6f8426", [[&"crostino", 14, 0.42]], "", &"coccio"],
	["pasta e fagi", "8e5a30", [[&"fagiolo", 26, 1.1], [&"ditalino", 24, 1.1]], "", &"coccio"],
	["fagi(uo|o)li\\b", "8e5a30", [[&"fagiolo", 30, 1.15], [&"crostino", 10, 0.42]], "", &"coccio"],
	# prima della bistecca: anche il baccalà si fa «alla fiorentina»
	["baccal", "a8341a", [[&"baccala", 4, 1.55]], "", &"piatto"],
	["(fiorentina|bistecca)", "", [[&"bistecca", 1, 1.25]], "", &"piatto"],
	["risotto.*milanese", "e3ad1e", [[&"riso", 150, 1.2]], "formaggio", &"piatto"],
	["piselli alla francese", "7fa032", [[&"pisello", 90, 1.0], [&"cipolla_cotta", 4, 0.6]], "", &"coccio"],
	["cavolo nero", "33521c", [[&"foglia_cotta", 12, 0.8]], "", &"piatto"],
	["vitello tonnato", "", [], "", &"piatto", ["tonnato"]],
	["uova strapazzate", "e8b93a", [], "", &"piatto"],
	["spaghetti", "", [[&"nido_spaghetti", 9, 1.15], [&"pomodoro", 7, 0.5]], "", &"piatto"],
	# i classici senza foto, che in tavola arrivavano come un disco qualunque
	["zeppol", "", [[&"zeppola", 4, 1.0]], "zucchero", &"piatto"],
	["tiella.*riso", "e6cd8a", [[&"riso", 160, 1.1], [&"patata_gratinata", 13, 1.15], [&"cozza", 9, 0.95], [&"pomodoro", 5, 0.55]], "formaggio", &"coccio"],
	["rustico", "", [[&"rustico", 2, 1.2]], "", &"piatto"],
	["scattarisciat", "8a2410", [[&"pomodoro_scoppiato", 20, 1.05], [&"cipolla_cotta", 7, 0.8], [&"cappero", 16, 1.0]], "olio", &"coccio"],
]
## Quello che in tavola arriva sempre cotto: nel piatto e sulla paletta si usa la maglia di dopo il fuoco
## La piramide dei purceddhruzzi: [quanti, raggio, quota] di ogni giro, dal basso; fuori la buccia, dentro il ripieno senza buchi
const PIRAMIDE := [
	[22, 0.08, 0.012], [13, 0.055, 0.013], [6, 0.029, 0.014], [18, 0.066, 0.028], [10, 0.042, 0.029], [3, 0.016, 0.03],
	[13, 0.05, 0.044], [6, 0.024, 0.045], [9, 0.034, 0.06], [3, 0.012, 0.06], [5, 0.019, 0.075], [1, 0.0, 0.089]]
const PASTA := [&"sagna_arco", &"sagna_cappio", &"orecchietta", &"maccherone", &"gnocchi"]
const COTTI := {&"carne": &"carne_cotta", &"baccala": &"baccala_fritto", &"carciofo": &"carciofo_cotto", &"purceddhruzzo": &"pittula", &"crostino": &"patata_rosolata"}
## sopra → [istruzione, colore dei granelli, misura]
const SOPRA := {
	"olio": ["Ora un filo d'olio: disegna in tondo", Color(0.86, 0.7, 0.1), Vector3(0.0075, 0.003, 0.0075)],
	"formaggio": ["Ora una bella grattata: disegna in tondo", Color("fbf3d8"), Vector3(0.009, 0.0025, 0.0028)],
	"prezzemolo": ["Ora il prezzemolo: disegna in tondo", Color("2f6416"), Vector3(0.0062, 0.0011, 0.0042)],
	"zucchero": ["Ora una punta di zucchero: disegna in tondo", Color("ffffff"), Vector3(0.0035, 0.003, 0.0035)],
	"confettini": ["Ora i confettini: disegna in tondo", Color("ffffff"), Vector3(0.0065, 0.005, 0.0065)],
}
const CONFETTINI := [Color("c8282d"), Color("f6f1e6"), Color("2f6fb5"), Color("e8b21c"), Color("3f8a3a")]
## per un piatto che non è in elenco: che cosa si vede sopra, per ogni cibo nominato [quanti, grandezza]
const A_PEZZI := {&"fave": [24, 1.0], &"ceci": [30, 1.0], &"cicoria": [5, 0.6], &"carne": [4, 0.9], &"patata": [8, 0.9],
	&"pomodoro": [7, 0.8], &"peperone": [9, 0.9], &"cipolla": [12, 1.0], &"carciofo": [10, 1.0], &"orecchietta": [24, 0.95],
	&"basilico": [3, 0.6], &"alloro": [1, 0.8], &"pesce": [5, 1.0], &"triglia": [4, 1.0],
	&"baccala": [6, 1.1], &"polpo": [9, 1.0], &"seppia": [12, 1.0], &"gambero": [9, 1.0], &"cozza": [12, 1.0]}


## La riga di PIATTI: conta il nome della ricetta, se no le parole del passo; per un piatto che non si conosce,
## un mucchio del colore di quello che si nomina, con sopra i cibi nominati
static func riga_di(nome: String, testo: String, ingredienti: String) -> Array:
	for t: String in [nome, testo]:
		for r: Array in PIATTI:
			if Cibo.dice(t, r[0]):
				return r
	var nominati := Cibo.quali("%s, %s, %s" % [nome, testo, ingredienti], A_PEZZI.keys())
	var tutto := "%s %s %s" % [nome, testo, ingredienti]
	var colore := "b9522a" if Cibo.dice(tutto, "(pomodor|passata|conserva|sugo)") else ""  # senza pomodoro niente rosso
	var primo: StringName = Cibo.primo([testo, nome, ingredienti], [&"fave", &"ceci", &"cicoria", &"carne", &"patata"])
	colore = {&"fave": "cfae52", &"ceci": "cda45a", &"cicoria": "667026", &"carne": "8a4a2c", &"patata": "dfb95e"}.get(primo, colore)
	if Cibo.dice(testo + " " + nome, "(dolc|crema|zucchero)"):
		colore = "e2b25c"
	# lesso, al cartoccio, fritto, alla brace, a carpaccio: nel piatto asciutto, senza il mucchio di sugo
	if Cibo.dice(nome, "(cartoccio|carpaccio|lesso\\b|brace|fritt)"):
		colore = ""
	var cibi: Array = []
	for n in nominati.slice(0, 3):
		cibi.append([n, A_PEZZI[n][0], A_PEZZI[n][1]])
	if colore == "" and cibi.is_empty():
		colore = "d2a45c"  # qualcosa nel piatto ci deve stare
	return ["", colore, cibi, "", &"piatto"]  # l'olio solo se il passo lo dice (vedi impiatta.gd)


## cose che nessun piatto di qui sa mostrare: con questi nomi in tavola si porta la foto anche se la riga c'è
## (le orecchiette col polpo senza polpo, il riso con le fave fatto crema)
const SOLO_IN_FOTO := "(mustazz|pesce|polp[oi]\\b|sepp|ricci di mare|frutti di mare|gamber|cozz|asparag|riso\\b|frittata|pasticcio di macch|olive|budino|latte br|composta|acetosa|fagi(uo|o)li|uova strapazzate|fiorentina|bistecca|milanese|alla francese|cavolo nero|tonnato|zeppol|rustico|scattarisciat)"


## Vero solo se il piatto in tre dimensioni è davvero quello della ricetta (riga di PIATTI dal nome); per tutte le
## altre il mucchio generico sembrava un disco di sugo: in tavola si porta la foto
static func ha_il_suo_piatto(r: Dictionary) -> bool:
	var titolo := str(r.get("titolo", "")).to_lower()
	var riga := riga_di(titolo, "", "")
	# col sesto campo (forme di portata_forme.gd, o ["foto"]) il piatto serve alla nonna e al passo «servi»:
	# «In tavola» mostra la foto, più bella
	return riga[0] != "" and riga.size() < 6 and not Cibo.dice(titolo, SOLO_IN_FOTO)


## La riga del piatto finito di una ricetta: la stessa per «In tavola» e per il piatto che porta la nonna
static func riga_finita(r: Dictionary) -> Array:
	var nomi := PackedStringArray()
	for i: Dictionary in r.get("ingredienti", []):
		nomi.append(str(i.get("nome", "")))
	var riga := riga_di(str(r.get("titolo", "")).to_lower(), "", ", ".join(nomi).to_lower())
	if str(r.get("categoria", "")) == "dolci" and riga[0] == "":
		riga[1] = "e2b25c"
		riga[3] = "zucchero"
	return riga


# ---------------------------------------------------------------- le stoviglie


static func _smalto_dipinto() -> StandardMaterial3D:
	var m := Forme.materiale(Color.WHITE, 0.2)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Il raggio e la quota del punto `i` di una sagoma campionata fitta, per dipingerla a fasce
static func _fitta(punti: Array, passo: float = 0.0028) -> Array:
	var s: Array = []
	for i in punti.size() - 1:
		var a: Vector2 = punti[i]
		var b: Vector2 = punti[i + 1]
		var n := maxi(1, ceili(a.distance_to(b) / passo))
		for k in n:
			s.append(a.lerp(b, float(k) / n))
	s.append(punti[punti.size() - 1])
	return s


## Il piatto di maiolica: fondo color latte, filo ocra, fioretti blu e verdi sulla tesa, orlo cobalto
static func _maiolica(padre: Node3D, sotto: bool) -> void:
	var sagoma := _fitta([Vector2(0.001, 0.006), Vector2(0.098, 0.0065), Vector2(0.12, 0.016), Vector2(0.14, 0.0255), Vector2(0.162, 0.029), Vector2(0.169, 0.026)])
	var tinta := func(i: int, a: float) -> Color:
		var r: float = (sagoma[i] as Vector2).x
		var c := Color("f4ecd9").darkened(0.035 * absf(sin(r * 900.0 + a * 5.0)))
		if r > 0.157:
			return Color("1d477e")
		if r > 0.146 and r < 0.151:
			return Color("cf8d22")
		if r > 0.104 and r < 0.109:
			return Color("1d477e")
		if r > 0.119 and r < 0.14:
			var petalo := cos(a * 14.0)
			var dentro := 1.0 - absf(r - 0.1295) / 0.0105
			if petalo > 1.0 - dentro * 0.75:
				return Color("24558f")
			if cos(a * 14.0 + PI) > 0.93 and dentro > 0.55:
				return Color("4f7a3a")
		return c
	Forme.pezzo(padre, Forme.tornio(sagoma, 112, tinta), _smalto_dipinto())
	if sotto:
		Forme.pezzo(padre, Forme.tornio([Vector2(0.001, -0.007), Vector2(0.09, -0.007), Vector2(0.135, 0.01), Vector2(0.169, 0.026)], 56), Forme.smalto())


## La scodella di coccio: fuori terra rossa, dentro invetriata color miele con il filo chiaro sotto l'orlo
static func _coccio(padre: Node3D) -> void:
	var dentro := _fitta([Vector2(0.001, 0.008), Vector2(0.085, 0.01), Vector2(0.125, 0.028), Vector2(0.146, 0.052), Vector2(0.158, 0.058)], 0.004)
	var tinta := func(i: int, a: float) -> Color:
		var r: float = (dentro[i] as Vector2).x
		var macchia := absf(sin(a * 7.0 + r * 260.0) * sin(a * 3.0 - r * 140.0))
		if r > 0.152:
			return Color("6e2f17")
		if r > 0.137 and r < 0.143:
			return Color("ecdcb2")
		return Color("a85a26").lerp(Color("8a3f1a"), macchia)
	Forme.pezzo(padre, Forme.tornio(dentro, 72, tinta), _smalto_dipinto())
	Forme.pezzo(padre, Forme.tornio([Vector2(0.001, -0.008), Vector2(0.085, -0.008), Vector2(0.13, 0.012), Vector2(0.158, 0.046), Vector2(0.163, 0.056), Vector2(0.158, 0.058)], 56), Forme.coccio())


## `sotto`: la pancia del piatto di maiolica, che guardando di sbieco dall'alto non si vede mai (un disegno in più)
static func stoviglia(padre: Node3D, quale: StringName, sotto: bool = true) -> void:
	if quale == &"coccio":
		_coccio(padre)
	else:
		_maiolica(padre, sotto)


# ---------------------------------------------------------------- il cibo


## Quota della superficie del mucchio a distanza `r` dal centro (senza mucchio: il fondo del piatto)
static func su(riga: Array, r: float) -> float:
	if riga[0] == "purc?edd":  # il fianco della piramide: sommata l'alzata dei condimenti (0,022) sfiora le palline
		return maxf(-0.015, 0.08 - r * 0.96)
	if a_mucchio(riga):  # la pasta fa il mucchio: il condimento si posa sui pezzi
		return maxf(0.006, 0.027 - r * r * 3.0)
	if str(riga[1]) == "":
		return 0.012 if riga[4] == &"coccio" else 0.008
	if riga[4] == &"coccio":
		return 0.043 - r * r * 0.7
	return maxf(0.008, 0.048 - r * r * 4.6)


## Vero se nel piatto il colmo lo fa il cibo (la pasta, una sull'altra) e il sugo è solo il fondo che si intravede
static func a_mucchio(riga: Array) -> bool:
	return riga[4] == &"piatto" and (riga[2] as Array).any(func(c: Array) -> bool: return c[0] in PASTA)


## La grana del sugo di quel colore, come gli argomenti di `Forme.tessitura` (la prepara in anticipo anche scalda.gd)
static func grana_fondo(esadecimale: String) -> Array:
	var colore := Color(esadecimale)
	return ["cibo" + esadecimale, colore.darkened(0.13), colore.lightened(0.14), Vector2.ONE, 0.08, 128]


## Il cibo nel piatto. Rende {"fondo": il mucchio o il sugo (o null), "materiale": il suo, "pezzi": i mucchi}
static func porzione(padre: Node3D, riga: Array) -> Dictionary:
	var fondo: MeshInstance3D = null
	var m: StandardMaterial3D = null
	if riga[0] == "composta":  # sciroppo: liscio, lucido e trasparente, non un fondo a grani
		m = Forme.materiale(Color(0.8, 0.42, 0.06, 0.62), 0.04)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var piano: Array = [Vector2(0.134, 0.03), Vector2(0.128, 0.0345), Vector2(0.1, 0.035), Vector2(0.05, 0.0355), Vector2(0.001, 0.0355)]
		fondo = Forme.pezzo(padre, Forme.tornio(piano, 56), m)
	elif str(riga[1]) != "":
		m = Forme.materiale(Color.WHITE, 0.25 if riga[4] == &"coccio" else 0.75)  # in scodella è brodo, nel piatto niente specchio
		m.albedo_texture = Forme.tessitura.callv(grana_fondo(str(riga[1])))
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 6.0
		var mucchio: Array = [Vector2(0.104, 0.006), Vector2(0.095, 0.015), Vector2(0.082, 0.022), Vector2(0.064, 0.031), Vector2(0.046, 0.039), Vector2(0.03, 0.044), Vector2(0.015, 0.047), Vector2(0.001, 0.048)]
		if riga[4] == &"coccio":  # nella scodella è quasi piatto, liquido
			mucchio = [Vector2(0.134, 0.03), Vector2(0.12, 0.033), Vector2(0.09, 0.033), Vector2(0.06, 0.036), Vector2(0.03, 0.036), Vector2(0.001, 0.037)]
		if riga[0] == "tiella.*riso":  # al forno: asciutta, non in brodo
			m.roughness = 0.75
		if a_mucchio(riga):
			mucchio = [Vector2(0.092, 0.006), Vector2(0.082, 0.01), Vector2(0.06, 0.013), Vector2(0.035, 0.015), Vector2(0.015, 0.016), Vector2(0.001, 0.016)]
		fondo = Forme.pezzo(padre, Forme.grumi(Forme.tornio(mucchio, 44), 0.003 if a_mucchio(riga) else 0.006), m)
	if riga.size() > 5:
		PortataForme.metti(padre, riga[5])
	var pezzi: Array[MultiMeshInstance3D] = []
	for c: Array in riga[2]:
		pezzi.append(_metti(padre, riga, c[0], c[1], c[2], fondo, pezzi.size()))
		if c.size() > 3:  # lo stesso pezzo d'altro colore (tagliatelle verdi, lenticchie)
			var tinto := Cibo.materiale(0.6).duplicate() as StandardMaterial3D
			tinto.vertex_color_use_as_albedo = false
			tinto.albedo_color = Color(str(c[3]))
			pezzi[-1].material_override = tinto
	return {"fondo": fondo, "materiale": m, "pezzi": pezzi}


## I pezzi del piatto, ognuno dove starebbe: la frisa sotto, la verdura di lato, il resto a mucchio
static func _metti(padre: Node3D, riga: Array, nome: StringName, quanti: int, grandezza: float, fondo: MeshInstance3D, gia: int) -> MultiMeshInstance3D:
	var n := Cibo.mucchio(padre, COTTI.get(nome, nome), quanti)
	var mm := n.multimesh
	for i in quanti:
		var k := sqrt((i + 0.5) / quanti)
		var a := i * 2.39996 + 0.35 * Cibo.caso(i, 21)
		# gli strati del mucchio: un pezzo in basso, uno a metà, uno in cima
		var strato := (i % 3) / 2.0
		var largo := 0.082
		var dove := Vector3(cos(a) * largo * k, 0, sin(a) * largo * k)
		var base := Basis(Vector3.UP, i * 4.1) * Basis(Vector3.RIGHT, sin(i * 5.3) * 0.28)
		dove.y = su(riga, largo * k) + 0.004 + 0.0018 * (i % 3)
		match nome:
			&"ceci", &"fagiolo":
				if riga[1] != "":  # a galla nel brodo, non annegati
					dove.y += 0.004
				if riga[0] == "(ciceri|tria\\b)":  # tanti: riempiono la scodella
					dove = Vector3(cos(a) * 0.102 * k, su(riga, 0.102 * k) + 0.005 + 0.01 * (1.0 - k) * strato, sin(a) * 0.102 * k)
			&"ditalino", &"crostino":
				# il secondo mucchio sta fra i pezzi del primo, non sopra
				dove = Vector3(cos(a + 2.0) * largo * k, dove.y + 0.004, sin(a + 2.0) * largo * k)
			&"sagna_arco", &"sagna_cappio":
				# nastri uno sull'altro, ognuno girato a caso: gli ultimi stanno più in alto e più al centro
				var su_quanto := float(i) / quanti
				var lontano := 0.046 * k * (1.0 - 0.45 * su_quanto)
				dove = Vector3(cos(a + gia) * lontano, 0.006 + 0.028 * su_quanto, sin(a + gia) * lontano)
				base = Basis(Vector3.UP, i * 2.39996 * 1.7 + gia * 1.9) * Basis(Vector3.RIGHT, 0.14 * Cibo.caso(i, 25)) * Basis(Vector3.BACK, 0.14 * Cibo.caso(i, 26))
				mm.set_instance_color(i, Color.WHITE if i % 4 else Color(1.0, 0.86, 0.72))
			&"orecchietta":
				if riga[0] == "orecchiett.*rapa":
					# a cupola, qualcuna col cavo in su e qualcuna rovesciata
					var lontano := 0.083 * k
					dove = Vector3(cos(a) * lontano, 0.008 + (0.024 * (1.0 - k * k)) * strato, sin(a) * lontano)
					var rovescia := PI if i % 5 == 2 else 0.0
					base = Basis(Vector3.UP, i * 4.1) * Basis(Vector3.RIGHT, rovescia + 0.45 * Cibo.caso(i, 25)) * Basis(Vector3.BACK, 0.4 * Cibo.caso(i, 26))
					dove.y += 0.008 if rovescia != 0.0 else 0.0
			&"maccherone":
				var lontano := 0.082 * k
				dove = Vector3(cos(a) * lontano, 0.008 + (0.024 * (1.0 - k * k)) * strato, sin(a) * lontano)
				base = Basis(Vector3.UP, i * 4.1) * Basis(Vector3.BACK, 0.3 * Cibo.caso(i, 25))
			&"ragu":  # nel mezzo, sopra i maccheroni
				dove = Vector3(cos(a) * 0.042 * k, 0.037 + 0.017 * (1.0 - k * k), sin(a) * 0.042 * k)
			&"cima":  # in cima, dove si vede
				dove = Vector3(cos(a + 0.9) * 0.046 * k, 0.033 + 0.012 * (1.0 - k * k), sin(a + 0.9) * 0.046 * k)
				base = Basis(Vector3.UP, i * 2.6) * Basis(Vector3.RIGHT, 0.25 * Cibo.caso(i, 25))
			&"peperoncino":
				dove = Vector3(cos(a + 2.2) * 0.068 * k, 0.04 + 0.01 * (1.0 - k * k), sin(a + 2.2) * 0.068 * k)
			&"foglia_cotta":
				base = Basis(Vector3.UP, i * 2.6) * Basis(Vector3.RIGHT, 0.3 * Cibo.caso(i, 25))
				if riga[0] == "orecchiett.*rapa":  # fra le orecchiette
					dove = Vector3(cos(a + 1.7) * 0.058 * k, 0.022 + 0.016 * (1.0 - k * k) + 0.002 * (i % 3), sin(a + 1.7) * 0.058 * k)
				elif riga[0] == "spinaci" or riga[0] == "cavolo nero":
					dove = Vector3(cos(a) * 0.07 * k, su(riga, 0.07 * k) - 0.002 + 0.008 * strato, sin(a) * 0.07 * k)
				else:  # accanto alla crema di fave, in un mucchio da una parte
					dove = Vector3(0.05 + cos(a) * 0.042 * k, su(riga, 0.05) + 0.002 + 0.016 * (1.0 - k) * strato, -0.024 + sin(a) * 0.052 * k)
			&"basilico":
				if riga[0] == "sagn":
					dove = Vector3(-0.012 + 0.03 * i, 0.047, 0.006 - 0.012 * i)
			&"pomodoro_scoppiato":
				if riga[0] == "sagn":
					dove = Vector3(cos(a + 0.4) * 0.066 * k, 0.026 + 0.012 * (1.0 - k), sin(a + 0.4) * 0.066 * k)
			&"tria":
				if riga[4] == &"coccio":  # fra i ceci, di piatto
					dove = Vector3(cos(a + 1.1) * 0.095 * k, su(riga, 0.095 * k) + 0.008 + 0.0025 * (i % 3), sin(a + 1.1) * 0.095 * k)
					base = Basis(Vector3.UP, i * 2.6) * Basis(Vector3.RIGHT, 0.2 * Cibo.caso(i, 25))
					mm.set_instance_color(i, Color(1.0, 0.88, 0.62))
			&"tria_fritta":
				# i riccioli croccanti stanno in cima, raccolti nel mezzo
				dove = Vector3(cos(a) * 0.05 * k, su(riga, 0.05 * k) + 0.013 + 0.003 * (i % 2), sin(a) * 0.05 * k)
			&"frisa":
				dove = Vector3(0, 0.022, 0)
				base = Basis.IDENTITY
			&"pane":
				dove = Vector3(0, 0.014, 0)
				base = Basis(Vector3.UP, 0.4)
				if riga[4] == &"coccio":
					dove = Vector3(-0.055, 0.042, 0.02)
					base = Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.18)
				if fondo and riga[4] != &"coccio":
					fondo.scale = Vector3(0.56, 0.85, 0.56)
					fondo.position.y = 0.012
			&"pasticciotto":
				# due interi dietro, quello spezzato davanti: la crema si deve vedere
				dove = Vector3(-0.056 + i * 0.11, 0.0072, -0.03 - i * 0.014)
				base = Basis(Vector3.UP, 0.55 - i * 1.25)
			&"pasticciotto_aperto":
				dove = Vector3(0.0, 0.0074, 0.056)
				base = Basis(Vector3.UP, PI / 2.0 - 0.32)
			&"bistecca":
				dove = Vector3(0, su(riga, 0.0) + 0.012, 0)
				base = Basis(Vector3.UP, 0.5)
			&"purceddhruzzo":
				# a piramide, come si portano a Natale, lucidi di miele
				var g := 0
				var j := i
				while j >= PIRAMIDE[g][0]:
					j -= int(PIRAMIDE[g][0])
					g += 1
				var lato: float = PIRAMIDE[g][1] + 0.0025 * Cibo.caso(i, 24)
				var ang: float = j * TAU / PIRAMIDE[g][0] + g * 0.7 + 0.1 * Cibo.caso(i, 29)
				dove = Vector3(cos(ang) * lato, PIRAMIDE[g][2] + 0.0025 * Cibo.caso(i, 30), sin(ang) * lato)
				base = Basis(Vector3.UP, i * 4.1) * Basis(Vector3.RIGHT, Cibo.caso(i, 23) * 0.9)
				mm.set_instance_color(i, Color(1.0, 0.76, 0.4).darkened(0.14 * absf(Cibo.caso(i, 28))))
			&"pittula":
				# il mucchio delle pittule: sei sotto, tre sopra
				var giu := i < 6
				var ang := i * TAU / (6.0 if giu else 3.0) + 0.3 * Cibo.caso(i, 22)
				dove = Vector3(cos(ang), 0, sin(ang)) * (0.056 if giu else 0.026) + Vector3(0, 0.026 if giu else 0.058, 0)
				base = Basis(Vector3.UP, i * 4.1) * Basis(Vector3.RIGHT, Cibo.caso(i, 23) * 0.7)
			&"pomodoro":
				if gia > 0:
					dove = Vector3(cos(a) * 0.052 * k, su(riga, 0.052 * k) + 0.014, sin(a) * 0.052 * k)
					if riga[0] == "fris":
						dove.y = 0.047
			&"cipolla_cotta":
				# stufata: sta adagiata nel sugo, non in piedi
				dove.y = su(riga, largo * k) + 0.0012
				base = Basis(Vector3.UP, i * 4.1)
			&"cicoria":
				# le foglie di lato, come si servono
				dove = Vector3(0.048 + 0.012 * sin(i * 2.0), su(riga, 0.05) + 0.004 + 0.0022 * i, -0.05 + i * 0.013)
				base = Basis(Vector3.UP, 1.1 + 0.6 * sin(i * 3.0))
			&"carne":
				var ang := i * TAU / quanti + 0.6
				dove = Vector3(cos(ang) * 0.044, 0.028, sin(ang) * 0.044)
				base = Basis(Vector3.UP, -ang + 0.5 * Cibo.caso(i, 27))  # l'osso guarda in fuori
			&"patata", &"patata_rosolata":
				dove = Vector3(cos(a) * (0.03 + 0.062 * k), 0.018 + 0.002 * (i % 3), sin(a) * (0.03 + 0.062 * k))
			&"zeppola":
				# quattro in cerchio, diritte: si vedono la crema e l'amarena
				var ang := i * TAU / quanti + 0.45
				dove = Vector3(cos(ang) * 0.052, su(riga, 0.052) + 0.007, sin(ang) * 0.052)
				base = Basis(Vector3.UP, i * 1.7)
			&"rustico":
				dove = Vector3(-0.052 + i * 0.106, su(riga, 0.05), -0.016 + i * 0.038)
				base = Basis(Vector3.UP, i * 1.9)
			&"riso":
				dove = Vector3(cos(a) * 0.104 * k, su(riga, 0.104 * k) - 0.002 + 0.0012 * (i % 3), sin(a) * 0.104 * k)
				base = Basis(Vector3.UP, i * 2.9)
			&"patata_gratinata":
				# due giri di fette accavallate
				var fuori := i < 8
				var ang := i * TAU / (8.0 if fuori else 5.0) + (0.0 if fuori else 0.4)
				dove = Vector3(cos(ang), 0, sin(ang)) * (0.074 if fuori else 0.03) + Vector3(0, su(riga, 0.06) + 0.004 + 0.0012 * (i % 3), 0)
				base = Basis(Vector3.UP, -ang + 0.3 * Cibo.caso(i, 27)) * Basis(Vector3.BACK, 0.12)
			&"cozza":
				if riga[0] == "tiella.*riso":  # infilate fra le patate, col frutto in su
					var ang := i * TAU / quanti + 0.25
					var lontano := 0.052 + 0.034 * (i % 2)
					dove = Vector3(cos(ang) * lontano, su(riga, lontano) + 0.012, sin(ang) * lontano)
					base = Basis(Vector3.UP, -ang + 0.9 * Cibo.caso(i, 27))
		mm.set_instance_transform(i, Transform3D(base.scaled_local(Cibo.misura(i, 0.8) * grandezza), dove))
		if nome == &"pomodoro" and riga[0] == "agnello":
			mm.set_instance_color(i, Color(0.72, 0.6, 0.55))  # appassiti in forno
		elif nome == &"carciofo":
			# metà col taglio in su: si vedono le foglie una dentro l'altra
			var rovescio := PI if i % 3 == 0 else 0.0
			mm.set_instance_transform(i, Transform3D((base * Basis(Vector3.BACK, rovescio)).scaled_local(Cibo.misura(i, 0.8) * grandezza), dove))
		if nome in [&"pasticciotto", &"pasticciotto_aperto"]:
			# la cottura sta già nei colori della frolla: fra uno e l'altro solo un filo
			mm.set_instance_color(i, Cibo.tinta(i, 0.3))
	if nome == &"purceddhruzzo":
		var lucido := n.material_override.duplicate() as StandardMaterial3D
		lucido.roughness = 0.16
		lucido.metallic_specular = 0.75
		n.material_override = lucido
		# il miele colato ai piedi
		Forme.pezzo(padre, Forme.tornio([Vector2(0.102, 0.003), Vector2(0.095, 0.0056), Vector2(0.001, 0.0066)], 40), Forme.materiale(Color("b9741a"), 0.08))
	return n


## Il condimento già dato (per la tavola): olio a filo in una spirale larga, il resto a pioggia
static func condisci(padre: Node3D, riga: Array) -> void:
	var cosa := str(riga[3])
	# nell'agrodolce la punta di zucchero si è sciolta: in tavola i granelli bianchi parevano neve
	if not SOPRA.has(cosa) or riga[0] in ["carciof", "orecchiett.*rapa"]:
		return
	if cosa == "olio":
		_filo_olio(padre, riga)
		return
	var d: Array = SOPRA[cosa]
	var goccia := SphereMesh.new()
	goccia.radius = 0.5
	goccia.height = 1.0
	goccia.radial_segments = 6
	goccia.rings = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = goccia
	mm.use_colors = cosa == "confettini"
	mm.instance_count = 150
	var alza := 0.006 if (riga[2] as Array).is_empty() else 0.022
	for i in mm.instance_count:
		var k := sqrt((i + 0.5) / mm.instance_count) * 0.084
		var mucchietto := 0.0
		if cosa == "formaggio" and i % 4:  # la grattata fa il mucchietto nel mezzo, poco va in giro
			k *= 0.45
			mucchietto = 0.012 * (1.0 - k / 0.038)
		var dove := Vector3(cos(i * 2.39996), 0, sin(i * 2.39996)) * k + Vector3(Cibo.caso(i, 24), 0, Cibo.caso(i, 25)) * 0.008
		dove.y = su(riga, Vector2(dove.x, dove.z).length()) + alza + maxf(0.0, mucchietto) * absf(Cibo.caso(i, 28)) + 0.003 * absf(Cibo.caso(i, 26))
		var misura: Vector3 = d[2]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.3).scaled_local(misura), dove))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Forme.materiale(d[1], 0.6)
	if mm.use_colors:
		variopinti(mm, n.material_override)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.15, 0.4))
	padre.add_child(n)


## I confettini: ogni granello il suo colore (il materiale lo prende dall'istanza)
static func variopinti(mm: MultiMesh, mat: StandardMaterial3D) -> void:
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	for i in mm.instance_count:
		mm.set_instance_color(i, CONFETTINI[(i * 3 + i / 7) % CONFETTINI.size()])


## Il filo d'olio a crudo: un nastro sottile e lucido, versato a mano libera (né cerchi né perline)
static func _filo_olio(padre: Node3D, riga: Array) -> void:
	var alza := 0.004 if (riga[2] as Array).is_empty() else 0.02
	var asse := func(t: float) -> Vector3:
		# tre giri larghi e disuguali, come li fa il polso
		var p := Vector3((t - 0.5) * 0.11 + sin(t * 17.0 + 0.6) * 0.022, 0, sin(t * 11.0) * 0.024 + sin(t * 4.3 + 1.0) * 0.022)
		p.y = su(riga, Vector2(p.x, p.z).length()) + alza
		return p
	var traverso := func(t: float) -> Vector3:
		var lungo: Vector3 = asse.call(minf(1.0, t + 0.006)) - asse.call(maxf(0.0, t - 0.006))
		return Vector3(-lungo.z, 0, lungo.x).normalized() * (0.0003 + 0.0013 * sin(PI * t) * (1.0 + 0.6 * sin(t * 41.0)))
	var olio := Cibo.materiale(0.1).duplicate() as StandardMaterial3D
	olio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	olio.albedo_color = Color(1, 1, 1, 0.6)  # olio e non pasta: si vede quello che c'è sotto
	var n := Forme.pezzo(padre, Cibo.nastro(150, asse, traverso, Color("cfa514"), Color("a9820a")), olio)
	n.name = "FiloDOlio"
