extends GutTest
## Ciò che sta su tavoli, madie e mensole deve toccare il suo appoggio: il fondo di ogni oggetto del modello
## (e della spianatoia) si confronta con la superficie che ha sotto.

const SCARTO := 0.01  ## m: più di così l'oggetto si vede sollevato
const QUOTE := Vector2(0.5, 1.9)  ## fra queste altezze un oggetto piccolo sta su un mobile o un ripiano
## appesi al muro o appoggiati a una rastrelliera di taglio: non hanno un piano sotto
const APPESI: Array[String] = ["piatti", "rame", "Vedute", "finestra_", "guscio_"]

var _maglie: Array[Dictionary] = []  ## {cosa, scatola, facce}


func test_ogni_oggetto_tocca_il_suo_appoggio() -> void:
	var modello := ModelloCasa.new(false)
	add_child_autofree(modello.radice)
	modello.radice.add_child(ManiCasa.spianatoia(StandardMaterial3D.new()))
	var dettagli := DettagliCasa.new()  # fanno anche da appoggio: il treppiede, le mensole fatte a mano
	dettagli.costruisci(modello.radice)
	add_child_autofree(dettagli)
	for n: MeshInstance3D in modello.radice.find_children("*", "MeshInstance3D", true, false):
		var t := n.global_transform
		var cosa: Node = n  # l'oggetto intero: il figlio della radice (o del modello aggiunto) che contiene la maglia
		while cosa.get_parent() != modello.radice and not str(cosa.get_parent().name).begins_with("interni-"):
			cosa = cosa.get_parent()
		var facce := t * n.mesh.get_faces()
		_maglie.append({"cosa": cosa, "scatola": t * n.mesh.get_aabb(), "facce": facce})

	var oggetti: Dictionary = {}  ## cosa -> scatola
	for m in _maglie:
		oggetti[m.cosa] = (oggetti[m.cosa] as AABB).merge(m.scatola) if oggetti.has(m.cosa) else m.scatola
	var guardati := 0
	var sollevati: PackedStringArray = []
	for cosa: Node in oggetti:
		var s: AABB = oggetti[cosa]
		var nome := str(cosa.name)
		if s.position.y < QUOTE.x or s.position.y > QUOTE.y or maxf(s.size.x, s.size.z) > 0.7 or s.size.y < 0.02 \
				or APPESI.any(func(p: String) -> bool: return nome.begins_with(p)):
			continue
		guardati += 1
		var scarto := _scarto(cosa, s)
		if scarto > SCARTO:
			sollevati.append("%s: %.3f m a %s" % [nome, scarto, s.position])
	_maglie.clear()
	assert_gt(guardati, 8, "oggetti guardati")
	assert_eq("\n".join(sollevati), "", "oggetti sollevati dal loro appoggio")


## di quanto l'oggetto sta sopra ciò che ha sotto, nel punto che tocca meglio. Si guardano anche i punti un poco più
## alti del fondo: una pentola tonda poggia sul cerchio del treppiede di fianco, non col centro
func _scarto(cosa: Node, s: AABB) -> float:
	var punti: Array[Vector3] = [Vector3(s.get_center().x, s.position.y, s.get_center().z)]
	for m in _maglie:
		if m.cosa != cosa:
			continue
		var f: PackedVector3Array = m.facce
		for i in range(0, f.size(), maxi(1, f.size() / 1500)):
			if f[i].y < s.position.y + 0.03:
				punti.append(f[i])
	var meglio := INF
	for m in _maglie:
		var c: AABB = m.scatola
		if m.cosa == cosa or not c.grow(0.01).intersects(AABB(s.position - Vector3(0, 0.3, 0), Vector3(s.size.x, 0.33, s.size.z))):
			continue
		var f: PackedVector3Array = m.facce
		for i in range(0, f.size(), 3):
			var t := AABB(f[i], Vector3.ZERO).expand(f[i + 1]).expand(f[i + 2])
			for p in punti:
				if p.x < t.position.x or p.x > t.end.x or p.z < t.position.z or p.z > t.end.z:
					continue
				var da := p + Vector3(0, 0.012, 0)
				var q: Variant = Geometry3D.segment_intersects_triangle(da, da - Vector3(0, 0.3, 0), f[i], f[i + 1], f[i + 2])
				if q != null:
					meglio = minf(meglio, p.y - (q as Vector3).y)
					if meglio <= SCARTO:
						return meglio
	return meglio
