extends GutTest
## Le mani del modello restano piccole anche mentre si muove: nessuna clip e nessuno strato ne rimette la misura


func test_le_mani_restano_piccole() -> void:
	var nonna := (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	await wait_process_frames(30)
	var sk: Skeleton3D = nonna.get("_scheletro")
	for lato: String in ["Left", "Right"]:
		var scala := sk.get_bone_pose_scale(sk.find_bone("mixamorig_%sHand" % lato))
		assert_almost_eq(scala.x, 0.89, 0.001, lato)
