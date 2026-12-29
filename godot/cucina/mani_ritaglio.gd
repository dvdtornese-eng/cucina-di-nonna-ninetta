extends RefCounted
## Il ritaglio delle mani dal modello della nonna (lo usa mani_nonna.gd): vertici di mano, avambraccio e risvolto,
## con ossa e pesi. Si fa a fette, da riprendere dov'era.

const MANICA := 0.15  ## metri di braccio tenuti oltre il gomito: il risvolto della manica
const MARGINE := 0.06  ## i vertici fin qui oltre il taglio si riportano sul taglio
const TRATTO_DA := 0.04  ## la stoffa da ripetere comincia qui, oltre il gomito
const TRATTO := 0.072  ## ogni ripetizione si sposta di tanto verso la spalla
const RIPETI := 5
const DITA := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
## dove cadono le giunture lungo il dito, dalla nocca (0) alla punta (1)
const FALANGI := [0.0, 0.46, 0.74, 1.0]
const FALANGI_POLLICE := [0.0, 0.42, 0.72, 1.0]
const PENDE := [0.10, 0.135, 0.19, 0.22]  ## quanto indice…mignolo pendono verso il mignolo, per unità di lunghezza
const PIEGA := 0.006  ## metà della sfumatura fra una falange e l'altra
const FRA_DITA := 0.0035  ## metà della sfumatura fra un dito e il vicino (nel modello si toccano)

var a: Array
var vertici: PackedVector3Array
var pesi: PackedFloat32Array
var quali: PackedInt32Array
var per := 4
var legame: Array[Transform3D] = []
var legame_osso := PackedInt32Array()
var riposo := {}
var pelle_mat: Material
var lati := {}  ## per lato: ossa, vertici scelti, dove sono finiti
var _fatti := {}  ## le mani finite
var v := 0

func apri(da: Node, modello: String) -> bool:
	# la nonna in scena ha già il modello in memoria; senza (scena di prova) lo si apre
	var scena: Node = null
	var k: Skeleton3D = null
	if da != null:
		var trovati := da.find_children("*", "Skeleton3D", true, false)
		if not trovati.is_empty():
			k = trovati[0]
	if k == null:
		scena = (load(modello) as PackedScene).instantiate()
		k = scena.find_children("*", "Skeleton3D", true, false)[0]
	var maglia: MeshInstance3D = null
	for n: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
		if n.skin and (maglia == null or n.mesh.get_aabb().get_volume() > maglia.mesh.get_aabb().get_volume()):
			maglia = n
	var trovata := maglia != null
	if trovata:
		_leggi(k, maglia)
	if scena != null:
		scena.free()
	return trovata

func _leggi(k: Skeleton3D, maglia: MeshInstance3D) -> void:
	for i in k.get_bone_count():
		riposo[i] = k.get_bone_global_rest(i)
	# ogni legame della pelle → osso dello scheletro e trasformazione a riposo
	var pelle := maglia.skin
	for b in pelle.get_bind_count():
		var i := pelle.get_bind_bone(b)
		if i < 0:
			i = k.find_bone(pelle.get_bind_name(b))
		legame_osso.append(i)
		legame.append((riposo[i] as Transform3D) * pelle.get_bind_pose(b))
	a = maglia.mesh.surface_get_arrays(0)
	pelle_mat = maglia.mesh.surface_get_material(0)
	vertici = a[Mesh.ARRAY_VERTEX]
	pesi = a[Mesh.ARRAY_WEIGHTS]
	quali = a[Mesh.ARRAY_BONES]
	per = pesi.size() / maxi(1, vertici.size())
	for lato: int in [1, -1]:
		var parte := "Right" if lato > 0 else "Left"
		var osso := func(nome: String) -> int: return k.find_bone("mixamorig_%s%s" % [parte, nome])
		var ossa := {"braccio": osso.call("Arm"), "avambraccio": osso.call("ForeArm"), "mano": osso.call("Hand")}
		for dito: String in DITA:
			for i in range(1, 5):
				ossa[dito + str(i)] = osso.call("Hand%s%d" % [dito, i])
		var tenute := {}
		for nome: String in ossa:
			tenute[ossa[nome]] = true
		var gomito: Vector3 = (riposo[ossa.avambraccio] as Transform3D).origin
		var nuovo := PackedInt32Array()
		nuovo.resize(vertici.size())
		nuovo.fill(-1)
		lati[lato] = {"nomi": ossa, "tenute": tenute, "gomito": gomito, "nuovo": nuovo, "scelti": PackedInt32Array(),
			"verso": (gomito - (riposo[ossa.braccio] as Transform3D).origin).normalized(), "tagliati": {}}

## Guarda i prossimi `quanti` vertici: falso quando sono finiti
func avanti(quanti: int) -> bool:
	var fine := mini(vertici.size(), v + quanti)
	while v < fine:
		for lato: int in lati:
			_guarda(lati[lato])
		v += 1
	return v < vertici.size()

func _guarda(l: Dictionary) -> void:
	var tenute: Dictionary = l.tenute
	var braccio: int = l.nomi.braccio
	var somma := 0.0
	var sul_braccio := 0.0
	for j in per:
		var p := pesi[v * per + j]
		if p <= 0.0:
			continue
		var i := legame_osso[quali[v * per + j]]
		if tenute.has(i):
			somma += p
			if i == braccio:
				sul_braccio += p
	if somma < 0.55:
		return
	# quanto il vertice sta oltre il taglio della manica (lungo il braccio, verso la spalla)
	var oltre := 0.0
	var q := vertici[v]
	if sul_braccio > 0.3:
		var m := legame[quali[v * per]]
		oltre = -MANICA - ((m * q) - (l.gomito as Vector3)).dot(l.verso)
		if oltre > MARGINE:
			return
		if oltre > 0.0:
			# appena oltre: si riporta sul piano del taglio, e l'orlo viene dritto invece che a denti
			l.tagliati[v] = q + (m.basis.inverse() * (l.verso as Vector3)) * oltre
	var scelti: PackedInt32Array = l.scelti
	l.nuovo[v] = scelti.size()
	scelti.append(v)
	l.scelti = scelti

## Le due mani, una per chiamata per non pesare tutte su un fotogramma: vuoto finché manca l'altra
func chiudi() -> Dictionary:
	var normali: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tangenti: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var tutti: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for lato: int in lati:
		if _fatti.has(lato):
			continue
		var l: Dictionary = lati[lato]
		var nuovo: PackedInt32Array = l.nuovo
		var indici := PackedInt32Array()
		for t in range(0, tutti.size(), 3):
			var i0 := nuovo[tutti[t]]
			if i0 < 0:
				continue
			var i1 := nuovo[tutti[t + 1]]
			var i2 := nuovo[tutti[t + 2]]
			if i1 >= 0 and i2 >= 0:
				indici.append(i0)
				indici.append(i1)
				indici.append(i2)
		var d := {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(),
			"ossa": PackedInt32Array(), "pesi": PackedFloat32Array(), "per": per, "indici": indici, "legame": legame,
			"legame_osso": legame_osso, "riposo": riposo, "nomi": l.nomi}
		for i: int in l.scelti:
			_copia_vertice(d, l.tagliati.get(i, vertici[i]), i, normali, uv, tangenti)
		_rifai_dita(d)
		_allunga(d, l)
		_fatti[lato] = d
		break
	return _fatti if _fatti.size() == lati.size() else {}

func _copia_vertice(d: Dictionary, dove: Vector3, i: int, normali: PackedVector3Array, uv: PackedVector2Array, tangenti: PackedFloat32Array) -> void:
	d.v.append(dove)
	d.n.append(normali[i])
	d.uv.append(uv[i])
	for j in 4:
		d.t.append(tangenti[i * 4 + j])
	for j in per:
		d.ossa.append(quali[i * per + j])
		d.pesi.append(pesi[i * per + j])

## Le giunture del modello si fermano a due terzi delle dita (l'ultima sta a 4-6 cm dalla nocca, le dita sono
## lunghe 8-10) e la punta del mignolo pesa sull'anulare: piegandole venivano lunghe, a punta e storte. Qui le
## giunture si rimettono lungo la maglia e le dita si ripesano. Indice…mignolo nel modello si toccano, quindi
## un vertice fra due dita le segue tutt'e due e la pelle si tende senza strapparsi.
func _rifai_dita(d: Dictionary) -> void:
	var nomi: Dictionary = d.nomi
	var di := {}  # osso → indice del legame
	for b in legame_osso.size():
		di[legame_osso[b]] = b
	var punti := PackedVector3Array()  # i vertici a riposo
	var del_pollice := PackedFloat32Array()  # quanta parte di ognuno il modello dà al pollice: quella sfuma già bene
	var ossa_pollice := {}
	for k in range(1, 5):
		ossa_pollice[nomi["Thumb%d" % k]] = true
	for i in (d.v as PackedVector3Array).size():
		var p := Vector3.ZERO
		var somma := 0.0
		var pollice := 0.0
		for j in per:
			var w: float = d.pesi[i * per + j]
			if w > 0.0:
				p += (legame[d.ossa[i * per + j]] * (d.v[i] as Vector3)) * w
				somma += w
				if ossa_pollice.has(legame_osso[d.ossa[i * per + j]]):
					pollice += w
		punti.append(p / somma)
		del_pollice.append(pollice / somma)
	# il telaio: avanti = dal polso alla nocca del medio, fuori = verso il mignolo
	var polso: Vector3 = (riposo[nomi.mano] as Transform3D).origin
	var nocche: Array[Vector3] = []
	for dito: String in DITA:
		nocche.append((riposo[nomi[dito + "1"]] as Transform3D).origin)
	var avanti_mano := (nocche[2] - polso).normalized()
	var fuori := nocche[4] - nocche[1]
	fuori = (fuori - avanti_mano * fuori.dot(avanti_mano)).normalized()
	var assi: Array[Vector3] = []
	var punta := [0.0, 0.0, 0.0, 0.0, 0.0]
	# il pollice: dalla radice al suo vertice più lontano
	var cima := nocche[0]
	for i in punti.size():
		if del_pollice[i] > 0.5 and punti[i].distance_squared_to(nocche[0]) > cima.distance_squared_to(nocche[0]):
			cima = punti[i]
	assi.append((cima - nocche[0]).normalized())
	punta[0] = cima.distance_to(nocche[0])
	for f in range(1, 5):
		assi.append((avanti_mano + fuori * float(PENDE[f - 1])).normalized())
	# di che dito è ogni vertice, fuori dal pollice: quanto sta verso il mignolo (0 indice … 3 mignolo)
	var chi := PackedFloat32Array()
	chi.resize(punti.size())
	for i in punti.size():
		var p := punti[i]
		var dove := PackedFloat32Array()
		for f in range(1, 5):
			var r := p - nocche[f]
			dove.append(r.dot(fuori) - assi[f].dot(fuori) * r.dot(assi[f]))  # scarto di lato dall'asse
		var quale := 0.0
		for k in 3:  # fra un dito e il vicino: a metà strada fra i due assi
			quale += smoothstep(-FRA_DITA, FRA_DITA, (dove[k] + dove[k + 1]) / 2.0)
		chi[i] = quale
		var intero := clampi(roundi(quale), 0, 3)
		if del_pollice[i] < 0.5 and absf(dove[intero]) < 0.012:
			punta[intero + 1] = maxf(punta[intero + 1], (p - nocche[intero + 1]).dot(assi[intero + 1]))
	for f in 5:
		var dito: String = DITA[f]
		var dove: Array = FALANGI_POLLICE if f == 0 else FALANGI
		for k in range(1, 4):
			var osso: int = nomi[dito + str(k + 1)]
			var t: Transform3D = riposo[osso]
			riposo[osso] = Transform3D(t.basis, nocche[f] + assi[f] * float(punta[f]) * float(dove[k]))
	var ossa_dita := PackedInt32Array()
	for f in range(1, 5):
		for k in range(1, 4):
			ossa_dita.append(di[nomi["%s%d" % [DITA[f], k]]])
	# dieci posti fissi: la mano, le tre falangi del pollice, quelle del primo dito e quelle del vicino
	var osso := PackedInt32Array()
	var peso := PackedFloat32Array()
	osso.resize(10)
	peso.resize(10)
	osso[0] = di[nomi.mano]
	for k in 3:
		osso[1 + k] = di[nomi["Thumb%d" % (k + 1)]]
	for i in punti.size():
		peso.fill(0.0)
		var pollice := del_pollice[i]
		if pollice > 0.0:
			var t := (punti[i] - nocche[0]).dot(assi[0])
			var a := _soglia(t, float(punta[0]) * FALANGI_POLLICE[1])
			var b := _soglia(t, float(punta[0]) * FALANGI_POLLICE[2])
			peso[1] = pollice * (1.0 - a)
			peso[2] = pollice * a * (1.0 - b)
			peso[3] = pollice * a * b
		var primo := mini(int(chi[i]), 2)
		for k in 2:
			var f := primo + k + 1
			var parte: float = (1.0 - pollice) * ((chi[i] - primo) if k == 1 else 1.0 - (chi[i] - primo))
			var t := (punti[i] - nocche[f]).dot(assi[f])
			var dentro := smoothstep(-0.009, 0.009, t)
			var a := _soglia(t, float(punta[f]) * FALANGI[1])
			var b := _soglia(t, float(punta[f]) * FALANGI[2])
			var posto := 4 + k * 3
			for j in 3:
				osso[posto + j] = ossa_dita[(f - 1) * 3 + j]
			peso[0] += parte * (1.0 - dentro)
			peso[posto] = parte * dentro * (1.0 - a)
			peso[posto + 1] = parte * dentro * a * (1.0 - b)
			peso[posto + 2] = parte * dentro * a * b
		# restano i quattro che pesano di più
		for j in per:
			var scelto := 0
			for k in range(1, 10):
				if peso[k] > peso[scelto]:
					scelto = k
			d.ossa[i * per + j] = osso[scelto]
			d.pesi[i * per + j] = peso[scelto]
			peso[scelto] = 0.0

static func _soglia(t: float, s: float) -> float:
	return smoothstep(s - PIEGA, s + PIEGA, t)

## La manica tagliata a metà braccio finiva in vista: il tratto di stoffa sopra il risvolto si ripete
## verso la spalla finché esce dallo schermo
func _allunga(d: Dictionary, l: Dictionary) -> void:
	var verso: Vector3 = l.verso
	var gomito: Vector3 = l.gomito
	var scelti: PackedInt32Array = l.scelti
	var indici: PackedInt32Array = d.indici
	var lungo := PackedFloat32Array()  # quanto ogni vertice sta oltre il gomito, verso la spalla
	for i in scelti.size():
		var m := legame[quali[scelti[i] * per]]
		lungo.append(-((m * (d.v[i] as Vector3)) - gomito).dot(verso))
	var stoffa := PackedInt32Array()
	for t in range(0, indici.size(), 3):
		if minf(lungo[indici[t]], minf(lungo[indici[t + 1]], lungo[indici[t + 2]])) > TRATTO_DA:
			stoffa.append_array([indici[t], indici[t + 1], indici[t + 2]])
	for giro in range(1, RIPETI + 1):
		var nuovo := {}
		for i in stoffa:
			if not nuovo.has(i):
				nuovo[i] = d.v.size()
				var m := legame[quali[scelti[i] * per]]
				d.v.append((d.v[i] as Vector3) - (m.basis.inverse() * verso) * TRATTO * giro)
				d.n.append(d.n[i])
				d.uv.append(d.uv[i])
				for j in 4:
					d.t.append(d.t[i * 4 + j])
				for j in per:
					d.ossa.append(d.ossa[i * per + j])
					d.pesi.append(d.pesi[i * per + j])
			indici.append(nuovo[i])
	d.indici = indici
