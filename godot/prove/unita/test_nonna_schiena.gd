extends GutTest
## Chi lavora si china dalle anche: la schiena non fa il semicerchio e le cose a terra si colgono accovacciati, ma le
## mani restano dove le porta la clip.

var nonna: Nonna


func before_each() -> void:
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)


## mani, sguardo, curva e altezza del bacino della posa che ha addosso adesso
func _misura() -> Dictionary:
	var sk: Skeleton3D = nonna._scheletro
	var osso := func(n: String) -> Transform3D: return sk.get_bone_global_pose(sk.find_bone("mixamorig_" + n))
	return {"sinistra": (osso.call("LeftHand") as Transform3D).origin, "destra": (osso.call("RightHand") as Transform3D).origin,
		"sguardo": (osso.call("Head") as Transform3D).basis.z.normalized(), "bacino": (osso.call("Hips") as Transform3D).origin.y,
		"curva": nonna._schiena.curva()}


func test_la_schiena_si_raddrizza_e_le_mani_restano_dove_sono() -> void:
	for caso: Array in [[&"focolare", &"stir", &"Focolare", 2.8], [&"tavola", &"knead", &"Tavola", 7.2],
			[&"sala", &"plate", &"Sala", 8.5], [&"orto", &"pick", &"Orto", 2.8]]:
		nonna.salta(caso[0], caso[1])
		nonna.forza_clip(caso[2], caso[3])
		var dopo := _misura()
		nonna._anim.applica()  # la clip com'è, senza correzioni
		var prima := _misura()
		nonna.forza_clip(&"", 0.0)
		assert_lt(dopo.curva, prima.curva * 0.8, "%s: meno curva" % caso[2])
		for mano: String in ["sinistra", "destra"]:
			assert_lt((dopo[mano] as Vector3).distance_to(prima[mano]), 0.03, "%s: mano %s ferma" % [caso[2], mano])
		assert_lt(rad_to_deg((dopo.sguardo as Vector3).angle_to(prima.sguardo)), 6.0, "%s: guarda il lavoro" % caso[2])
		if caso[2] == &"Orto":
			assert_lt(dopo.bacino, prima.bacino - 0.12, "nell'orto scende sulle ginocchia")
