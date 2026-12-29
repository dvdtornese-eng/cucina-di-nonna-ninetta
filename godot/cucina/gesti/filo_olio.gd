extends Node3D
## L'olio a crudo che cade dove va il dito: un filo lucido e trasparente che segue la mano e, lungo la strada,
## chiazze di forma diversa che si allargano sul piatto.

const MEZZO := 0.0023  ## m, mezza larghezza media del filo
const OGNI := 8  ## punti del filo fra una chiazza e l'altra
const CHIAZZE := 36
const ALLARGA := 1.3  ## s, quanto ci mette una chiazza ad aprirsi

var chiazze := MultiMeshInstance3D.new()
var _nastro := ArrayMesh.new()
var _vertici := PackedVector3Array()
var _normali := PackedVector3Array()
var _colori := PackedColorArray()
var _indici := PackedInt32Array()
var _prima := Vector3.INF  ## il punto precedente dello stesso tratto
var _nel_tratto := 0
var _punti := 0
var _nate := PackedFloat32Array()  ## secondi di vita di ogni chiazza
var _poste: Array[Transform3D] = []
var _caso := RandomNumberGenerator.new()


func _init() -> void:
	_caso.seed = 31
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic_specular = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n := MeshInstance3D.new()
	n.name = "Filo"
	n.mesh = _nastro
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _chiazza()
	mm.instance_count = CHIAZZE
	mm.visible_instance_count = 0
	chiazze.name = "Chiazze"
	chiazze.multimesh = mm
	chiazze.material_override = mat
	chiazze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chiazze.custom_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.15, 0.4))
	add_child(chiazze)


## Una macchia di raggio circa 1: bordo irregolare e sottile, un poco gonfia nel mezzo
func _chiazza() -> ArrayMesh:
	const GIRO := 20
	var v := PackedVector3Array([Vector3(0, 0.09, 0)])
	var nn := PackedVector3Array([Vector3.UP])
	var c := PackedColorArray([Color(0.74, 0.62, 0.0, 0.34)])
	var ind := PackedInt32Array()
	for i in GIRO:
		var a := TAU * i / GIRO
		var d := Vector3(cos(a), 0, sin(a))
		var r := 1.0 + 0.28 * sin(a * 3.0 + 0.7) + 0.17 * sin(a * 5.0 + 2.1)
		v.append(d * r)
		nn.append((Vector3.UP + d * 0.55).normalized())
		c.append(Color(0.66, 0.54, 0.0, 0.6))  # sull'orlo l'olio fa il menisco: più denso
		ind.append_array([0, 1 + i, 1 + (i + 1) % GIRO])
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = v
	dati[Mesh.ARRAY_NORMAL] = nn
	dati[Mesh.ARRAY_COLOR] = c
	dati[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return m


## Un altro punto del filo
func aggiungi(p: Vector3) -> void:
	var lungo := p - _prima if _prima != Vector3.INF else Vector3.RIGHT
	var lato := Vector3(-lungo.z, 0, lungo.x).normalized()
	# la mano non versa mai uguale: il filo si ingrossa e si assottiglia
	var largo := MEZZO * (1.0 + 0.45 * sin(_punti * 0.53) + 0.3 * sin(_punti * 1.31 + 1.0))
	if _nel_tratto == 0:
		largo *= 0.4
	var k := _vertici.size()
	_vertici.append_array([p - lato * largo, p + Vector3(0, largo * 0.55, 0), p + lato * largo])
	_normali.append_array([(Vector3.UP - lato).normalized(), Vector3.UP, (Vector3.UP + lato).normalized()])
	_colori.append_array([Color(0.62, 0.5, 0.0, 0.6), Color(0.8, 0.66, 0.02, 0.88), Color(0.62, 0.5, 0.0, 0.6)])
	if _nel_tratto > 0:
		var j := k - 3
		_indici.append_array([j, k, j + 1, k, k + 1, j + 1, j + 1, k + 1, j + 2, k + 1, k + 2, j + 2])
	if _punti % OGNI == 0:
		_posa_chiazza(p + lato * _caso.randf_range(-0.005, 0.005))
	_prima = p
	_nel_tratto += 1
	_punti += 1
	if _indici.is_empty():
		return
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = _vertici
	dati[Mesh.ARRAY_NORMAL] = _normali
	dati[Mesh.ARRAY_COLOR] = _colori
	dati[Mesh.ARRAY_INDEX] = _indici
	_nastro.clear_surfaces()
	_nastro.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)


## Il dito si è alzato: il prossimo punto comincia un tratto nuovo
func stacca() -> void:
	_prima = Vector3.INF
	_nel_tratto = 0


func _posa_chiazza(p: Vector3) -> void:
	var mm := chiazze.multimesh
	var i := _poste.size()
	if i >= CHIAZZE:
		return
	var r := _caso.randf_range(0.005, 0.013)
	var base := Basis(Vector3.UP, _caso.randf() * TAU).scaled_local(Vector3(r * _caso.randf_range(1.0, 1.6), r, r * _caso.randf_range(0.65, 1.0)))
	_poste.append(Transform3D(base, p - Vector3(0, 0.0004, 0)))
	_nate.append(0.0)
	_apri(i)
	mm.visible_instance_count = i + 1


func _apri(i: int) -> void:
	var k := lerpf(0.4, 1.0, ease(minf(1.0, _nate[i] / ALLARGA), 0.4))
	var t := _poste[i]
	chiazze.multimesh.set_instance_transform(i, Transform3D(t.basis.scaled_local(Vector3(k, 1.0, k)), t.origin))


func _process(delta: float) -> void:
	for i in _nate.size():
		if _nate[i] < ALLARGA:
			_nate[i] += delta
			_apri(i)
