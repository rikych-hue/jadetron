extends CanvasLayer
# calidad del render: F4 abre el menu. Se guarda en voz/calidad.txt. En automatica elige segun la tarjeta de video y baja sola si no alcanza
const NOM := ["Mínima", "Baja", "Media", "Alta", "Ultra"]
const DICE := ["Compus viejas o muy lentas", "Gráficos integrados", "Tarjeta de video sencilla", "Tarjeta de video buena", "Tarjeta de video potente"]
# escala del render, suavizado de bordes, tamano de sombras, filtro de sombra, sombra suave, dispersion de la piel, desenfoque, resplandor, piel ligera, luces con sombra, cuadros por segundo
const NIV := [
	[0.40, 0, 1024, 0, false, 0, false, false, true, 1, 30], [0.50, 0, 2048, 1, false, 0, false, true, true, 2, 30], [0.60, 0, 2048, 2, true, 1, false, true, false, 3, 60],
	[0.77, 1, 4096, 3, true, 3, true, true, false, 3, 60], [1.0, 2, 8192, 4, true, 3, true, true, false, 3, 60]]
var c; var auto := true; var nivel := 3; var caja := PanelContainer.new(); var filas := []; var pie := Label.new(); var boton := Button.new(); var espera := 6.0; var junta := 0.0; var n := 0; var bajos := 0; var ruta := ""

func armar(cara) -> void:
	c = cara; layer = 5; ruta = c.cola.path_join("../calidad.txt").simplify_path(); var g := OS.get_environment("JADETRON_CALIDAD")
	if g == "" and not c.falsa and FileAccess.file_exists(ruta): g = FileAccess.get_file_as_string(ruta).strip_edges()
	boton.focus_mode = Control.FOCUS_NONE; boton.flat = true; boton.modulate = Color(1, 1, 1, 0.5); boton.add_theme_font_size_override("font_size", 24); boton.add_theme_color_override("font_color", Color("f2d9a0")); boton.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24); boton.grow_horizontal = Control.GROW_DIRECTION_BEGIN; boton.grow_vertical = Control.GROW_DIRECTION_BEGIN; boton.pressed.connect(func() -> void: ver(not caja.visible)); add_child(boton)
	var es := StyleBoxFlat.new(); es.bg_color = Color(0.05, 0.035, 0.02, 0.94); es.border_color = Color(1.0, 0.62, 0.2, 0.8); es.set_border_width_all(2); es.set_corner_radius_all(14); es.set_content_margin_all(30); caja.add_theme_stylebox_override("panel", es); caja.set_anchors_preset(Control.PRESET_CENTER); caja.grow_horizontal = Control.GROW_DIRECTION_BOTH; caja.grow_vertical = Control.GROW_DIRECTION_BOTH; caja.visible = false; add_child(caja)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); caja.add_child(v); var t := Label.new(); t.text = "Calidad de imagen"; t.add_theme_font_size_override("font_size", 38); t.add_theme_color_override("font_color", Color("ffb84a")); v.add_child(t)
	var tj := Label.new(); tj.text = RenderingServer.get_video_adapter_name() + ("  (integrada)" if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU else ""); tj.add_theme_font_size_override("font_size", 22); tj.modulate.a = 0.65; v.add_child(tj)
	for i in 6:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.flat = true; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(760, 54); b.add_theme_font_size_override("font_size", 28); b.pressed.connect(func() -> void: elige(i)); v.add_child(b); filas.append(b)
	pie.add_theme_font_size_override("font_size", 22); pie.modulate.a = 0.65; v.add_child(pie); pide(g)

func _de_fabrica() -> int:
	var t := RenderingServer.get_video_adapter_type()
	return 1 if t == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU else (0 if t == RenderingDevice.DEVICE_TYPE_CPU else 3)

func pide(s: String) -> bool:      # "baja", "automatica"... como lo escriba la persona
	s = s.to_lower().replace("á", "a").replace("í", "i"); var k := 0
	for w in ["auto", "minim", "baj", "medi", "alt", "ultra"]:
		if s.contains(w): elige(k, false); return true
		k += 1
	elige(0, false); return false

func elige(k: int, guarda := true) -> void:      # 0 automatica, 1 a 5 los niveles
	auto = k == 0; aplica(_de_fabrica() if auto else k - 1); espera = 6.0; bajos = 0
	if guarda and not c.falsa:
		var f := FileAccess.open(ruta, FileAccess.WRITE); if f: f.store_string("automatica" if auto else ["minima", "baja", "media", "alta", "ultra"][k - 1])

func aplica(k: int) -> void:
	nivel = k; var a: Array = NIV[k]; var v := get_viewport(); var RS := RenderingServer
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][a[1]]; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if a[1] == 0 else Viewport.SCREEN_SPACE_AA_DISABLED; v.positional_shadow_atlas_size = a[2]; RS.positional_soft_shadow_filter_set_quality(a[3]); RS.sub_surface_scattering_set_quality(a[5])
	c.q[3] = a[4]; c.q[7] = a[6]; c.q[8] = a[7]; c._aplicar(); c.amb.ssao_enabled = false
	c.piel.set_shader_parameter("ligero", 1.0 if a[8] else 0.0); c.pelicula.visible = k > 0
	for i in 3: c.luces[i].shadow_enabled = i < a[9]
	c._tamano(c.grande, false); c.pide_som = true; _pinta(); c._ligero()

func escala() -> float: return NIV[nivel][0]
func cuadros() -> int: return NIV[nivel][10]

func _pinta() -> void:
	boton.text = "Calidad: %s  (F4)" % NOM[nivel]
	for i in 6:
		var si: bool = i == (0 if auto else nivel + 1); filas[i].text = "%s %d   %s" % ["●" if si else "   ", i + 1, "Automática: ahora %s" % NOM[_de_fabrica() if not auto else nivel] if i == 0 else NOM[i - 1] + "  -  " + DICE[i - 1]]; filas[i].add_theme_color_override("font_color", Color("8fe9ff") if si else Color("ffe9c4"))

func ver(si: bool) -> void: caja.visible = si

func _input(e: InputEvent) -> void:
	if c == null: return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and caja.visible: ver(false); get_viewport().set_input_as_handled(); return
	if not (e is InputEventKey and e.pressed) or e.echo: return
	if e.keycode == KEY_F4 and not e.alt_pressed: ver(not caja.visible); get_viewport().set_input_as_handled(); return
	if not caja.visible: return
	var k: int = e.keycode - KEY_1 if e.keycode >= KEY_1 and e.keycode <= KEY_6 else (e.keycode - KEY_KP_1 if e.keycode >= KEY_KP_1 and e.keycode <= KEY_KP_6 else -1)
	if k >= 0: elige(k)
	elif e.keycode in [KEY_ESCAPE, KEY_ENTER]: ver(false)
	else: return
	get_viewport().set_input_as_handled()

func _process(d: float) -> void:
	if c == null: return
	if caja.visible: pie.text = "%d cuadros por segundo      Haz clic o presiona 1 a 6      Esc cierra" % Engine.get_frames_per_second()
	if not auto or nivel == 0 or get_window().mode == Window.MODE_MINIMIZED: return
	if espera > 0.0: espera -= d; junta = 0.0; n = 0; return
	junta += d; n += 1
	if junta < 4.0: return
	bajos = bajos + 1 if n / junta < cuadros() * 0.72 else 0; junta = 0.0; n = 0
	if bajos >= 2: bajos = 0; espera = 4.0; aplica(nivel - 1)      # ocho segundos seguidos lento: baja un nivel
