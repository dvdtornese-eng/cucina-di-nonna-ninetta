class_name InvitoVoce
extends PanelContainer
## «Vuoi sentire la voce della nonna?»: al primo tocco, una volta sola, per far sapere che il gioco parla.
## Con «Sì» si accendono voce, ambiente e musica bassa; con «No, in silenzio» tace tutto, anche ambiente ed effetti.

const CHIAVE := "ninetta-invito"
const MUSICA_BASSA := 0.25
const LARGO := 330.0
const RESTA := 15.0  ## secondi: senza risposta si ritira; la scelta resta in Impostazioni e nel tasto in alto

var _visto := 0.0  ## da quanti secondi è in vista


## Mai a chi ha già scelto i suoi suoni, e nelle prove automatiche solo con `?invito=1`
static func serve(prova: String, invito: String) -> bool:
	if invito == "1":
		return true
	return prova == "" and Memoria.leggi(CHIAVE) == null and Memoria.leggi(Suoni.CHIAVE) == null


func _init() -> void:
	theme_type_variation = &"Fumetto"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	accessibility_name = "Vuoi sentire la voce della nonna?"
	add_to_group(&"invito_voce")  # finché c'è, il fumetto aspetta: non si coprono
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 6)
	add_child(c)
	var domanda := Pezzi.testo("Vuoi sentire la voce della nonna?", &"Mano")
	domanda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(domanda)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 10)
	for voce: Array in [["Sì", &"Pieno", true], ["No, in silenzio", &"Velato", false]]:
		var si: bool = voce[2]
		var b := Pezzi.bottone(voce[0], func() -> void: rispondi(si), voce[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		riga.add_child(b)
	c.add_child(riga)


func _ready() -> void:
	if not Preferenze.calmo():
		modulate.a = 0.0
		create_tween().tween_property(self, ^"modulate:a", 1.0, 0.2)


func _process(delta: float) -> void:
	var fuoco := get_viewport().gui_get_focus_owner()
	if not is_visible_in_tree() or (fuoco and is_ancestor_of(fuoco)):  # chi ci sta sopra con la tastiera ha il suo tempo
		return
	_visto += minf(delta, 0.1)  # un fotogramma lentissimo non se la porta via
	if _visto >= RESTA:
		ritira()


## Si va a un'altra pagina: non resta sopra la mappa o i passi. Il tocco che l'ha fatta comparire non conta
func altrove() -> void:
	if _visto > 1.0:
		ritira()


func ritira() -> void:
	remove_from_group(&"invito_voce")
	queue_free()


## Sta in fondo alla parte libera dello schermo, sotto il viso della nonna
func posa(libero: Rect2) -> void:
	var w := minf(LARGO, libero.size.x - 16.0)
	size = Vector2(w, 0)
	size = Vector2(w, get_combined_minimum_size().y)
	position = Vector2(roundf(libero.position.x + (libero.size.x - w) / 2.0), roundf(maxf(libero.position.y, libero.end.y - size.y - 8.0)))


func rispondi(si: bool) -> void:
	Memoria.scrivi(CHIAVE, "si" if si else "no")
	if si:
		Suoni.imposta("voce", "on", true)
		Suoni.imposta("ambiente", "on", true)
		Suoni.imposta("musica", "vol", MUSICA_BASSA)
		Suoni.imposta("musica", "on", true)
		remove_from_group(&"invito_voce")  # sennò il fumetto aspetta ancora l'invito e tace
		if Gioco.nonna:
			Gioco.nonna.di("Eccomi, ora mi senti?")
	else:
		Suoni.imposta("ambiente", "on", false)
		Suoni.imposta("effetti", "on", false)
		Eventi.avviso.emit("Va bene. La voce si accende quando vuoi dal tasto dei suoni, in alto.")
	var ui: Variant = Gioco.interfaccia
	if ui and ui.vista() == &"impostazioni":
		ui.nodo_vista().mostra("")  # gli interruttori mostrano subito la scelta
	queue_free()
