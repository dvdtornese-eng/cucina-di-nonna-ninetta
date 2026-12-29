extends GutTest
## Il gatto sta sulle pietre che si vedono: la cima scritta in animali.gd si confronta con le maglie del muretto,
## in piena e in leggera (cambiando il muro si rimisura e si riscrive).

const Animali := preload("res://animali/animali.gd")
const Z := 4.8


func test_la_cima_del_muretto_e_quella_delle_pietre() -> void:
	var prima: String = Preferenze.scelte.qualita
	for q: String in ["piena", "leggera"]:
		Preferenze.scelte.qualita = q
		var terra := (load("res://mondo/terra/terra.tscn") as PackedScene).instantiate() as Node3D
		add_child(terra)
		for i in 3:
			await get_tree().process_frame
		var facce := _facce(terra)
		var tabella: PackedFloat32Array = Animali.CRESTA_LEGGERA if q == "leggera" else Animali.CRESTA_PIENA
		for i in range(2, 27):
			var x := -3.6 - i * 0.1
			assert_almost_eq(_alto(facce, x), tabella[i], 0.015, "%s, x %.1f" % [q, x])
		terra.free()
	Preferenze.scelte.qualita = prima


## I triangoli disegnati attorno al tratto di muretto del gatto
func _facce(radice: Node) -> PackedVector3Array:
	var zona := AABB(Vector3(-6.6, 0.5, Z - 0.3), Vector3(3.2, 1.4, 0.6))
	var facce := PackedVector3Array()
	for g: GeometryInstance3D in radice.find_children("*", "GeometryInstance3D", true, false):
		var copie: Array = []
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			copie.append([(g as MeshInstance3D).mesh, g.global_transform])
		elif g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				copie.append([mm.mesh, g.global_transform * mm.get_instance_transform(i)])
		for c: Array in copie:
			var t: Transform3D = c[1]
			if not (t * (c[0] as Mesh).get_aabb()).intersects(zona):
				continue
			var f := (c[0] as Mesh).get_faces()
			for i in range(0, f.size(), 3):
				var a := t * f[i]
				var b := t * f[i + 1]
				var d := t * f[i + 2]
				if AABB(a, Vector3.ZERO).expand(b).expand(d).intersects(zona):
					facce.append_array([a, b, d])
	return facce


func _alto(facce: PackedVector3Array, x: float) -> float:
	var alto := -9.0
	for i in range(0, facce.size(), 3):
		var p: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 3.0, Z), Vector3.DOWN, facce[i], facce[i + 1], facce[i + 2])
		if p == null:
			p = Geometry3D.ray_intersects_triangle(Vector3(x, 3.0, Z), Vector3.DOWN, facce[i], facce[i + 2], facce[i + 1])
		if p != null:
			alto = maxf(alto, (p as Vector3).y)
	return alto
