class_name Cumulo
extends MeshInstance3D
## Ciò che si sparge si ammucchia dove cade: una griglia di altezze che cresce sotto il getto e frana quando è troppo
## ripida. Il disegno sta in `cumulo.gdshader`.

const CELLE := 40
const LARGO := 0.2
const RIPIDA := 0.5  ## pendenza oltre la quale la polvere scivola giù

var _alte := PackedFloat32Array()
var _mappa: ImageTexture
var _giro := 0


func prepara(tinta: Color, grumi: float) -> void:
	_alte.resize(CELLE * CELLE)
	var piano := PlaneMesh.new()
	piano.size = Vector2(LARGO, LARGO)
	piano.subdivide_width = 62
	piano.subdivide_depth = 62
	mesh = piano
	custom_aabb = AABB(Vector3(-LARGO / 2, -0.01, -LARGO / 2), Vector3(LARGO, 0.08, LARGO))
	_mappa = ImageTexture.create_from_image(_immagine())
	var m := ShaderMaterial.new()
	m.shader = load("res://cucina/cumulo.gdshader")
	m.set_shader_parameter(&"altezze", _mappa)
	m.set_shader_parameter(&"tinta", tinta)
	m.set_shader_parameter(&"largo", LARGO)
	m.set_shader_parameter(&"celle", float(CELLE))
	m.set_shader_parameter(&"grumo", grumi)
	material_override = m
	visible = false


## Aggiunge `quanto` (metri cubi) attorno al punto dove cade, dentro il cerchio `raggio`
func cade(dove: Vector2, quanto: float, raggio: float) -> void:
	visible = true
	var cella := LARGO / CELLE
	var c := (dove.limit_length(raggio) + Vector2.ONE * LARGO / 2) / cella - Vector2.ONE * 0.5
	var sparsa := 0.015 / cella
	var somma := 0.0
	var pesi: Array[float] = []
	var da := Vector2i(maxi(1, int(c.x) - 8), maxi(1, int(c.y) - 8))
	var a := Vector2i(mini(CELLE - 2, int(c.x) + 9), mini(CELLE - 2, int(c.y) + 9))
	for y in range(da.y, a.y + 1):
		for x in range(da.x, a.x + 1):
			var w := exp(-Vector2(x - c.x, y - c.y).length_squared() / (2.0 * sparsa * sparsa)) * randf_range(0.5, 1.5)
			pesi.append(w)
			somma += w
	var k := 0
	for y in range(da.y, a.y + 1):
		for x in range(da.x, a.x + 1):
			_alte[y * CELLE + x] += pesi[k] / somma * quanto / (cella * cella)
			k += 1
	_frana(Vector2i(maxi(1, int(c.x) - 12), maxi(1, int(c.y) - 12)), Vector2i(mini(CELLE - 2, int(c.x) + 13), mini(CELLE - 2, int(c.y) + 13)))
	_giro += 1
	if _giro % 2 == 0:
		_mappa.update(_immagine())


## L'altezza più grande raggiunta dal mucchio
func alto() -> float:
	var h := 0.0
	for v in _alte:
		h = maxf(h, v)
	return h


func _frana(da: Vector2i, a: Vector2i) -> void:
	var salto := RIPIDA * LARGO / CELLE
	for y in range(da.y, a.y + 1):
		for x in range(da.x, a.x + 1):
			var i := y * CELLE + x
			for j: int in [i + 1, i + CELLE, i - 1, i - CELLE]:
				var d := _alte[i] - _alte[j]
				if d > salto:
					var via := (d - salto) * 0.3
					_alte[i] -= via
					_alte[j] += via


func _immagine() -> Image:
	var img := Image.create_from_data(CELLE, CELLE, false, Image.FORMAT_RF, _alte.to_byte_array())
	img.convert(Image.FORMAT_RH)  # a mezza precisione: così il telefono la può sfumare
	return img
