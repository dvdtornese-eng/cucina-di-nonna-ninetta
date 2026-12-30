extends GutTest
## Nelle pose da fermi la testa non entra nel corpo: per ogni vezzo di cane e gatto, da tutte e due le parti, si conta
## quanta testa finisce sotto la pelle. Si misura sulla maglia vestita. E il cane seduto non punta il muso al cielo.

const PASSO := 1.0 / 30.0
## frazione di vertici della testa che possono finire più di un centimetro sotto la pelle: l'attaccatura del collo, che
## si piega, arriva al 5%; una testa piantata nel fianco passa l'8%
const DENTRO_MAX := 0.06
const CASI := [
	[&"cane", &"guardia", 3.0, [&"guarda", &"zampa", &"sbadiglio", &"annusa_aria", &"testa_storta", &"scodinzola"]],
	[&"cane", &"ferma", 3.0, [&"annusa_terra", &"scrolla", &"stira"]],
	[&"cane", &"dorme", 9.0, [&"alza_testa"]],
	[&"gatto", &"sveglio", 4.0, [&"guarda", &"sbadiglio", &"fianco", &"ammicca"]],
	[&"gatto", &"lava", 4.0, [&"zampa", &"muso", &"petto", &"fianco"]],
	[&"gatto", &"dorme", 9.0, [&"alza_testa", &"rigira"]],
]

var animali: Node3D
var _ora_prima: float


func before_all() -> void:
	_ora_prima = Ambiente.ora
	Ambiente.fermo = true
	Ambiente.imposta_ora(0.45)
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child(animali)
	animali.set_process(false)


func after_all() -> void:
	animali.free()
	Ambiente.fermo = false
	Ambiente.imposta_ora(_ora_prima)


## Vertici e normali come li mostra lo schermo, nello spazio della bestia: {osso che li porta di più: [punti, normali]}
func _pelle(b: Bestia) -> Dictionary:
	var c: Quadrupede = b.get("corpo")
	var sk := c.scheletro
	var a_nodo := b.global_transform.affine_inverse() * sk.global_transform
	var per_osso := {}
	for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		var pelle := m.skin
		var nomi: PackedStringArray = []
		var pose: Array[Transform3D] = []
		for i in pelle.get_bind_count():
			var nome := pelle.get_bind_name(i)
			var k := sk.find_bone(nome) if nome != &"" else pelle.get_bind_bone(i)
			nomi.append(sk.get_bone_name(k))
			pose.append(sk.get_bone_global_pose(k) * pelle.get_bind_pose(i))
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ib: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := ib.size() / v.size()
			for i in v.size():
				var q := Vector3.ZERO
				var dove := Vector3.ZERO
				var meglio := 0
				for j in per:
					var p := i * per + j
					if w[p] > 0.0:
						q += (pose[ib[p]] * v[i]) * w[p]
						dove += (pose[ib[p]].basis * n[i]) * w[p]
					if w[p] > w[i * per + meglio]:
						meglio = j
				var osso := nomi[ib[i * per + meglio]]
				if not per_osso.has(osso):
					per_osso[osso] = [PackedVector3Array(), PackedVector3Array()]
				per_osso[osso][0].append(a_nodo * q)
				per_osso[osso][1].append((a_nodo.basis * dove).normalized())
	return per_osso


## I vertici della testa (i loro numeri) che stanno più di un centimetro sotto la pelle del resto del corpo
func _dentro(b: Bestia) -> Dictionary:
	var c: Quadrupede = b.get("corpo")
	var pelle := _pelle(b)
	var busto := PackedVector3Array()
	var fuori := PackedVector3Array()
	var di_testa: Array = c._cfg.orecchie + c._cfg.collo.slice(1) + [c._cfg.testa]
	for osso: String in pelle:
		if not osso in di_testa:
			busto.append_array(pelle[osso][0])
			fuori.append_array(pelle[osso][1])
	var testa: PackedVector3Array = pelle[c._cfg.testa][0]
	var dentro := {}
	for k in testa.size():
		var vicino := -1
		var d := INF
		for i in busto.size():
			var qui := testa[k].distance_squared_to(busto[i])
			if qui < d:
				d = qui
				vicino = i
		if d < 0.01 and -(testa[k] - busto[vicino]).dot(fuori[vicino]) > 0.01:
			dentro[k] = true
	dentro[-1] = testa.size()
	return dentro


## la frazione di testa finita dentro rispetto a com'è senza il vezzo (l'attaccatura del collo non conta)
func _di_piu(ora: Dictionary, prima: Dictionary) -> float:
	var n := 0
	for k: int in ora:
		if k >= 0 and not prima.has(k):
			n += 1
	return float(n) / ora[-1]


func _prima(specie: StringName) -> Bestia:
	return animali.bestie.filter(func(b: Bestia) -> bool: return b.specie == specie and b.nel_mondo)[0]


func _assesta(b: Bestia, stato: StringName, secondi: float) -> void:
	b.fermati()
	b.velocita = 0.0
	b.cambia(stato, 100.0)
	for i in int(secondi / PASSO):
		b.anima(PASSO)


func test_la_testa_non_entra_nel_corpo() -> void:
	var bestie := {&"cane": _prima(&"cane"), &"gatto": _prima(&"gatto")}
	for caso: Array in CASI:
		var b: Bestia = bestie[caso[0]]
		b.nel_mondo = false
		var c: Quadrupede = b.get("corpo")
		c.quota = func(_x: float, _z: float) -> float: return 0.0
		b.position.y = 0.0
		b.riposa_piedi()
		for nome: StringName in caso[3]:
			for lato in [1.0, -1.0]:
				var v: Vezzi = b.get("vezzi")
				var pausa := v.pausa
				v.smetti()
				v.pausa = Vector2(999.0, 999.0)
				v._attesa = 999.0
				_assesta(b, caso[1], caso[2])
				if caso[0] == &"cane":  # la piega curiosa arriva a caso: qui si misura il solo vezzo
					b.set("_curioso", 999.0)
					c.voglio.testa_inclina = 0.0
				if caso[0] == &"gatto":
					b.set("_da_quando", 10.0)  # il gatto conta il sonno camminando: qui sta fermo
				var senza := _dentro(b)
				v.nome = nome
				v.t = 0.5
				v.durata = 60.0
				v.lato = lato
				var peggio := 0.0
				for i in int(1.6 / PASSO):
					b.anima(PASSO)
					if i % 12 == 11:
						peggio = maxf(peggio, _di_piu(_dentro(b), senza))
				assert_eq(v.nome, nome, "%s %s: il vezzo %s si è visto" % [caso[0], caso[1], nome])
				assert_lt(peggio, DENTRO_MAX, "%s %s %s lato %d: testa dentro il corpo" % [caso[0], caso[1], nome, lato])
				gut.p("    %s %s %s %d: %.1f%%" % [caso[0], caso[1], nome, lato, peggio * 100.0])
	for b: Bestia in bestie.values():
		b.nel_mondo = true


func test_il_cane_seduto_non_punta_il_cielo() -> void:
	var b := _prima(&"cane")
	var c: Quadrupede = b.get("corpo")
	var testa: int = c._nomi[StringName(c._cfg.testa)]
	var v: Vezzi = b.get("vezzi")
	v.smetti()
	v._attesa = 999.0
	_assesta(b, &"guardia", 3.0)
	# dal cranio alla punta del naso: il vertice della testa più lontano in avanti, nella posa di riposo
	var punte: PackedVector3Array = _pelle(b)[c._cfg.testa][0]
	var naso := Vector3.ZERO
	for p in punte:
		var q: Vector3 = c._delta[testa].inverse() * (p - c._p[testa])
		if q.z > naso.z:
			naso = q
	var su := rad_to_deg(asin((c._delta[testa] * naso).normalized().y))
	gut.p("    cane seduto: muso %.0f gradi" % su)
	assert_between(su, -20.0, 15.0, "il muso sta quasi in piano")
