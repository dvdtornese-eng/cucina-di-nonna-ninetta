extends Control
## La pioggia di petali della festa: pochi, grandi e lenti. Gelsomino, mandorlo, bouganville e foglie d'ulivo.
## Cadono una volta sola su tutto lo schermo, dondolando, poi il livello si toglie da sé. Non prendono il dito.

const QUANTI_STRETTO := 18
const QUANTI_LARGO := 30
const DURATA_S := 6.0
const SFUMA_S := 1.2  ## negli ultimi secondi svaniscono
const COLORI: Array[Color] = [Color("fbf3e6"), Color("efc9cd"), Color("fbf3e6"), Color("b4577f"), Color("94a37a")]

static var _petalo: ImageTexture

var _dove := PackedVector2Array()
var _moto := PackedVector2Array()  ## punti al secondo
var _fase := PackedFloat32Array()
var _lato := PackedFloat32Array()
var _tinta := PackedColorArray()
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not _petalo:
		_petalo = _disegna_petalo()
	var area := get_viewport_rect().size
	var quanti := QUANTI_LARGO if area.x >= 600.0 else QUANTI_STRETTO
	for i in quanti:
		# partono sopra lo schermo, a ondate: i primi subito, gli ultimi dopo un paio di secondi
		_dove.append(Vector2(randf() * area.x, -20.0 - randf() * area.y * 0.75))
		_moto.append(Vector2(randf_range(-18.0, 18.0), randf_range(0.14, 0.24) * area.y))
		_fase.append(randf() * TAU)
		_lato.append(randf_range(15.0, 25.0))
		_tinta.append(COLORI[i % COLORI.size()])


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)  # come il piatto: un intoppo non li fa saltare a terra
	_t += delta
	if _t >= DURATA_S:
		set_process(false)
		get_parent().queue_free()
		return
	for i in _dove.size():
		var dondolo := sin(_t * 2.2 + _fase[i]) * 34.0
		_dove[i] += Vector2(_moto[i].x + dondolo, _moto[i].y * (0.85 + 0.15 * cos(_t * 3.1 + _fase[i]))) * delta
	modulate.a = clampf((DURATA_S - _t) / SFUMA_S, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var sotto := size.y + 20.0
	for i in _dove.size():
		var p := _dove[i]
		if p.y < -20.0 or p.y > sotto:
			continue
		# il petalo si rigira cadendo: stretto di taglio, largo di faccia
		var giro := _fase[i] + sin(_t * 1.7 + _fase[i]) * 1.4
		var faccia := maxf(0.45, absf(cos(_t * 3.4 + _fase[i] * 2.0)))
		draw_set_transform(p, giro, Vector2(_lato[i] * faccia, _lato[i]))
		draw_texture_rect(_petalo, Rect2(-0.5, -0.5, 1.0, 1.0), false, _tinta[i])


## Un petalo vero: stretto all'attacco, largo e un poco intaccato in cima, con la piega al centro
static func _disegna_petalo() -> ImageTexture:
	const N := 32
	var img := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		var v := (y + 0.5) / N * 2.0 - 1.0  # -1 punta, 1 fondo
		var largo := 0.66 * pow(maxf(0.0, 1.0 - v * v), 0.6) * (0.62 - 0.38 * v)
		for x in N:
			var u := (x + 0.5) / N * 2.0 - 1.0 - 0.1 * v * v  # appena storto
			var cima := -0.96 + 0.2 * maxf(0.0, 1.0 - absf(u) * 4.0)  # la tacca in punta
			var dentro := clampf((largo - absf(u)) * N / 2.0 + 0.5, 0.0, 1.0) * clampf((v - cima) * N / 2.0 + 0.5, 0.0, 1.0)
			var piega := exp(-u * u * 90.0) * clampf(v + 0.3, 0.0, 1.0)
			var luce := 0.96 - 0.3 * clampf(v, 0.0, 1.0) - 0.1 * piega + 0.04 * signf(u)
			img.set_pixel(x, y, Color(luce, luce, luce, dentro * 0.93))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
