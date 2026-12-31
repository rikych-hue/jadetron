extends Node
# descanso: si la camara deja de verte un rato, se desvanece y deja de dibujarse para que la tarjeta se enfrie. Al verte se arma poco a poco; si tocas algo, rapido
const ESPERA := 20.0; const ARMA := 10.0; const PASOS := ["ENCENDIENDO NÚCLEO", "CARGANDO MEMORIA", "AFINANDO LA VOZ", "ENFOCANDO LA VISTA", "EN LÍNEA"]
var c; var velo := ColorRect.new(); var m := ShaderMaterial.new(); var dice := Label.new(); var fuera := false; var u := 1.0; var prisa := false; var t_sin := 0.0; var t_con := 0.0; var tope := 0; var toco := false

func armar(cara) -> void:
	c = cara; var cl := CanvasLayer.new(); cl.layer = 3; add_child(cl); m.shader = load("res://aparece.gdshader"); velo.material = m; velo.set_anchors_preset(Control.PRESET_FULL_RECT); velo.mouse_filter = Control.MOUSE_FILTER_IGNORE; velo.visible = false; cl.add_child(velo)
	cl.add_child(dice); dice.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); dice.offset_top = -92; dice.offset_bottom = -36; dice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; dice.add_theme_font_size_override("font_size", 26); dice.add_theme_color_override("font_color", Color("ffd48a")); dice.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); dice.add_theme_constant_override("outline_size", 14); dice.mouse_filter = Control.MOUSE_FILTER_IGNORE; dice.visible = false
	var fu := SystemFont.new(); fu.font_names = PackedStringArray(["Cascadia Mono", "Consolas"]); dice.add_theme_font_override("font", fu)

func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouse or e is InputEventJoypadButton: toco = true

func _ocupado() -> bool:      # le hablas, escribes o ves un video: no se va. Si solo esta hablando, si: la voz sigue
	return c.holo.escribe or (c.holo.prendido and c.holo.modo == "youtube") or (c.oreja and (c.oreja.estado != "" or c.oreja.paso > 0)) or (c.cal and c.cal.caja.visible)

func _process(d: float) -> void:
	if c == null or c.foco == null: return
	var f: String = c.foco.text; var sola := f == "● Cámara: no te veo"; var te_ve := f == "● Cámara"      # con la camara apagada nunca se va
	t_con = t_con + d if te_ve else 0.0; t_sin = t_sin + d if sola and not toco and not _ocupado() else 0.0
	if not fuera and u >= 1.0 and t_sin > ESPERA: fuera = true; prisa = false
	elif fuera and (t_con > 0.2 or toco or not (sola or te_ve)): fuera = false; prisa = toco; _dibuja(true)
	if toco and not fuera: prisa = true
	toco = false; var antes := u; var p := minf(d, 0.1)
	u = move_toward(u, 0.0 if fuera else 1.0, p / (3.0 if fuera else (1.2 if prisa else ARMA)))
	if u >= 1.0 and antes < 1.0:      # completo: la gema lanza su onda y donde estas es el frente
		c.onda = 0.0
		if te_ve and c.hay_base: c.base_x = c.ult_x; c.base_yy = c.ult_y
	velo.visible = u < 1.0; dice.visible = u < 1.0 and not fuera
	if velo.visible: m.set_shader_parameter("u", u); m.set_shader_parameter("solo", float(c.linea)); m.set_shader_parameter("tono", Color(0.9, 0.95, 1.0) if c.linea else Color(0.62, 0.80, 1.0) if c.mercurio else Color(1.0, 0.62, 0.18))
	if dice.visible: var ll := int(u * 28.0); dice.text = "%s   %s%s   %d %%" % [PASOS[mini(int(u * 5.0), 4)], "█".repeat(ll), "░".repeat(28 - ll), int(u * 100.0)]; dice.modulate.a = clampf(minf(u / 0.03, (1.0 - u) / 0.05), 0.0, 1.0)
	if fuera and u <= 0.0 and not get_viewport().disable_3d: _dibuja(false)

func _dibuja(si: bool) -> void:
	if si and not get_viewport().disable_3d: return
	get_viewport().disable_3d = not si; if c.cal: c.cal.set_process(si)      # la calidad automatica no debe medir mientras descansa
	if not si: tope = Engine.max_fps
	Engine.max_fps = tope if si else 10
