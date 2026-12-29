extends GutTest
## Ciò che si sparge si ammucchia dove cade: niente va perso, il mucchio non diventa una guglia e non esce dalla terrina


func _mucchio(dove: Array[Vector2], quanto: float) -> Cumulo:
	var c := Cumulo.new()
	add_child_autofree(c)
	c.prepara(Color.WHITE, 1.0)
	for i in 240:
		c.cade(dove[i % dove.size()], quanto / 240.0, 0.06)
	return c


func test_la_farina_versata_resta_tutta_nel_mucchio() -> void:
	var c := _mucchio([Vector2(0.01, 0.0)], 0.000085)
	var cella := Cumulo.LARGO / Cumulo.CELLE
	var somma := 0.0
	for h in c._alte:
		somma += h * cella * cella
	assert_almost_eq(somma, 0.000085, 0.000001, "niente si perde e niente nasce dal nulla")
	assert_between(c.alto(), 0.015, 0.035, "un mucchio, né una macchia piatta né una guglia")


func test_girando_la_mano_lo_strato_si_allarga() -> void:
	var fermo := _mucchio([Vector2.ZERO], 0.00004)
	var girando := _mucchio([Vector2(0.04, 0), Vector2(0, 0.04), Vector2(-0.04, 0), Vector2(0, -0.04)], 0.00004)
	assert_lt(girando.alto(), fermo.alto() * 0.7)


func test_fuori_dalla_terrina_non_cade_niente() -> void:
	var c := _mucchio([Vector2(0.5, 0.5)], 0.00004)
	var lontano := 0.0
	for y in Cumulo.CELLE:
		for x in Cumulo.CELLE:
			if c._alte[y * Cumulo.CELLE + x] > 0.0005:
				lontano = maxf(lontano, ((Vector2(x, y) + Vector2.ONE * 0.5) / Cumulo.CELLE - Vector2.ONE * 0.5).length() * Cumulo.LARGO)
	assert_lt(lontano, 0.11)
