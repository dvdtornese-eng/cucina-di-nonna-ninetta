extends GutTest
## In ogni posto, con la vista del telefono e quella del computer (lì la camera può stare alta), la nonna guarda chi
## gioca senza rovesciare la testa: il viso non sale oltre una quindicina di gradi e collo e testa restano naturali

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 30.0
const VISTE := {"telefono": Rect2(0, 70, 390, 330), "computer": Rect2(0, 0, 900, 720)}
const SU_MAX := 19.0  ## gradi: i 15 dello sguardo più il respiro
const PETTO_MAX := 116.0  ## gradi: testa rispetto al petto; piegata in due nell'orto alza il viso per farsi vedere

var nonna: Nonna
var camera: CameraNonna


func before_each() -> void:
	seed(11)
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	camera = (load("res://camera/camera.tscn") as PackedScene).instantiate()
	add_child(camera)
	camera.set_process(false)


func after_each() -> void:
	camera.free()
	nonna.free()


func test_in_ogni_posto_la_testa_resta_naturale() -> void:
	var sk := nonna.scheletro()
	var testa := sk.find_bone("mixamorig_Head")
	var collo := sk.find_bone("mixamorig_Neck")
	var petto := sk.get_bone_parent(collo)
	for vista: String in VISTE:
		for luogo: StringName in Luoghi.stazioni():
			nonna.salta(luogo, Luoghi.ATTO_GIRO.get(luogo, &""))
			camera.inquadra_libero(VISTE[vista])
			camera.salta_dietro()
			var peggio := {"su": -90.0, "testa": 0.0, "collo": 0.0}
			var quando := ""
			for i in 600:
				if i % 150 == 0:
					nonna.guarda_chi_gioca(3.0)
				nonna.passo_mondo(DT)
				camera.passo_camera(DT)
				var giro := func(osso: int) -> Quaternion:
					return sk.get_bone_global_pose(osso).basis.get_rotation_quaternion() * sk.get_bone_global_rest(osso).basis.get_rotation_quaternion().inverse()
				var su := rad_to_deg(asin(clampf((giro.call(testa) * Vector3.BACK).y, -1.0, 1.0)))
				if su > peggio.su:
					peggio.su = su
					quando = "%.1f s, %s" % [i * DT, nonna._anim.corrente()]
				peggio.testa = maxf(peggio.testa, rad_to_deg((giro.call(testa) as Quaternion).angle_to(giro.call(petto))))
				peggio.collo = maxf(peggio.collo, rad_to_deg((giro.call(collo) as Quaternion).angle_to(giro.call(petto))))
			gut.p("    %s %s: su %.0f (%s) testa %.0f collo %.0f" % [vista, luogo, peggio.su, quando, peggio.testa, peggio.collo])
			assert_lt(peggio.su, SU_MAX, "%s %s: il viso in su (°)" % [vista, luogo])
			assert_lt(peggio.testa, PETTO_MAX, "%s %s: testa rispetto al petto (°)" % [vista, luogo])
