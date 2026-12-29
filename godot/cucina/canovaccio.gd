extends MeshInstance3D
## «Copri la pasta e falla riposare»: sul panetto che sta sul tavolo va il canovaccio. Se ne va al passo dopo
## o uscendo dalla cucina.

const Cibo := preload("res://cucina/cibo.gd")
const FITTO := 36  ## quadretti per lato
const TELA := Color("efe8da")
const RIGA := Color("54729c")


static func serve(passo: Dictionary) -> bool:
	var testo := str(passo.get("testo", "")).to_lower()
	return str(passo.get("azione", "")) == "wait" and Cibo.dice(testo, "copri(la|te)?\\b") and Cibo.dice(testo, "(ripos|lievit)")


func _ready() -> void:
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Eventi.passo_ricetta.connect(func(_slug: String, _indice: int, passo: Dictionary) -> void:
		if serve(passo):
			_copri()
		else:
			visible = false)
	Eventi.vista_cambiata.connect(func(vista: StringName, _slug: String) -> void:
		if vista != &"cucina":
			visible = false)


func _copri() -> void:
	if not Gioco.nonna:
		return
	var trovati := Gioco.nonna.find_children("og_pasta", "MeshInstance3D", true, false)
	if trovati.is_empty():
		return
	var pasta := trovati[0] as MeshInstance3D
	var ingombro: AABB = pasta.global_transform * pasta.get_aabb()
	mesh = tela(maxf(ingombro.size.x, ingombro.size.z) / 2.0, ingombro.size.y)
	var stoffa := StandardMaterial3D.new()
	stoffa.vertex_color_use_as_albedo = true
	stoffa.vertex_color_is_srgb = true
	stoffa.roughness = 0.95
	stoffa.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = stoffa
	var centro := ingombro.get_center()
	global_transform = Transform3D(Basis(Vector3.UP, 0.35), Vector3(centro.x, ingombro.position.y, centro.z))
	visible = true


## `u` va da -0,5 a 0,5: due righe per parte, una larga e una sottile
static func _riga(u: float) -> bool:
	return absf(absf(u) - 0.22) < 0.028 or absf(absf(u) - 0.3) < 0.012


## Un telo quadrato posato su un panetto di raggio `r` e alto `alto`: segue la cupola, poi scende sul tavolo a pieghe
static func tela(r: float, alto: float) -> ArrayMesh:
	var lato := r * 2.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in FITTO + 1:
		for j in FITTO + 1:
			var p := Vector2(float(i) / FITTO - 0.5, float(j) / FITTO - 0.5) * lato
			var d := p.length() / r
			var su := alto * sqrt(maxf(0.0, 1.0 - d * d * 0.8)) if d < 1.0 else alto * 0.447 * (1.0 - smoothstep(1.0, 1.3, d))
			var piega := 0.006 * sin(p.angle() * 9.0) * smoothstep(0.55, 1.15, d)
			# a righe incrociate: da lontano un telo bianco pareva una ciotola rovesciata
			var rx := _riga(p.x / lato)
			var rz := _riga(p.y / lato)
			st.set_color(RIGA.darkened(0.15) if rx and rz else (RIGA if rx or rz else TELA))
			st.add_vertex(Vector3(p.x, maxf(0.003, su + 0.006 + piega), p.y))
	for i in FITTO:
		for j in FITTO:
			var a := i * (FITTO + 1) + j
			for k: int in [a, a + FITTO + 1, a + 1, a + 1, a + FITTO + 1, a + FITTO + 2]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()
