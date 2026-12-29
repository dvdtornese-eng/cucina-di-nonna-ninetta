extends GutTest
## Gli zoccoli disegnati dell'asino poggiano sul terreno (al belvedere il suolo è in costa): si guarda la maglia
## vestita, non i bersagli della cinematica, che dicono «a terra» anche quando lo zoccolo sta per aria


func test_gli_zoccoli_toccano_terra() -> void:
	var animali := (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child_autofree(animali)
	animali.set_process(false)
	var asino: Bestia
	for b in animali.bestie:
		if b.specie == &"asino":
			asino = b
	var corpo: Quadrupede = asino.get("corpo")
	for stato: StringName in [&"guarda", &"bruca"]:
		asino.cambia(stato, 60.0)
		for i in 90:
			asino.get("vezzi").smetti()  # se in quel momento batte lo zoccolo, è giusto che stia per aria
			asino.aggiorna(1.0 / 30.0)
		var fondo := _fondo_zoccoli(corpo)
		assert_eq(fondo.size(), 4, "quattro zoccoli")
		for osso: String in fondo:
			assert_almost_eq(float(fondo[osso]), 0.0, 0.015, "%s, %s: sul terreno" % [stato, osso])


## Per ogni zoccolo, quanto sta sopra (+) il terreno il suo punto più basso
func _fondo_zoccoli(corpo: Quadrupede) -> Dictionary:
	var sk := corpo.scheletro
	var fondo := {}
	for m: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		var ar := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var ossa: PackedInt32Array = ar[Mesh.ARRAY_BONES]
		var pesi: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
		var per := ossa.size() / v.size()
		for i in v.size():
			var punto := Vector3.ZERO
			var primo := i * per
			for k in range(i * per, i * per + per):
				var b := ossa[k]
				var osso := sk.find_bone(m.skin.get_bind_name(b)) if m.skin.get_bind_name(b) != &"" else m.skin.get_bind_bone(b)
				punto += (sk.global_transform * sk.get_bone_global_pose(osso) * m.skin.get_bind_pose(b) * v[i]) * pesi[k]
				if pesi[k] > pesi[primo]:
					primo = k
			var nome := str(m.skin.get_bind_name(ossa[primo]))
			if nome == "":
				nome = sk.get_bone_name(m.skin.get_bind_bone(ossa[primo]))
			if "_pie_" in nome:
				fondo[nome] = minf(fondo.get(nome, 9.0), punto.y - Quote.altezza(punto.x, punto.z))
	return fondo
