extends RefCounted
## Le mani della nonna nei gesti: una mano e un avambraccio fatti per i primi piani (cucina/mano/, col colore della sua
## pelle e la sua manica rimboccata), messi in posa una volta sola muovendo le dita e tenuti come maglie ferme.
## La maglia ha il polso in origine, le dita verso -Z e il dorso verso +Y; il pollice della destra sta a -X.

const MODELLO := "res://cucina/mano/mano.res"  ## la destra; la sinistra è la stessa allo specchio
const MATERIALE := "res://cucina/mano/mano.tres"
const SCALA := 0.9  ## un poco meno della nonna nel mondo (0,979): così da vicino non paiono enormi
const DITA := ["Thumb", "Index", "Middle", "Ring", "Pinky"]

## Le pose: per dito [piega alle tre nocche, apertura] in gradi, a partire dalla mano rilassata (dita già un poco curve e
## larghe). Il pollice ha in più `pollice`, che lo abbassa, e `opposto`, che lo porta sotto il palmo di fronte alle dita.
const POSE := {
	&"piatta": {"Index": [-8, -8, -6, -6], "Middle": [-9, -8, -6, 0], "Ring": [-8, -7, -6, 6], "Pinky": [-8, -9, -6, 11], "Thumb": [0, 0, 0, 0], "pollice": 0, "opposto": 0},
	&"conca": {"Index": [4, 8, 6, -7], "Middle": [6, 10, 8, 0], "Ring": [9, 12, 9, 7], "Pinky": [13, 14, 10, 13], "Thumb": [2, 4, 4, 0], "pollice": 2, "opposto": 8},
	# la presa: ogni polpastrello sta a 1,1 cm dall'asse del pugno, attorno a un manico di un paio di centimetri
	&"presa": {"Index": [16, 72, 36, -7], "Middle": [14, 63, 33, 0], "Ring": [20, 52, 28, 7], "Pinky": [13, 36, 21, 13], "Thumb": [23, 7, 0, 0], "pollice": -3, "opposto": 0},
	# coltello, schiumarola, spatola: il manico passa di sbieco nel palmo e il braccio gli va quasi dietro
	&"utensile": {"Index": [1, 70, 46, -7], "Middle": [8, 68, 42, 0], "Ring": [30, 57, 35, 7], "Pinky": [39, 39, 28, 13], "Thumb": [24, -4, -5, 0], "pollice": -18, "opposto": -4,
		"sbieco": 20, "polso": 20, "devia": 22, "pugno": Vector3(0, -0.0247, 0.003)},
	&"pizzico": {"Index": [47, 18, 6, -6], "Middle": [55, 26, 10, 0], "Ring": [67, 34, 14, 6], "Pinky": [75, 36, 16, 11], "Thumb": [-1, -4, -6, 0], "pollice": -11, "opposto": 45},
	&"artiglio": {"Index": [8, 42, 22, -7], "Middle": [10, 46, 24, 0], "Ring": [14, 46, 24, 7], "Pinky": [18, 42, 22, 13], "Thumb": [10, 24, 20, 0], "pollice": 4, "opposto": 22},
}

## Quanto si chiudono in più le dita quando stringono, per posa: [gradi a ogni nocca, gradi del pollice].
## È la forma «stretta» della maglia: la mano in scena la sfuma da 0 (in posa) a 1 (stretta), e sotto zero si apre.
const STRETTA := {&"piatta": [13.0, 6.0], &"conca": [13.0, 7.0], &"presa": [6.0, 4.0], &"utensile": [5.0, 4.0], &"pizzico": [9.0, 7.0], &"artiglio": [9.0, 5.0]}

const PUGNO := Vector3(0, -0.0283, -0.0007)  ## dal mezzo delle nocche al centro del pugno chiuso

static var _pezzi: Dictionary = {}  ## per lato: la mano in posa di riposo
static var _maglie: Dictionary = {}  ## "lato posa polso" → [maglia, punti]
static var _mezze: Dictionary = {}  ## le maglie a metà: la posa è fatta, manca la stretta
static var _materiale: Material


## Il modello c'è? (senza, i gesti restano senza mani: meglio niente che mani brutte)
static func ci_sono() -> bool:
	return ResourceLoader.exists(MODELLO)


## Una mano in posa. `lato` +1 destra, -1 sinistra; `polso` = gradi di cui l'avambraccio sale dietro la mano
static func nuova(lato: int, posa: StringName, polso: int = 8) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "ManoDestra" if lato > 0 else "ManoSinistra"
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vesti(m, lato, posa, polso)
	return m


## Cambia posa a una mano già in scena
static func vesti(m: MeshInstance3D, lato: int, posa: StringName, polso: int = 8) -> void:
	var fatta := _fatta(lato, posa, polso)
	if fatta.is_empty():
		return
	m.mesh = fatta[0]
	m.material_override = _materiale
	m.set_blend_shape_value(0, float(m.get_meta(&"stretta", 0.0)))
	m.set_meta(&"punti", fatta[1])


## Quanto stringono le dita: 0 in posa, 1 strette, negativo un poco aperte. Si tocca la maglia solo se cambia
static func stringi(m: MeshInstance3D, quanto: float) -> void:
	if absf(quanto - float(m.get_meta(&"stretta", 0.0))) < 0.004:
		return
	m.set_meta(&"stretta", quanto)
	m.set_blend_shape_value(0, quanto)


## Un punto notevole della mano (coordinate sue): &"presa" (dentro il pugno), &"pizzico" (fra pollice e indice),
## &"palmo" (sotto il palmo), &"punta" (cima del medio), &"sotto" (il punto più basso), &"asse" (il verso del pugno,
## dal mignolo al pollice)
static func punto(m: MeshInstance3D, nome: StringName) -> Vector3:
	return (m.get_meta(&"punti", {}) as Dictionary).get(nome, Vector3.ZERO)


## Mette la mano in modo che il suo punto `nome` cada in `dove` (coordinate del padre), con la base data
static func porta(m: MeshInstance3D, nome: StringName, dove: Vector3, base: Basis) -> void:
	m.transform = Transform3D(base, dove - base * punto(m, nome))


## La base di una mano che arriva da chi guarda: girata di `giro` (verso l'interno), dita in giù di `china`,
## rollata di `rollio` attorno alle dita (positivo: il pollice si alza)
static func base_mano(lato: int, giro: float, china: float = 0.0, rollio: float = 0.0) -> Basis:
	var b := Basis(Vector3.UP, deg_to_rad(giro * lato))
	b = b * Basis(Vector3.RIGHT, -deg_to_rad(china))
	return b * Basis(Vector3.BACK, -deg_to_rad(rollio * lato))


## Prepara in anticipo una posa (chiamato da `scalda`), in due volte per non pesare su un
## fotogramma solo: prima la mano in posa, poi la sua stretta. Vero quando è pronta
static func scalda_posa(lato: int, posa: StringName, polso: int = 8) -> bool:
	var chiave := "%d %s %d" % [lato, posa, polso]
	if not _maglie.has(chiave) and not _mezze.has(chiave):
		_mezze[chiave] = _mezza(lato, posa, polso)
		return false
	_fatta(lato, posa, polso)
	return true


## Legge il modello una volta sola, per tutte e due le mani: vertici, ossa e pesi, e dove sta ogni giuntura
static func apri() -> bool:
	if not _pezzi.is_empty():
		return true
	var maglia := load(MODELLO) as ArrayMesh
	var a := maglia.surface_get_arrays(0)
	var nomi := {"avambraccio": 1, "braccio": 0, "mano": 2}
	var ossa: PackedStringArray = maglia.get_meta(&"ossa")
	for i in range(3, ossa.size()):
		nomi[ossa[i].trim_prefix("Hand")] = i
	var indici: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var al_rovescio := indici.duplicate()
	al_rovescio.reverse()
	for lato: int in [1, -1]:
		var d := {"v": a[Mesh.ARRAY_VERTEX], "n": a[Mesh.ARRAY_NORMAL], "t": a[Mesh.ARRAY_TANGENT], "uv": a[Mesh.ARRAY_TEX_UV],
			"ossa": a[Mesh.ARRAY_BONES], "pesi": a[Mesh.ARRAY_WEIGHTS], "indici": indici if lato > 0 else al_rovescio, "nomi": nomi}
		var centri: PackedVector3Array = maglia.get_meta(&"centri")
		if lato < 0:
			d.v = _specchio(d.v)
			d.n = _specchio(d.n)
			centri = _specchio(centri)
			var t: PackedFloat32Array = (d.t as PackedFloat32Array).duplicate()
			for i in range(0, t.size(), 4):
				t[i] = -t[i]
				t[i + 3] = -t[i + 3]
			d.t = t
		d.per = (d.pesi as PackedFloat32Array).size() / (d.v as PackedVector3Array).size()
		d.riposo = {}
		for i in centri.size():
			d.riposo[i] = Transform3D(Basis.IDENTITY, centri[i])
		_pezzi[lato] = d
	_materiale = load(MATERIALE)
	return true


static func _specchio(p: PackedVector3Array) -> PackedVector3Array:
	return Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) * p


## Il telaio della mano a riposo: polso in origine, dita verso -Z, dorso verso +Y
static func _telaio(lato: int, d: Dictionary) -> Transform3D:
	var r: Dictionary = d.riposo
	var o: Dictionary = d.nomi
	var polso: Vector3 = (r[o.mano] as Transform3D).origin
	var indice: Vector3 = (r[o.Index1] as Transform3D).origin - polso
	var mignolo: Vector3 = (r[o.Pinky1] as Transform3D).origin - polso
	var palmo := indice.cross(mignolo).normalized() * lato
	var z := -((r[o.Middle1] as Transform3D).origin - polso).normalized()
	var y := (-palmo - z * z.dot(-palmo)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), polso)


## Le ossa piegate: per ogni osso lo spostamento rigido rispetto al riposo
static func _piega(lato: int, d: Dictionary, posa: Dictionary, polso_gradi: int) -> Dictionary:
	var r: Dictionary = d.riposo
	var o: Dictionary = d.nomi
	var t := _telaio(lato, d)
	var spostati := {}
	# l'avambraccio sale dietro la mano (la mano resta ferma, è il braccio che si alza)
	var su := (_attorno(t.origin, t.basis.x, deg_to_rad(-float(posa.get("polso", polso_gradi))))
		* _attorno(t.origin, t.basis.y, deg_to_rad(float(posa.get("devia", 0.0)) * lato)))
	spostati[o.avambraccio] = su
	spostati[o.braccio] = su
	spostati[o.mano] = Transform3D.IDENTITY
	var palmo := -t.basis.y
	var medio: Vector3 = (r[o.Middle1] as Transform3D).origin
	for dito: String in DITA:
		var angoli: Array = posa[dito]
		var fin_qui := Transform3D.IDENTITY
		for i in range(1, 4):
			var qui: Vector3 = (r[o[dito + str(i)]] as Transform3D).origin
			var poi: Vector3 = (r[o[dito + str(i + 1)]] as Transform3D).origin
			var lungo := (poi - qui).normalized()
			var verso := palmo
			if dito == "Thumb":
				# il pollice chiude verso il centro del palmo, non solo in giù
				verso = (palmo * 0.6 + (medio - qui).normalized() * 0.8).normalized()
			var mossa := _attorno(qui, lungo.cross(verso).normalized(), deg_to_rad(float(angoli[i - 1])))
			if i == 1:
				if dito == "Thumb":
					mossa = (_attorno(qui, t.basis.z, deg_to_rad(float(posa.opposto) * lato))
						* _attorno(qui, (-t.basis.z).cross(palmo).normalized(), deg_to_rad(float(posa.pollice))) * mossa)
				else:
					mossa = _attorno(qui, palmo, deg_to_rad(float(angoli[3]) * lato * -1.0)) * mossa
			fin_qui = fin_qui * mossa
			spostati[o[dito + str(i)]] = fin_qui
		spostati[o[dito + "4"]] = fin_qui
	return spostati


static func _attorno(centro: Vector3, asse: Vector3, angolo: float) -> Transform3D:
	var b := Basis(asse.normalized(), angolo)
	return Transform3D(b, centro - b * centro)


static func _fatta(lato: int, posa: StringName, polso: int) -> Array:
	var chiave := "%d %s %d" % [lato, posa, polso]
	if _maglie.has(chiave):
		return _maglie[chiave]
	var mezza: Dictionary = _mezze[chiave] if _mezze.has(chiave) else _mezza(lato, posa, polso)
	_mezze.erase(chiave)
	if mezza.is_empty():
		return []
	var d: Dictionary = _pezzi[lato]
	# la stretta: le stesse dita piegate un poco di più; si rifanno solo i vertici delle dita
	var piu: Array = STRETTA[posa]
	var stretta: Dictionary = (POSE[posa] as Dictionary).duplicate(true)
	for dito: String in DITA:
		for i in 3:
			stretta[dito][i] += float(piu[1 if dito == "Thumb" else 0])
	var arr: Array = mezza.arr
	var forma := _pelle(d, _finali(d, _piega(lato, d, stretta, polso), mezza.in_mano), _dita(d),
		arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_NORMAL], arr[Mesh.ARRAY_TANGENT])
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape(&"stretta")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [forma])
	var fatta := [mesh, _punti(lato, d, POSE[posa], mezza.mosse, mezza.in_mano, mesh)]
	_maglie[chiave] = fatta
	return fatta


## La prima metà del lavoro: le ossa piegate e la maglia in posa (vuoto se il modello non c'è)
static func _mezza(lato: int, posa: StringName, polso: int) -> Dictionary:
	if not ci_sono():
		return {}
	apri()
	var d: Dictionary = _pezzi[lato]
	var mosse := _piega(lato, d, POSE[posa], polso)
	var t := _telaio(lato, d)
	var in_mano := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SCALA), Vector3.ZERO) * t.affine_inverse()
	var v: PackedVector3Array = d.v
	var vuoti := PackedVector3Array()
	var vuote := PackedFloat32Array()
	vuoti.resize(v.size())
	vuote.resize(v.size() * 4)
	var arr := _pelle(d, _finali(d, mosse, in_mano), PackedInt32Array(range(v.size())), vuoti, vuoti, vuote)
	arr[Mesh.ARRAY_TEX_UV] = d.uv
	arr[Mesh.ARRAY_INDEX] = d.indici
	return {"arr": arr, "mosse": mosse, "in_mano": in_mano}


static func _finali(d: Dictionary, mosse: Dictionary, in_mano: Transform3D) -> Array[Transform3D]:
	var finali: Array[Transform3D] = []
	for osso in (d.riposo as Dictionary).size():
		finali.append(in_mano * (mosse.get(osso, Transform3D.IDENTITY) as Transform3D))
	return finali


## I vertici mossi dalle dita (gli altri nella stretta non si spostano)
static func _dita(d: Dictionary) -> PackedInt32Array:
	if d.has("dita"):
		return d.dita
	var ossa_dita := {}
	for dito: String in DITA:
		for i in range(1, 5):
			ossa_dita[d.nomi[dito + str(i)]] = true
	var quali := PackedInt32Array()
	var per: int = d.per
	var ossa: PackedInt32Array = d.ossa
	var pesi: PackedFloat32Array = d.pesi
	for i in (d.v as PackedVector3Array).size():
		for j in per:
			if pesi[i * per + j] > 0.0 and ossa_dita.has(ossa[i * per + j]):
				quali.append(i)
				break
	d["dita"] = quali
	return quali


## La pelle sulle ossa (posizioni, normali, tangenti) per i vertici di `quali`; gli altri restano come arrivano
static func _pelle(d: Dictionary, finali: Array[Transform3D], quali: PackedInt32Array, di_v: PackedVector3Array, di_n: PackedVector3Array, di_t: PackedFloat32Array) -> Array:
	var v: PackedVector3Array = d.v
	var n: PackedVector3Array = d.n
	var tg: PackedFloat32Array = d.t
	var ossa: PackedInt32Array = d.ossa
	var pesi: PackedFloat32Array = d.pesi
	var per: int = d.per
	var nv := di_v.duplicate()
	var nn := di_n.duplicate()
	var nt := di_t.duplicate()
	for i in quali:
		var p := Vector3.ZERO
		var q := Vector3.ZERO
		var u := Vector3.ZERO
		var somma := 0.0
		var tu := Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])
		for j in per:
			var w := pesi[i * per + j]
			if w <= 0.0:
				continue
			var m: Transform3D = finali[ossa[i * per + j]]
			p += (m * v[i]) * w
			q += (m.basis * n[i]) * w
			u += (m.basis * tu) * w
			somma += w
		nv[i] = p / somma
		nn[i] = q.normalized()
		u = u.normalized()
		nt[i * 4] = u.x
		nt[i * 4 + 1] = u.y
		nt[i * 4 + 2] = u.z
		nt[i * 4 + 3] = tg[i * 4 + 3]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = nv
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TANGENT] = nt
	return arr


static func _punti(lato: int, d: Dictionary, posa: Dictionary, mosse: Dictionary, in_mano: Transform3D, mesh: ArrayMesh) -> Dictionary:
	var r: Dictionary = d.riposo
	var o: Dictionary = d.nomi
	var dove := func(nome: String) -> Vector3:
		var osso: int = o[nome]
		return in_mano * ((mosse.get(osso, Transform3D.IDENTITY) as Transform3D) * (r[osso] as Transform3D).origin)
	var medio1: Vector3 = dove.call("Middle1")
	# il pugno: l'asse corre lungo le nocche (un poco storto, come un manico nel palmo), sotto di loro
	var indice1: Vector3 = dove.call("Index1")
	var mignolo1: Vector3 = dove.call("Pinky1")
	var nocche: Vector3 = (indice1 + medio1 + (dove.call("Ring1") as Vector3) + mignolo1) / 4.0
	var lungo := indice1 - mignolo1
	var asse := (Vector3(lungo.x, 0, lungo.z).normalized() + Vector3(0, 0, -0.14)).normalized().rotated(Vector3.UP, -deg_to_rad(float(posa.get("sbieco", 0.0))) * lato)
	var pizzico: Vector3 = (dove.call("Index4") as Vector3).lerp(dove.call("Thumb4"), 0.5)
	return {
		&"palmo": Vector3(medio1.x * 0.5, -0.024, medio1.z * 0.8),
		&"presa": nocche + (posa.get("pugno", PUGNO) as Vector3),
		&"asse": asse,
		&"pizzico": pizzico,
		&"punta": dove.call("Middle4"),
		&"indice": dove.call("Index4"),
		&"sotto": Vector3(0, mesh.get_aabb().position.y, medio1.z),
	}
