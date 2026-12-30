extends GutTest
## Il piatto servito è quello della ricetta finita: forme diverse, dentro il piatto, leggere.

const Piatto := preload("res://nonna/piatto.gd")
const DENTRO_M := 0.14  ## m dal centro: l'orlo del piatto ha raggio 0,126, la scodella di coccio sporge appena

var _ricette: Array = []


func before_all() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json"))
	_ricette = d.ricette
	# nomi che hanno una forma loro e nel ricettario di prova non ci sono
	for x: Array in [["Torta di ricotta", "dolci"], ["Crostate", "dolci"], ["Zuppa inglese", "dolci"], ["Latte brûlé", "dolci"],
			["Nocino", "bevande"], ["Sapa", "conserve"], ["Maionese", "salse"], ["Frittata di cipolle", "secondi"], ["Ossobuco", "secondi"],
			["Cuddhura con l'uovo", "feste"], ["Cappelletti all'uso di Romagna", "pasta"], ["Amaretti", "dolci"], ["Risotto coi funghi", "risotti"],
			["Minestrone", "minestre"], ["Pesce lesso", "secondi"], ["Crocchette di patate", "fritti"], ["Patate sauté", "verdure"], ["Melanzane in umido", "verdure"],
			["Ricciarelli di Siena", "dolci"], ["Vitello tonnato", "secondi"]]:
		_ricette.append({"slug": x[0], "titolo": x[0], "categoria": x[1]})


func _cibo(r: Dictionary) -> Node3D:
	var p := Piatto.new()
	p._cibo = autofree(Node3D.new())
	p.cucinato(r)
	return p._cibo


func test_ogni_ricetta_ha_qualcosa_nel_piatto_e_ci_sta() -> void:
	for r: Dictionary in _ricette + [{}]:
		var nome := str(r.get("titolo", "(nessuna)"))
		var cibo := _cibo(r)
		var pezzi := cibo.find_children("*", "GeometryInstance3D", true, false)
		assert_gt(pezzi.size(), 0, nome + ": piatto vuoto")
		for n: Node in cibo.find_children("*", "MeshInstance3D", true, false):
			var m := n as MeshInstance3D
			var t := m.transform
			var su := m.get_parent()
			while su != cibo:
				t = (su as Node3D).transform * t
				su = su.get_parent()
			var scatola := cibo.transform * t * m.mesh.get_aabb()
			var lontano := Vector2(scatola.get_center().x, scatola.get_center().z).length()
			assert_lte(lontano + minf(scatola.size.x, scatola.size.z) / 2.0, DENTRO_M, nome + ": sta nel piatto")
			assert_lte(scatola.end.y, 0.15, nome + ": non è una torre")


func test_a_fine_ricetta_serve_quella() -> void:
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	var cibo := nonna._piatto.piatto.get_node("Cibo") as Node3D
	assert_eq(cibo.find_children("orecchietta", "MultiMeshInstance3D", true, false).size(), 1, "di casa: orecchiette")
	var r: Dictionary = _ricette.filter(func(x: Dictionary) -> bool: return x.slug == "pasticciotto")[0]
	var prima: Dictionary = Ricettario._per_slug
	Ricettario._per_slug = {"pasticciotto": r}
	nonna._su_ricetta_finita("pasticciotto")
	Ricettario._per_slug = prima
	assert_eq(cibo.find_children("pasticciotto", "MultiMeshInstance3D", true, false).size(), 1, "i pasticciotti")
	assert_eq(cibo.find_children("orecchietta", "MultiMeshInstance3D", true, false).size(), 0)


## Tutto il giro: dal focolare va in sala, il piatto parte fra le mani e finisce in tavola al posto di quello vuoto
func test_dal_focolare_lo_porta_in_tavola() -> void:
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	nonna.salta(&"focolare")
	nonna.servi()
	var passato := 0.0
	while passato < 40.0 and nonna._piatto.fase != &"servito":
		nonna.passo_mondo(1.0 / 30.0)
		passato += 1.0 / 30.0
	assert_eq(nonna._piatto.fase, &"servito", "in tavola entro 40 s")
	var vuoto: Node3D = nonna._oggetti.nodo("og_piatto")
	assert_false(vuoto.visible, "il piatto vuoto lascia il posto")
	for i in 30:
		nonna.passo_mondo(1.0 / 30.0)
	var posto: Vector3 = vuoto.global_position + nonna._piatto.SERVITO_SPOSTA
	assert_lt(nonna._piatto.piatto.global_position.distance_to(posto), 0.01, "posato al suo posto")
	assert_almost_eq(nonna._piatto.piatto.global_basis.get_scale().x, nonna._piatto.SERVITO_GRANDE, 0.01, "in tavola si vede bene")
	gut.p("    in tavola dopo %.1f s" % passato)


# --- come si porta e si posa

const DT := 1.0 / 30.0


func _nonna_in(luogo: StringName) -> Nonna:
	Gioco.in_cucina = false
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	nonna.salta(luogo)
	for i in 30:
		nonna.passo_mondo(DT)
	return nonna


## m di aria fra i polpastrelli di una mano e il fondo del piatto (negativo: il dito lo buca), misurati sulla maglia
func _aria(nonna: Nonna, mano: String, maglia: TriangleMesh) -> float:
	var sk: Skeleton3D = nonna._scheletro
	var in_piatto: Transform3D = nonna._piatto.piatto.global_transform.affine_inverse()
	var poca := INF
	for d: String in nonna._piatto.DITA:
		var osso := sk.find_bone("mixamorig_%sHand%s" % [mano, d])
		if osso < 0:
			continue
		var cima: Vector3 = in_piatto * (sk.global_transform * sk.get_bone_global_pose(osso).origin + Vector3.UP * float(nonna._piatto.DITA[d]))
		var colpo := maglia.intersect_ray(cima + Vector3.DOWN * 0.1, Vector3.UP)
		if not colpo.is_empty():
			poca = minf(poca, (colpo.position as Vector3).y - cima.y)
	return poca


## tutto il servizio, dalla partenza alla posa: quello che si vede a ogni fotogramma
func _servizio(da: StringName) -> Dictionary:
	var nonna := _nonna_in(da)
	var piatto: MeshInstance3D = nonna._piatto.piatto
	var vuoto: Node3D = nonna._oggetti.nodo("og_piatto")
	var petto: int = nonna._scheletro.find_bone("mixamorig_Spine1")
	var maglia := piatto.mesh.generate_triangle_mesh()
	var esito := {"invisibile": 0.0, "doppi": 0, "dentro": INF, "aria": 0.0, "buca": 0.0, "salto": 0.0}
	nonna.servi()
	var passato := 0.0
	var prima := 0.0
	while passato < 40.0 and nonna._piatto.fase != &"servito":
		nonna.passo_mondo(DT)
		passato += DT
		var grande := piatto.global_basis.get_scale().x
		var clip := nonna._anim.voce()
		var in_mano: bool = not (nonna._piatto.fase == &"serve" and clip.nome == &"Serve" and clip.t >= nonna._piatto.POSA_S)
		esito.salto = maxf(esito.salto, absf(grande - prima))
		prima = grande
		if passato > 0.6 and grande < 0.9:
			esito.invisibile += DT
		# due piatti: il suo e quello apparecchiato, tutti e due grandi e uno sopra l'altro o accanto
		if grande > 0.6 and vuoto.visible and vuoto.global_basis.get_scale().x > 0.6 and piatto.global_position.distance_to(vuoto.global_position) < 0.6:
			esito.doppi += 1
		if in_mano and grande > 0.9:
			var sk: Skeleton3D = nonna._scheletro
			var davanti := (piatto.global_position - sk.global_transform * sk.get_bone_global_pose(petto).origin).dot(sk.global_transform.basis.z.normalized())
			esito.dentro = minf(esito.dentro, davanti)
			if nonna._piatto.fase == &"porta" and passato > 0.6:
				for mano: String in ["Left", "Right"]:
					var a := _aria(nonna, mano, maglia)
					esito.aria = maxf(esito.aria, a)
					esito.buca = minf(esito.buca, a)
	assert_eq(nonna._piatto.fase, &"servito", "da %s: in tavola entro 40 s" % da)
	gut.p("    da %s: piatto non visibile %.2f s, fotogrammi con due piatti %d, dal petto almeno %.3f m, aria sulle dita al più %.1f mm, dita nel piatto %.1f mm, scatto di misura %.2f" % [da,
		esito.invisibile, esito.doppi, esito.dentro, esito.aria * 1000.0, -esito.buca * 1000.0, esito.salto])
	return esito


func test_gia_in_sala_il_piatto_si_vede_mentre_lo_porge() -> void:
	var e := _servizio(&"sala")
	assert_lt(e.invisibile, 0.05, "non posa il nulla")
	assert_eq(e.doppi, 0, "un piatto solo")
	assert_lt(e.salto, 0.25, "cresce, non compare di colpo")
	assert_gt(e.dentro, 0.22, "fuori dalla pancia")


func test_dalla_spianatoia_non_attraversa_la_pancia_e_poggia_sulle_mani() -> void:
	var e := _servizio(&"tavola")
	assert_eq(e.doppi, 0, "un piatto solo")
	assert_gt(e.dentro, 0.22, "fuori dalla pancia anche quando la camminata sfuma in «Serve»")
	assert_lt(e.aria, 0.012, "poggia sulle dita, non galleggia")
	assert_gt(e.buca, -0.012, "e le dita non lo bucano")
