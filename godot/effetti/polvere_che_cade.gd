class_name PolvereCheCade
extends Node3D
## Farina, zucchero, sale o spezie che scendono dal bordo di una ciotolina: un filo fitto e continuo e una
## nuvoletta bassa dove arriva.

var _filo := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _nube := CPUParticles3D.new()
var _calmo := false
var _testa := 0.0
var _coda := 0.0


## `cristalli`: zucchero e sale scendono a grani netti e quasi senza nuvola
func prepara(colore: Color, cristalli: bool, calmo: bool) -> void:
	_calmo = calmo
	_mat.shader = preload("res://effetti/polvere_che_cade.gdshader")
	_mat.set_shader_parameter(&"colore", Vector3(colore.r, colore.g * 0.985, colore.b * 0.96))
	_mat.set_shader_parameter(&"grana", 1.0 if cristalli else 0.0)
	_mat.render_priority = 2
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_filo.mesh = q
	_filo.material_override = _mat
	_filo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_filo.custom_aabb = AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 0.6, 0.6))
	_filo.visible = false
	add_child(_filo)
	_prepara_nube(colore, 0.12 if cristalli else 0.3)


## Da `da` (il bordo, in coordinate di chi lo ospita) fino all'altezza `fondo`; `si` = sta scendendo
func scende(da: Vector3, fondo: float, si: bool, delta: float) -> void:
	if _calmo:
		return
	if si:
		if _coda > 0.0:
			_testa = 0.0
			_coda = 0.0
		_testa = move_toward(_testa, 1.15, delta * 4.0)
	elif _testa > 0.0:
		_coda = move_toward(_coda, 1.15, delta * 4.0)
		if _coda >= 1.14:
			_testa = 0.0
			_coda = 0.0
	_filo.visible = _testa > 0.0
	var alto := maxf(0.02, da.y - fondo)
	_filo.position = Vector3(da.x, fondo + alto * 0.5, da.z)
	_mat.set_shader_parameter(&"alto", alto)
	_mat.set_shader_parameter(&"largo", 0.05)
	_mat.set_shader_parameter(&"testa", _testa)
	_mat.set_shader_parameter(&"coda", _coda)
	_nube.position = Vector3(da.x, fondo + 0.008, da.z)
	_nube.emitting = si and _testa >= 1.0


func _prepara_nube(colore: Color, velo: float) -> void:
	var p := _nube
	p.amount = 14
	p.lifetime = 0.9
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 95.0
	p.flatness = 0.7  # si allarga sul piano invece di salire
	p.initial_velocity_min = 0.015
	p.initial_velocity_max = 0.045
	p.gravity = Vector3(0, 0.008, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.01
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25
	var cresce := Curve.new()
	cresce.add_point(Vector2(0.0, 0.4))
	cresce.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = cresce
	var q := QuadMesh.new()
	q.size = Vector2(0.062, 0.04)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(colore, velo)
	m.albedo_texture = _sfumata()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.render_priority = 2
	q.material = m
	p.mesh = q
	var sfuma := Gradient.new()
	sfuma.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	sfuma.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = sfuma
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


static var _morbida: ImageTexture


## Una macchia morbida e irregolare, senza orlo netto
static func _sfumata() -> ImageTexture:
	if _morbida:
		return _morbida
	const N := 48
	var r := FastNoiseLite.new()
	r.seed = 5
	r.frequency = 0.14
	var img := Image.create_empty(N, N, true, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var d := Vector2(x + 0.5 - N * 0.5, y + 0.5 - N * 0.5).length() / (N * 0.5)
			var a := clampf(1.0 - d * (1.0 + r.get_noise_2d(x, y) * 0.55), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * (3.0 - 2.0 * a)))
	img.generate_mipmaps()
	_morbida = ImageTexture.create_from_image(img)
	return _morbida
