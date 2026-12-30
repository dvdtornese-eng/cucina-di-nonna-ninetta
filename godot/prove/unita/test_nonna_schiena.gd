extends GutTest
## Chi lavora si china dalle anche: la schiena non fa il semicerchio e le cose a terra si colgono accovacciati, ma le
## mani restano dove le porta la clip.

var nonna: Nonna


func before_each() -> void:
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)


## mani, capo, curva, bacino e ginocchio della posa che ha addosso adesso
func _misura() -> Dictionary:
	var sk: Skeleton3D = nonna._scheletro
	var osso := func(n: String) -> Transform3D: return sk.get_bone_global_pose(sk.find_bone("mixamorig_" + n))
	return {"sinistra": (osso.call("LeftHand") as Transform3D).origin, "destra": (osso.call("RightHand") as Transform3D).origin,
		"capo": (osso.call("Head") as Transform3D).basis.orthonormalized(), "testa": (osso.call("Head") as Transform3D).origin,
		"ginocchio": (osso.call("LeftLeg") as Transform3D).origin, "anche": (osso.call("Hips") as Transform3D).origin,
		"curva": nonna._schiena.curva()}


## la posa corretta e, dopo, la clip com'è
func _confronta(luogo: StringName, atto: StringName, clip: StringName, t: float) -> Array[Dictionary]:
	nonna.salta(luogo, atto)
	nonna.forza_clip(clip, t)
	var dopo := _misura()
	nonna._anim.applica()
	var prima := _misura()
	nonna.forza_clip(&"", 0.0)
	return [dopo, prima]


func test_la_schiena_si_raddrizza_e_le_mani_al_lavoro_restano_dove_sono() -> void:
	for caso: Array in [[&"focolare", &"stir", &"Focolare", 2.8], [&"tavola", &"knead", &"Tavola", 7.2],
			[&"sala", &"plate", &"Sala", 8.5], [&"orto", &"pick", &"Orto", 2.8]]:
		var due := _confronta(caso[0], caso[1], caso[2], caso[3])
		var dopo: Dictionary = due[0]
		var prima: Dictionary = due[1]
		assert_lt(dopo.curva, prima.curva * 0.8, "%s: meno curva" % caso[2])
		assert_lt((dopo.destra as Vector3).distance_to(prima.destra), 0.03, "%s: la mano che lavora è ferma" % caso[2])
		if not caso[2] in [&"Orto", &"Focolare"]:
			assert_lt((dopo.sinistra as Vector3).distance_to(prima.sinistra), 0.03, "%s: anche l'altra" % caso[2])
		if caso[2] != &"Orto":
			assert_lt(rad_to_deg((dopo.capo as Basis).z.angle_to((prima.capo as Basis).z)), 6.0, "%s: guarda il lavoro" % caso[2])


func test_accovacciata_appoggia_la_mano_e_guarda_quel_che_coglie() -> void:
	var due := _confronta(&"orto", &"pick", &"Orto", 2.8)
	var dopo: Dictionary = due[0]
	assert_lt(dopo.anche.y, due[1].anche.y - 0.1, "scende sulle ginocchia")
	assert_lt((dopo.sinistra as Vector3).distance_to(dopo.ginocchio), 0.25, "la mano libera sul ginocchio")
	var capo: Basis = dopo.capo
	assert_almost_eq(capo.x.y, 0.0, 0.08, "il capo diritto, non piegato di lato")
	var verso: Vector3 = dopo.destra - dopo.testa
	assert_lt(rad_to_deg(capo.z.angle_to(verso)), 45.0, "rivolto a quel che coglie")
	assert_lt(capo.z.y, -0.4, "e chino")


func test_al_focolare_la_mano_libera_sta_sul_fianco() -> void:
	var dopo: Dictionary = _confronta(&"focolare", &"stir", &"Focolare", 2.8)[0]
	var mano: Vector3 = dopo.sinistra - dopo.anche
	assert_gt(mano.x, 0.24, "di fianco, fuori dalla schiena")
	assert_between(mano.y, 0.0, 0.22, "all'altezza della vita")
