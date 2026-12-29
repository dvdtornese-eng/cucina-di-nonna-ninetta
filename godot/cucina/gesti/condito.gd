extends RefCounted
## Ciò che si condisce: quando si sparge sale, formaggio o erbe il cibo è già lì, nel recipiente che dice il passo,
## e il condimento gli resta sopra.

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
	["(ciambell|buccellat)", &"piatto", "", [[&"frisa", 4, 0.56, Color(1.35, 1.28, 1.05)]]],
	["costolette", &"piatto", "", [[&"carne_cotta", 5, 1.0]]],
	["cotognata", &"pentola", ACQUA, []],
	["minestrone", &"pentola", "8c6a24", [[&"fagiolo", 16, 1.0], [&"cicoria", 4, 0.45], [&"riso", 90, 1.3]]],
	["ossobuco", &"pentola", "8a3a18", [[&"carne_cotta", 4, 1.2]]],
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


## La riga di quello che c'è già, o vuota se il passo non condisce niente. Per una ricetta fuori elenco valgono i cibi
## che si nominano: se non ce n'è nessuno la riga resta senza nome e senza cibi (un fondo e basta).
static func per(passo: Dictionary, nome: String, ingredienti: String) -> Array:
	if str(passo.get("azione", "")) != "sprinkle":
		return []
	for r: Array in PRONTI:
		if Cibo.dice(nome, r[0]):
			return r
	var testo := str(passo.get("testo", "")).to_lower()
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
	var pentola: bool = riga[1] == &"pentola"
	if not pentola:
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
		var livello := 0.03 if riga[2] == ACQUA else 0.024
		var disco := Forme.tornio([Vector2(0.108, 0.0), Vector2(0.07, 0.001), Vector2(0.001, 0.0015)], 40)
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
	var raggio := 0.082 if pentola else 0.075 * PIATTO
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
