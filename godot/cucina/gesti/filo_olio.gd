extends MeshInstance3D
## L'olio a crudo che cade dove va il dito: un filo che segue la mano e qualche chiazza tonda che si allarga. Tutto
## sta in una maschera stesa su una superficie sola, che posa sul piatto e sui pezzi.

const Portata := preload("res://cucina/portata.gd")
const LATO := 0.256  ## m, il quadrato coperto dalla maschera
const LATI := 192  ## punti della maschera per lato
const SFUMA := 0.004  ## m, come nello shader
const MEZZO := 0.0023  ## m, mezza larghezza media del filo
const OGNI := 20  ## punti del filo fra una chiazza e l'altra
const ALLARGA := 1.3  ## s, quanto ci mette una chiazza ad aprirsi

var punti := 0
var _maschera := PackedByteArray()
var _immagine: Image
var _tessitura: ImageTexture
var _sporca := false
var _prima := Vector2.INF  ## il punto precedente dello stesso tratto
var _chiazze: Array = []  ## [centro, raggio finale, secondi di vita]
var _caso := RandomNumberGenerator.new()


func _init() -> void:
	_caso.seed = 31
	_maschera.resize(LATI * LATI)
	_immagine = Image.create_from_data(LATI, LATI, false, Image.FORMAT_R8, _maschera)
	_tessitura = ImageTexture.create_from_image(_immagine)
	var m := ShaderMaterial.new()
	m.shader = preload("res://cucina/filo_olio.gdshader")
	m.set_shader_parameter(&"maschera", _tessitura)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## La superficie dell'olio segue il fondo del piatto e scavalca i pezzi: a cerchi e spicchi attorno al centro
func stendi(riga: Array, pezzi: Array[MultiMeshInstance3D]) -> void:
	const CERCHI := 26
	const SPICCHI := 48
	var gobbe: Array = []  # [x, z, raggio, cima] di ogni pezzo già posato
	for n in pezzi:
		var mm := n.multimesh
		var cassa := mm.mesh.get_aabb()
		var quanti := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		for i in quanti:
			var c := n.transform * mm.get_instance_transform(i) * cassa
			gobbe.append([c.get_center().x, c.get_center().z, maxf(c.size.x, c.size.z) * 0.55, c.end.y])
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	for i in CERCHI + 1:
		var r := LATO / 2.0 * i / CERCHI
		for j in SPICCHI:
			var a := TAU * j / SPICCHI
			var x := cos(a) * r
			var z := sin(a) * r
			var y := Portata.su(riga, minf(r, 0.12)) + 0.004
			for g: Array in gobbe:
				var d := Vector2(x - g[0], z - g[1]).length()
				if d < g[2]:
					y = maxf(y, lerpf(y, g[3] - 0.001, smoothstep(g[2], g[2] * 0.4, d)))
			v.append(Vector3(x, y, z))
			nn.append(Vector3.UP)
			uv.append(Vector2(x, z) / LATO + Vector2(0.5, 0.5))
			if i < CERCHI:
				var qui := i * SPICCHI + j
				var poi := i * SPICCHI + (j + 1) % SPICCHI
				ind.append_array([qui, qui + SPICCHI, poi + SPICCHI, qui, poi + SPICCHI, poi])
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = v
	dati[Mesh.ARRAY_NORMAL] = nn
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	mesh = m


## Un altro punto del filo
func aggiungi(p: Vector3) -> void:
	var qui := Vector2(p.x, p.z)
	# la mano non versa mai uguale: il filo si ingrossa e si assottiglia
	var largo := MEZZO * (1.0 + 0.3 * sin(punti * 0.47) + 0.18 * sin(punti * 1.21 + 1.0))
	_macchia(_prima if _prima != Vector2.INF else qui, qui, largo)
	if punti % OGNI == 0:
		var dove := qui + Vector2(_caso.randf_range(-0.003, 0.003), _caso.randf_range(-0.003, 0.003))
		_chiazze.append([dove, _caso.randf_range(0.0062, 0.0105), 0.0])
		_macchia(dove, dove, _chiazze[-1][1] * 0.45)
	_prima = qui
	punti += 1
	visible = true


## Il dito si è alzato: il prossimo punto comincia un tratto nuovo
func stacca() -> void:
	_prima = Vector2.INF


## Segna nella maschera il tratto da `a` a `b` con le punte tonde: dove si incontra con altro olio vale il più grande
func _macchia(a: Vector2, b: Vector2, raggio: float) -> void:
	var passo := LATO / LATI
	var oltre := raggio + SFUMA
	var da := (Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * oltre + Vector2.ONE * LATO / 2.0) / passo
	var fino := (Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * oltre + Vector2.ONE * LATO / 2.0) / passo
	var ab := b - a
	var lungo := maxf(1e-9, ab.length_squared())
	for py in range(maxi(0, int(da.y)), mini(LATI, int(fino.y) + 1)):
		for px in range(maxi(0, int(da.x)), mini(LATI, int(fino.x) + 1)):
			var p := Vector2((px + 0.5) * passo, (py + 0.5) * passo) - Vector2.ONE * LATO / 2.0
			var d := p.distance_to(a + ab * clampf((p - a).dot(ab) / lungo, 0.0, 1.0))
			var valore := int(clampf(0.5 + (raggio - d) / (2.0 * SFUMA), 0.0, 1.0) * 255.0)
			var k := py * LATI + px
			if valore > _maschera[k]:
				_maschera[k] = valore
	_sporca = true


func _process(delta: float) -> void:
	for c: Array in _chiazze:
		if c[2] < ALLARGA:
			c[2] += delta
			_macchia(c[0], c[0], c[1] * lerpf(0.45, 1.0, ease(minf(1.0, c[2] / ALLARGA), 0.4)))
	if _sporca:
		_sporca = false
		_immagine.set_data(LATI, LATI, false, Image.FORMAT_R8, _maschera)
		_tessitura.update(_immagine)
