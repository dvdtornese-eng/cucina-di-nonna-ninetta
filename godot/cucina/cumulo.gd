class_name Cumulo
extends MeshInstance3D
## Ciò che si sparge si ammucchia dove cade: una griglia di altezze che cresce sotto il getto e frana quando è troppo
## ripida. Il disegno sta in `cumulo.gdshader`.

const RIPIDA := 0.5  ## pendenza oltre la quale la polvere scivola giù

var celle := 40
var largo := 0.2  ## il lato del piano, in metri

var _alte := PackedFloat32Array()
var _mappa: ImageTexture
var _giro := 0


func prepara(tinta: Color, grumi: float, lato: float = 0.2, fitta: int = 40) -> void:
	largo = lato
	celle = fitta
	_alte.resize(celle * celle)
	var piano := PlaneMesh.new()
	piano.size = Vector2(largo, largo)
	piano.subdivide_width = 62
	piano.subdivide_depth = 62
	mesh = piano
	custom_aabb = AABB(Vector3(-largo / 2, -0.01, -largo / 2), Vector3(largo, 0.08, largo))
	_mappa = ImageTexture.create_from_image(_immagine())
	var m := ShaderMaterial.new()
	m.shader = load("res://cucina/cumulo.gdshader")
	m.set_shader_parameter(&"altezze", _mappa)
	m.set_shader_parameter(&"tinta", tinta)
	m.set_shader_parameter(&"largo", largo)
	m.set_shader_parameter(&"celle", float(celle))
	m.set_shader_parameter(&"grumo", grumi)
	material_override = m
	visible = false


## Aggiunge `quanto` (metri cubi) attorno al punto dove cade, dentro il cerchio `raggio`
func cade(dove: Vector2, quanto: float, raggio: float) -> void:
	visible = true
	var cella := largo / celle
	var c := (dove.limit_length(raggio) + Vector2.ONE * largo / 2) / cella - Vector2.ONE * 0.5
	var sparsa := 0.015 / cella
	var somma := 0.0
	var pesi: Array[float] = []
	var da := Vector2i(maxi(1, int(c.x) - 8), maxi(1, int(c.y) - 8))
	var a := Vector2i(mini(celle - 2, int(c.x) + 9), mini(celle - 2, int(c.y) + 9))
	for y in range(da.y, a.y + 1):
		for x in range(da.x, a.x + 1):
			var w := exp(-Vector2(x - c.x, y - c.y).length_squared() / (2.0 * sparsa * sparsa)) * randf_range(0.5, 1.5)
			pesi.append(w)
			somma += w
	var k := 0
	for y in range(da.y, a.y + 1):
		for x in range(da.x, a.x + 1):
			_alte[y * celle + x] += pesi[k] / somma * quanto / (cella * cella)
			k += 1
	_frana(Vector2i(maxi(1, int(c.x) - 12), maxi(1, int(c.y) - 12)), Vector2i(mini(celle - 2, int(c.x) + 13), mini(celle - 2, int(c.y) + 13)))
	_giro += 1
	if _giro % 2 == 0:
		_mappa.update(_immagine())


## Una forma già fatta (la fontana): `quanto_alto` dà l'altezza in ogni punto, poi i lati franano come farina vera
func modella(quanto_alto: Callable) -> void:
	for y in celle:
		for x in celle:
			_alte[y * celle + x] = maxf(0.0, quanto_alto.call((Vector2(x, y) + Vector2.ONE * 0.5) / celle * largo - Vector2.ONE * largo / 2))
	for i in 4:
		_frana(Vector2i.ONE, Vector2i.ONE * (celle - 2))
	copia(_alte)


## Le altezze di un cumulo già modellato: rifarle costa qualche centesimo di secondo
func copia(alte: PackedFloat32Array) -> void:
	_alte = alte.duplicate()
	_mappa.update(_immagine())
	visible = true


func altezze() -> PackedFloat32Array:
	return _alte


## L'altezza più grande raggiunta dal mucchio
func alto() -> float:
	var h := 0.0
	for v in _alte:
		h = maxf(h, v)
	return h


func _frana(da: Vector2i, a: Vector2i) -> void:
	var salto := RIPIDA * largo / celle
	var sbieco := salto * sqrt(2.0)
	for y in range(da.y, a.y + 1):
		for x in range(da.x, a.x + 1):
			var i := y * celle + x
			# anche di sbieco: con i soli quattro vicini il monte veniva a piramide
			for j: int in [i + 1, i + celle, i - 1, i - celle, i + celle + 1, i + celle - 1, i - celle + 1, i - celle - 1]:
				var d := _alte[i] - _alte[j]
				var tiene := salto if absi(j - i) == 1 or absi(j - i) == celle else sbieco
				if d > tiene:
					var via := (d - tiene) * 0.18
					_alte[i] -= via
					_alte[j] += via


func _immagine() -> Image:
	var img := Image.create_from_data(celle, celle, false, Image.FORMAT_RF, _alte.to_byte_array())
	img.convert(Image.FORMAT_RH)  # a mezza precisione: così il telefono la può sfumare
	return img
