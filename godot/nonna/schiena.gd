extends RefCounted
## La schiena di chi lavora: ci si china dalle anche. Quando la clip la piega a semicerchio, la schiena si raddrizza,
## il bacino ruota in avanti e va indietro (per le cose a terra scende sulle ginocchia) e la base del collo resta dov'era. Le mani tornano sugli oggetti, lo sguardo
## sul lavoro e i piedi dove li mette la clip.

const LIBERA := 0.12  ## rad: fin qui è la curva di una schiena
const PIENA := 0.35  ## rad: di qui in su si raddrizza del tutto
const TOLTA := 0.9  ## quanta parte della curva si toglie
const DEL_COLLO := 0.55  ## il collo si raddrizza meno: la testa deve restare sul lavoro
const PIEGA_MAX := 0.75  ## rad: oltre non si piega in due, scende sulle ginocchia
const OLTRE := 0.3  ## quanta parte della piega oltre il massimo resta

var _sk: Skeleton3D
var _anca := -1
var _basse: Array[int] = []  ## le vertebre che si raddrizzano
var _collo := -1
var _testa := -1
var _arti: Array = []  ## [sopra, sotto, estremità] di gambe e braccia


func prepara(sk: Skeleton3D) -> void:
	_sk = sk
	_anca = sk.find_bone("mixamorig_Hips")
	_basse = [sk.find_bone("mixamorig_Spine"), sk.find_bone("mixamorig_Spine1"), sk.find_bone("mixamorig_Spine2")]
	_collo = sk.find_bone("mixamorig_Neck")
	_testa = sk.find_bone("mixamorig_Head")
	for nomi: Array in [["UpLeg", "Leg", "Foot"], ["Arm", "ForeArm", "Hand"]]:
		for lato: String in ["Left", "Right"]:
			_arti.append(nomi.map(func(n: String) -> int: return sk.find_bone("mixamorig_%s%s" % [lato, n])))


## di quanto è curva adesso la schiena (rad), dal bacino alla base del collo
func curva() -> float:
	var basso := _sk.get_bone_global_pose(_anca).origin
	var mezzo := _sk.get_bone_global_pose(_basse[1]).origin
	return (mezzo - basso).angle_to(_sk.get_bone_global_pose(_collo).origin - mezzo)


func applica() -> void:
	var quanto := curva()
	var anca := _sk.get_bone_global_pose(_anca)
	var collo := _sk.get_bone_global_pose(_collo).origin
	var verso := (collo - anca.origin).normalized()
	var piega := verso.angle_to(Vector3.UP)
	if quanto <= LIBERA and piega <= PIEGA_MAX:
		return
	var k := TOLTA * smoothstep(LIBERA, PIENA, quanto)
	if piega > PIEGA_MAX:
		verso = verso.rotated(verso.cross(Vector3.UP).normalized(), (piega - PIEGA_MAX) * (1.0 - OLTRE))
	var testa := _sk.get_bone_global_pose(_testa).basis.get_rotation_quaternion()
	var mete := _arti.map(func(a: Array) -> Transform3D: return _sk.get_bone_global_pose(a[2]))
	for osso in _basse:
		_raddrizza(osso, k)
	_raddrizza(_collo, k * DEL_COLLO)
	var ora := _sk.get_bone_global_pose(_collo).origin
	_ruota(_anca, Quaternion((ora - anca.origin).normalized(), verso) * anca.basis.get_rotation_quaternion())
	# il bacino va dove la base del collo resta al suo posto: indietro, e giù se la piega era troppa
	var scarto := collo - _sk.get_bone_global_pose(_collo).origin
	var padre := _sk.get_bone_parent(_anca)
	var sopra := _sk.get_bone_global_pose(padre) if padre >= 0 else Transform3D.IDENTITY
	_sk.set_bone_pose_position(_anca, sopra.affine_inverse() * (_sk.get_bone_global_pose(_anca).origin + scarto))
	_ruota(_testa, testa)
	for i in _arti.size():
		_arto(_arti[i], mete[i])


func _raddrizza(osso: int, k: float) -> void:
	var dritta := _sk.get_bone_rest(osso).basis.get_rotation_quaternion()
	_sk.set_bone_pose_rotation(osso, _sk.get_bone_pose_rotation(osso).slerp(dritta, k))


## dà a un osso quel giro nello spazio dello scheletro
func _ruota(osso: int, giro: Quaternion) -> void:
	var padre := _sk.get_bone_parent(osso)
	var sopra := _sk.get_bone_global_pose(padre).basis.get_rotation_quaternion() if padre >= 0 else Quaternion.IDENTITY
	_sk.set_bone_pose_rotation(osso, (sopra.inverse() * giro).normalized())


## due ossa fino a dove stava l'estremità, con ginocchio o gomito dalla parte di prima
func _arto(ossa: Array, meta: Transform3D) -> void:
	var a := _sk.get_bone_global_pose(ossa[0]).origin
	var b := _sk.get_bone_global_pose(ossa[1]).origin
	var c := _sk.get_bone_global_pose(ossa[2]).origin
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var at := clampf(a.distance_to(meta.origin), absf(ab - bc) + 0.001, ab + bc - 0.001)
	var u := (a - b).normalized()
	var w := (c - b).normalized()
	var asse := u.cross(w)
	asse = asse.normalized() if asse.length() > 0.05 else Vector3.LEFT
	var piega := Quaternion(asse, acos(clampf((ab * ab + bc * bc - at * at) / (2.0 * ab * bc), -1.0, 1.0)) - u.angle_to(w))
	var verso := Quaternion((b + piega * (c - b) - a).normalized(), (meta.origin - a).normalized())
	var su := verso * _sk.get_bone_global_pose(ossa[0]).basis.get_rotation_quaternion()
	var giu := verso * piega * _sk.get_bone_global_pose(ossa[1]).basis.get_rotation_quaternion()
	_ruota(ossa[0], su)
	_ruota(ossa[1], giu)
	_ruota(ossa[2], meta.basis.get_rotation_quaternion())
