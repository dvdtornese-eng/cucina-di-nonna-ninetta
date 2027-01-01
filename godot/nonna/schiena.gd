extends RefCounted
## La schiena di chi lavora: ci si china dalle anche. Quando la clip la piega a semicerchio, la schiena si raddrizza,
## il bacino ruota in avanti e va indietro (per le cose a terra scende sulle ginocchia) e la base del collo resta dov'era. Le mani tornano sugli oggetti, lo sguardo
## sul lavoro e i piedi dove li mette la clip. Qui stanno anche le altre pose di braccia fatte a conti sopra le clip.

const LIBERA := 0.12  ## rad: fin qui è la curva di una schiena
const PIENA := 0.35  ## rad: di qui in su si raddrizza del tutto
const TOLTA := 0.9  ## quanta parte della curva si toglie
const DEL_COLLO := 0.55  ## il collo si raddrizza meno: la testa deve restare sul lavoro
const PIEGA_MAX := 0.75  ## rad: oltre non si piega in due, scende sulle ginocchia
const OLTRE := 0.3  ## quanta parte della piega oltre il massimo resta
## la mano che non lavora (la sinistra): in questi tratti della clip non resta per aria né dietro la schiena
const RIPOSO := {&"Orto": [1.2, 4.2, &"ginocchio"], &"Focolare": [0.9, 7.2, &"fianco"]}
const SGUARDO_GIU := 0.75  ## rad: accovacciata, di quanto china il capo su quel che coglie (il resto lo fanno gli occhi)
const SALITA := 0.7  ## s: quanto ci mette la mano ad appoggiarsi e a staccarsi
const FESTE: Array[StringName] = [&"Festa", &"FestaT"]  ## le braccia di queste clip le rifà `contenta`
const BATTITI_S := 1.5  ## quanto batte le mani prima di tenerle giunte

var chinata := 0.0  ## 0…1: quanto è accovacciata adesso
var _sk: Skeleton3D
var _anca := -1
var _basse: Array[int] = []  ## le vertebre che si raddrizzano
var _collo := -1
var _testa := -1
var _arti: Array = []  ## [sopra, sotto, estremità] di gambe e braccia
var _testa_dritta := Basis.IDENTITY


func prepara(sk: Skeleton3D) -> void:
	_sk = sk
	_anca = sk.find_bone("mixamorig_Hips")
	_basse = [sk.find_bone("mixamorig_Spine"), sk.find_bone("mixamorig_Spine1"), sk.find_bone("mixamorig_Spine2")]
	_collo = sk.find_bone("mixamorig_Neck")
	_testa = sk.find_bone("mixamorig_Head")
	for nomi: Array in [["UpLeg", "Leg", "Foot"], ["Arm", "ForeArm", "Hand"]]:
		for lato: String in ["Left", "Right"]:
			_arti.append(nomi.map(func(n: String) -> int: return sk.find_bone("mixamorig_%s%s" % [lato, n])))
	_testa_dritta = sk.get_bone_global_rest(_testa).basis.orthonormalized()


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
	chinata = smoothstep(PIEGA_MAX, 1.4, piega)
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
	_ruota(_testa, testa.slerp(_su_cosa(mete[3].origin), chinata))
	for i in _arti.size():
		_arto(_arti[i], mete[i])


## il capo rivolto a quel punto, diritto (senza il collo storto) e mai girato oltre una spalla
func _su_cosa(punto: Vector3) -> Quaternion:
	var a := punto - _sk.get_bone_global_pose(_testa).origin
	var lato := clampf(atan2(a.x, maxf(a.z, 0.15)), -0.5, 0.5)
	var piano := Vector3(sin(lato), 0.0, cos(lato))
	var china := clampf(atan2(-a.y, Vector2(a.x, a.z).length()), 0.0, SGUARDO_GIU)
	var avanti := piano * cos(china) + Vector3.DOWN * sin(china)
	var su := (Vector3.UP - avanti * avanti.y).normalized()
	return (Basis(su.cross(avanti), su, avanti) * _testa_dritta).get_rotation_quaternion()


## appoggia la mano libera: sul ginocchio quando è accovacciata, sul fianco al focolare
func appoggia(anim: Object) -> void:
	var libera := 1.0  ## se intanto saluta o gesticola parlando, la mano è del gesto
	for strato: Dictionary in anim.strati:
		if not strato.get("capo", false):
			libera = minf(libera, 1.0 - clampf(float(strato.peso) / 0.9, 0.0, 1.0))
	for nome: StringName in RIPOSO:
		var peso: float = anim.peso(nome)
		if peso <= 0.001:
			continue
		var r: Array = RIPOSO[nome]
		var t: float = anim.tempo_di(nome)
		var k := libera * peso * smoothstep(r[0], r[0] + SALITA, t) * (1.0 - smoothstep(r[1] - SALITA, r[1], t))
		if k > 0.001:
			_posa_mano(r[2], k)


## la contentezza: batte le mani piano davanti al petto, poi le tiene giunte, e fa sì col capo
func contenta(anim: Object) -> void:
	for strato: Dictionary in anim.strati:
		if not strato.nome in FESTE:
			continue
		var k := smoothstep(0.0, 0.5, float(strato.peso))
		var t := float(strato.t)
		var aperte := 0.0
		if t < BATTITI_S:
			aperte = 0.07 * absf(sin(t * TAU * 1.4)) * smoothstep(0.25, 0.5, t) * (1.0 - smoothstep(1.1, BATTITI_S, t))
		var petto := _sk.get_bone_global_pose(_basse[2]).origin + Vector3(0.0, -0.05, 0.24)
		for lato: float in [1.0, -1.0]:
			var i := 2 if lato > 0.0 else 3
			_mano(i, petto + Vector3(lato * (0.028 + aperte), 0.0, 0.0), Vector3(-lato * 0.25, 0.8, 0.55),
					Vector3(-lato, 0.0, 0.0), Vector3(lato * 0.6, -1.0, 0.0), k)
		var cenno := 0.13 * sin(clampf((t - 0.5) / 1.4, 0.0, 1.0) * TAU * 1.5)
		_ruota(_testa, Quaternion(Vector3.RIGHT, maxf(cenno, 0.0) * k) * _sk.get_bone_global_pose(_testa).basis.get_rotation_quaternion())
		return


## porta la mano (2 la sinistra, 3 la destra) in «meta», con le dita e il palmo rivolti là e il gomito verso «polo»
func _mano(i: int, meta: Vector3, dita: Vector3, palmo: Vector3, polo: Vector3, k: float) -> void:
	var braccio: Array = _arti[i]
	var riposo := _sk.get_bone_global_rest(braccio[2]).basis.orthonormalized()
	var ora := _sk.get_bone_global_pose(braccio[2])
	var giro := _telaio(dita, palmo) * _telaio(riposo.y, Vector3.DOWN).transposed() * riposo
	var q := ora.basis.get_rotation_quaternion().slerp(giro.get_rotation_quaternion(), k)
	_arto(braccio, Transform3D(Basis(q), ora.origin.lerp(meta, k)))
	_gomito(braccio, polo, k)


func _posa_mano(dove: StringName, k: float) -> void:
	var meta: Vector3
	var dita: Vector3
	var palmo: Vector3
	var gomito: Vector3
	if dove == &"ginocchio":
		var su := _sk.get_bone_global_pose(_arti[0][0]).origin
		var giu := _sk.get_bone_global_pose(_arti[0][1]).origin
		meta = su.lerp(giu, 0.8) + Vector3(0.04, 0.14, 0)
		dita = Vector3(-0.3, -0.5, 1.0)
		palmo = Vector3.DOWN
		gomito = Vector3(1.0, 0.3, -0.1)
	else:
		meta = _sk.get_bone_global_pose(_anca).origin + Vector3(0.31, 0.12, -0.01)
		dita = Vector3(-0.2, -0.6, 1.0)
		palmo = Vector3(-1.0, -0.4, 0.0)
		gomito = Vector3(1.0, 0.0, -0.4)
	_mano(2, meta, dita, palmo, gomito, k)


static func _telaio(avanti: Vector3, sotto: Vector3) -> Basis:
	var a := avanti.normalized()
	var b := (sotto - a * sotto.dot(a)).normalized()
	return Basis(a, b, a.cross(b))


## gira il gomito intorno alla linea spalla-mano, verso dove si vede l'avambraccio
func _gomito(ossa: Array, polo: Vector3, k: float) -> void:
	var a := _sk.get_bone_global_pose(ossa[0]).origin
	var asse := (_sk.get_bone_global_pose(ossa[2]).origin - a).normalized()
	var ora := _sk.get_bone_global_pose(ossa[1]).origin - a
	ora -= asse * ora.dot(asse)
	var vuole := polo - asse * polo.dot(asse)
	if ora.length() < 0.01 or vuole.length() < 0.01:
		return
	var mano := _sk.get_bone_global_pose(ossa[2]).basis.get_rotation_quaternion()
	_ruota(ossa[0], Quaternion(asse, ora.signed_angle_to(vuole, asse) * k) * _sk.get_bone_global_pose(ossa[0]).basis.get_rotation_quaternion())
	_ruota(ossa[2], mano)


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
