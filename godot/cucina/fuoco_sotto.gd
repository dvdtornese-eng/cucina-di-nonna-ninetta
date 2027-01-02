extends Node3D
## Il fuoco sotto la pentola del gesto: tante lingue piccole tutt'attorno al fondo, più alte dietro, che non entrano
## mai nella pentola (quelle del focolare di casa, alte, la attraversavano: durante il gesto si spengono), e qualche
## favilla. È una mesh sola: un disegno.

const FUORI := 20  ## lingue in vista attorno al fondo
const SOTTO := 10  ## più basse, sotto la pancia
const FAVILLE := 5
const BASE := -0.085

var _spente: Array[VisualInstance3D] = []  ## le lingue e le faville di casa tolte dalla vista
var _fuoco: ShaderMaterial


## Più o meno alto (1 = com'è di solito): riscalda.gd lo alza sventolando
func ravviva(quanto: float) -> void:
	_fuoco.set_shader_parameter(&"altezza", quanto)


## `raggio` della pentola; il fondo sta in y = 0 del gesto
func prepara(raggio: float, calmo: bool) -> void:
	_fuoco = ShaderMaterial.new()
	_fuoco.shader = load("res://cucina/fiamma_bassa.gdshader")
	_fuoco.set_shader_parameter(&"mosso", 0.0 if calmo else 1.0)
	var caso := RandomNumberGenerator.new()
	caso.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in FUORI + SOTTO + FAVILLE:
		var sotto := i >= FUORI and i < FUORI + SOTTO
		var favilla := i >= FUORI + SOTTO
		var a := TAU * (i + 0.5) / (SOTTO if sotto else FUORI) + caso.randf_range(-0.14, 0.14)
		var lontano := raggio * (caso.randf_range(0.55, 0.75) if sotto else caso.randf_range(1.0, 1.16))
		# il davanti è verso chi guarda (+z): lì le lingue restano basse per non coprire la pentola
		var davanti := (clampf(sin(a), -1.0, 1.0) + 1.0) / 2.0
		var alta := lerpf(0.12, 0.066, davanti) * caso.randf_range(0.7, 1.2)
		if sotto:
			alta = caso.randf_range(0.062, 0.085)
		elif favilla:
			a = caso.randf() * TAU
			alta = -1.0
		var verso := Vector3(cos(a), 0, sin(a))
		var seme := caso.randf()
		for uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_normal(-verso)
			st.set_uv(uv)
			st.set_uv2(Vector2(seme, alta))
			st.add_vertex(verso * lontano + Vector3(0, BASE, 0))
	var n := Forme.pezzo(self, st.commit(), _fuoco, Vector3.ZERO)
	n.custom_aabb = AABB(Vector3(-0.3, -0.12, -0.3), Vector3(0.6, 0.5, 0.6))
	# il riverbero della brace sotto
	var alone := Forme.ombra(self, raggio * 3.3, raggio * 3.3, Vector3(0, -0.082, 0), 1.0)
	var mat := alone.material_override as StandardMaterial3D
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	(mat.albedo_texture as GradientTexture2D).gradient.colors = PackedColorArray([Color(1.0, 0.42, 0.06, 0.6), Color(0.9, 0.24, 0.02, 0.35), Color(0.6, 0.1, 0.0, 0.0)])


## Toglie dalla vista le lingue del focolare vicine alla pentola (non si tocca la casa: tornano com'erano)
func spegni_casa(casa: Node, vicino: Vector3) -> void:
	var fuoco := casa.find_child("Fuoco", true, false)
	if fuoco == null:
		return
	for n: Node in fuoco.get_children():
		var m := n as VisualInstance3D
		if m == null or m.global_position.distance_to(vicino) >= 0.8:
			continue
		# le lingue, e le faville che salivano davanti al tegame: parevano fiammelle sopra l'olio
		var lingua := m is MeshInstance3D and (m as MeshInstance3D).material_override is ShaderMaterial \
			and ((m as MeshInstance3D).material_override as ShaderMaterial).shader == FuocoCasa.FIAMMA
		if lingua or m is CPUParticles3D:
			m.layers = 0
			_spente.append(m)


func _exit_tree() -> void:
	for m in _spente:
		if is_instance_valid(m):
			m.layers = 1
