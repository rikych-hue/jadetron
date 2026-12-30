extends Node3D
# terminal holografica que sale de la gema de Tonatiuh: lo que Claude hace, lo que dice y lo que la persona escribe. Lee voz/cola/pantalla.log (todo local)
const GEMA := Vector3(-0.014, 2.79, 0.72); const PIV := Vector3(-0.011, 1.38, -0.32); const TAM := Vector2(2.36, 1.70)
var c; var sv := SubViewport.new(); var txt := RichTextLabel.new(); var pie := Label.new(); var capas := []; var haz := MeshInstance3D.new(); var im := ImmediateMesh.new(); var panel := Node3D.new(); var lineas := []; var pos := 0; var t_lee := 0.0; var van := 0.0; var total := 0; var antes := 0; var abre := 0.0; var visto := 99.0; var vel := 45.0; var ruta := ""; var t := 0.0; var prendido := true; var haciendo := "En espera"
var vivo := false; var datos := {}; var suave := {}; var hist := []; var tabla := Control.new(); var letra: Font; var hay := false; var esc := 1.0; var modo := "terminal"; var srv := TCPServer.new(); var con: StreamPeerTCP; var pid := -1; var tex := ImageTexture.new(); var titulo: Label; var raya: ColorRect; var escribe := false; var campo := LineEdit.new(); var hablo := false; var jarra := PackedByteArray(); var cuadros := 0; var al_frente := false; var lista := 0; var nivel := 0.0; var golpes := 0; var lento := 0.0; var tope := 0.2; var ritmo := 0.0; var t_golpe := 9.0

func armar(cara) -> void:
	c = cara; ruta = c.cola.path_join("pantalla.log"); if FileAccess.file_exists(ruta): DirAccess.remove_absolute(ruta)
	sv.size = Vector2i(1112, 800); sv.transparent_bg = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
	var fu := SystemFont.new(); fu.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New"]); fu.generate_mipmaps = true
	var ca := Label.new(); ca.text = "CLAUDE  //  TERMINAL"; ca.position = Vector2(56, 40); ca.add_theme_font_override("font", fu); ca.add_theme_font_size_override("font_size", 34); ca.add_theme_color_override("font_color", Color(1.0, 0.72, 0.28)); sv.add_child(ca); titulo = ca; letra = fu; tabla.size = Vector2(1112, 800); tabla.visible = false; tabla.draw.connect(_dibuja); sv.add_child(tabla); ca.size = Vector2(1000, 46); ca.clip_text = true
	var ra := ColorRect.new(); ra.color = Color(1.0, 0.62, 0.2, 0.7); ra.position = Vector2(56, 96); ra.size = Vector2(1000, 3); sv.add_child(ra); raya = ra
	var cu := CanvasLayer.new(); add_child(cu); campo.position = Vector2(-4000, 0); campo.size = Vector2(900, 40); campo.max_length = 400; campo.editable = false; cu.add_child(campo); campo.text_submitted.connect(_manda)
	txt.bbcode_enabled = true; txt.scroll_following = true; txt.scroll_active = true; txt.get_v_scroll_bar().modulate.a = 0.0; txt.position = Vector2(56, 116); txt.size = Vector2(1000, 580); txt.add_theme_constant_override("line_separation", 5)
	for n in ["normal_font", "bold_font"]: txt.add_theme_font_override(n, fu)
	for n in ["normal_font_size", "bold_font_size"]: txt.add_theme_font_size_override(n, 41)
	sv.add_child(txt); pie.position = Vector2(56, 716); pie.size = Vector2(1000, 44); pie.clip_text = true; pie.add_theme_font_override("font", fu); pie.add_theme_font_size_override("font_size", 30); pie.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0)); sv.add_child(pie)
	add_child(panel)
	for k in 3:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = TAM * (1.0 if k < 2 else 1.03); m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://holograma.gdshader" if k == 0 else "res://holograma_haz.gdshader"); s.set_shader_parameter("capa", k); s.set_shader_parameter("letras", sv.get_texture()); s.render_priority = k + 1; m.material_override = s; m.position.z = [0.0, 0.07, 0.13][k]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1; panel.add_child(m); capas.append(s)
	var h := ShaderMaterial.new(); h.shader = load("res://holograma_haz.gdshader"); h.set_shader_parameter("capa", 3); haz.mesh = im; haz.material_override = h; haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; haz.extra_cull_margin = 9.0; add_child(haz); capas.append(h)
	var g := ruta.get_base_dir().path_join("../gema.txt"); prendido = c.falsa and FileAccess.file_exists(g) and FileAccess.get_file_as_string(g).strip_edges() == "terminal"
	pos = 0; entra("hace", "Sistema en línea")
	if not c.falsa: var r := ruta.get_base_dir().path_join("../..").simplify_path(); OS.create_process(r.path_join("venv/Scripts/pythonw.exe"), [r.path_join("voz/ventana.py"), "0", "0", "abre"])
	if prendido: _lanza("ventana.py", [])

func entra(tipo: String, s: String, dura := 0.0) -> void:
	s = s.strip_edges().replace("\n", " "); if s == "": return
	if s.length() > 210: s = s.left(207) + "..."
	lineas.append([tipo, s]); if lineas.size() > 8: lineas.pop_front()
	visto = 0.0; _pon_lineas(); van = antes; vel = maxf((total - antes) / maxf(dura, 0.1), 14.0) if dura > 0.0 else 70.0
	if tipo == "hace": haciendo = s
	if tipo == "dice" and modo == "ilustra" and con: con.put_data(("S" + s + "\n").to_utf8_buffer())      # cambia al dibujo de lo que va diciendo

func _pon_lineas() -> void:
	var b := ""; total = 0; antes = 0
	for i in lineas.size():
		var l: Array = lineas[i]; var pre: String = {"tu": "TÚ > ", "hace": "[*] ", "dice": ">> "}[l[0]]; var co: String = {"tu": "8fe9ff", "hace": "ff9a2e", "dice": "ffe9c4"}[l[0]]; var viejo := i < lineas.size() - 1
		b += "[color=#%s%s]%s%s[/color]\n" % [co, "a0" if viejo else "ff", pre.replace("[", "[lb]"), String(l[1]).replace("[", "[lb]")]; if viejo: antes += pre.length() + String(l[1]).length() + 1
		total += pre.length() + String(l[1]).length() + 1
	if not vivo: txt.text = b

func _pon_vivo(s: String) -> void:      # la terminal real, con letra grande y lo mas nuevo abajo
	vivo = true; hay = false; txt.visible = true; visto = 0.0; cuadros += 1; var b := ""
	for l in s.split("\n"):
		var co := "ffd9a0"; if l.begins_with(">") or l.begins_with("❯"): co = "8fe9ff"
		elif l.begins_with("●"): co = "fff3dc"
		elif l.begins_with("⎿") or l.begins_with("$"): co = "d99a4a"
		b += "[color=#%s]%s[/color]\n" % [co, l.replace("[", "[lb]")]
	txt.text = b.strip_edges()

func _dibuja() -> void:
	if datos.is_empty(): tabla.draw_string(letra, Vector2(56, 180), "Leyendo sensores...", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(1, 0.85, 0.6)); return
	var y := 158.0; var filas := [["PROCESADOR", "cpu", ""], ["MEMORIA RAM", "ram", datos.ram_t], ["DISCO DURO", "disco", datos.disco_t]]
	if datos.has("gpu"): filas.append(["TARJETA DE VIDEO", "gpu", datos.gpu_t])
	for f in filas:
		var v: float = suave.get(f[1], 0.0); var co := Color(1.0, 0.30, 0.18) if v > 90.0 else (Color(1.0, 0.72, 0.2) if v > 70.0 else Color(0.35, 0.9, 1.0))
		tabla.draw_string(letra, Vector2(56, y), f[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(1, 0.9, 0.72)); tabla.draw_string(letra, Vector2(470, y), f[2], HORIZONTAL_ALIGNMENT_RIGHT, 400, 30, Color(0.95, 0.72, 0.42)); tabla.draw_string(letra, Vector2(890, y), "%d%%" % roundi(v), HORIZONTAL_ALIGNMENT_RIGHT, 166, 44, co)
		tabla.draw_rect(Rect2(56, y + 16, 1000, 20), Color(1, 0.7, 0.3, 0.16)); tabla.draw_rect(Rect2(56, y + 16, 10.0 * v, 20), co); y += 92.0
	if hist.size() > 1:
		var pu := PackedVector2Array(); for i in hist.size(): pu.append(Vector2(56 + 1000.0 * (60 - hist.size() + i) / 59.0, y + 32 - 0.62 * hist[i]))
		tabla.draw_polyline(pu, Color(0.35, 0.9, 1.0), 3.0, true)
	y += 78.0; tabla.draw_string(letra, Vector2(56, y), "TEMPERATURA", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.95, 0.72, 0.42)); y += 48.0; var x := 56.0
	for f in [["VIDEO", datos.get("gpu_c"), 80.0], ["DISCO", datos.get("disco_c"), 65.0], ["PROCESADOR", null, 90.0]]:
		var ca: bool = f[1] != null and f[1] >= f[2]; tabla.draw_string(letra, Vector2(x, y), f[0] + " " + ("%d°C" % f[1] if f[1] != null else "sin dato"), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1.0, 0.30, 0.18) if ca else (Color(0.35, 0.9, 1.0) if f[1] != null else Color(0.7, 0.6, 0.5))); x += 300.0

func orden(que: String) -> void:      # "activa gematerminal" / "desactiva gematerminal"
	var si := que.begins_with("si "); var cual := que.get_slice(" ", 1); var pide := que.substr(que.find(cual) + cual.length()).strip_edges()
	if cual == "youtube":
		if si: _youtube(pide)
		elif modo == "youtube": _cierra_yt(); pon(false)
	elif cual == "skin":
		c._skin(pide == "mercurio")
	elif cual == "calidad":
		if pide == "" or not c.cal.pide(pide): c.cal.ver(true)
		else: c.cal.elige(0 if c.cal.auto else c.cal.nivel + 1)
	elif cual == "monitor":
		if si: _cierra_yt(); modo = "monitor"; datos = {}; suave = {}; hist = []; txt.visible = false; tabla.visible = true; titulo.text = "MONITOR  //  TU PC"; prendido = true; visto = 0.0; c.onda = 0.0; _lanza("monitor.py", [])
		elif modo == "monitor": _cierra_yt(); pon(false)
	elif cual == "ilustra":
		if si: _widget(pide, "ilustra")
		elif modo == "ilustra": _cierra_yt(); pon(false)
	elif cual == "widget":
		if si: _widget(pide)
		elif modo == "widget": _cierra_yt(); pon(false)
	elif si: _cierra_yt(); pon(true)
	elif modo == "terminal": pon(false)

func _widget(pide: String, cual := "widget") -> void:      # Claude construye lo que pidas; el tablero se conserva
	pide = pide.replace("\n", " ").strip_edges()
	if modo == cual and con:
		if pide != "": con.put_data(("W" + pide + "\n").to_utf8_buffer())
		return
	_cierra_yt(); modo = cual; prendido = true; visto = 0.0; c.onda = 0.0; txt.visible = false; titulo.text = "WIDGETS  //  ¿QUÉ CONSTRUYO?" if cual == "widget" else "ILUSTRA  //  ¿QUÉ TE EXPLICO?"
	if pide == "" and cual == "ilustra": _teclado(true); return
	if pide == "" and not FileAccess.file_exists(ruta.get_base_dir().path_join("../widget.html").simplify_path()): _teclado(true); return
	_lanza("youtube.py", [pide, "widget" if cual == "widget" else "explica"] + (["mudo"] if c.falsa else []))

func _youtube(pide: String, con_lista := false) -> void:
	if lista > 0 and pide.is_valid_int() and pide.to_int() >= 1 and pide.to_int() <= lista: _elige(pide.to_int() - 1); return
	_cierra_yt()
	if pide == "": modo = "terminal"; pon(true); entra("hace", "Dime qué video: activa gemayoutube y el nombre o el enlace"); return
	modo = "youtube"; al_frente = false; txt.visible = false; titulo.text = "YOUTUBE  //  " + pide; prendido = true; visto = 0.0; c.onda = 0.0; jarra.clear(); cuadros = 0
	_lanza("youtube.py", [pide] + (["mudo"] if c.falsa and OS.get_environment("TONATIUH_SONIDO") == "" else []) + (["lista"] if con_lista else []))

func _lanza(que: String, extra: Array) -> void:      # programa que manda imagenes al holograma
	srv.stop(); srv.listen(0, "127.0.0.1")      # puerto nuevo: un programa anterior ya no se cuela
	hay = false; jarra.clear(); cuadros = 0; var r := ruta.get_base_dir().path_join("../..").simplify_path(); var a := [r.path_join("voz").path_join(que), str(OS.get_process_id()), str(srv.get_local_port())] + extra
	pid = OS.create_process(r.path_join("venv/Scripts/pythonw.exe"), a)

func _cierra_yt() -> void:
	if escribe: _teclado(false)
	if modo == "ilustra": c._calla()      # deja de explicar
	if con: con.disconnect_from_host(); con = null      # al cortar, youtube.py cierra su navegador
	modo = "terminal"; ritmo = 0.0; nivel = 0.0; lento = 0.0; tope = 0.2; lista = 0; hay = false; vivo = false; tabla.visible = false; txt.visible = true; _pon_lineas(); titulo.text = "CLAUDE  //  TERMINAL"

func _ve_yt() -> void:
	if srv.is_connection_available(): con = srv.take_connection(); con.set_no_delay(true); hablo = false
	if con and modo == "youtube" and cuadros == 0 and not al_frente: al_frente = true; DisplayServer.window_move_to_foreground()
	if con == null: return
	con.poll(); if con.get_status() != StreamPeerTCP.STATUS_CONNECTED: _cierra_yt(); return
	if c.suena != hablo: hablo = c.suena; con.put_data(("1" if hablo else "0").to_ascii_buffer())      # baja el video mientras habla
	var n := con.get_available_bytes(); if n > 0: jarra.append_array(con.get_data(n)[1])
	var ult := PackedByteArray(); var i := 0
	while jarra.size() - i > 4:
		var l := jarra.decode_u32(i); if jarra.size() - i < 4 + l: break
		if jarra[i + 4] == 1: ult = jarra.slice(i + 5, i + 4 + l)
		elif jarra[i + 4] == 2: _pon_vivo(jarra.slice(i + 5, i + 4 + l).get_string_from_utf8())
		elif jarra[i + 4] == 5: _oye(jarra.decode_float(i + 5))
		elif jarra[i + 4] == 4:
			var li = JSON.parse_string(jarra.slice(i + 5, i + 4 + l).get_string_from_utf8())
			if li is Array: _pon_lista(li)
		elif jarra[i + 4] == 3:
			var j = JSON.parse_string(jarra.slice(i + 5, i + 4 + l).get_string_from_utf8())
			if j is Dictionary: datos = j; visto = 0.0; cuadros += 1; hist.append(float(j.cpu)); if hist.size() > 60: hist.pop_front()
		else: titulo.text = {"youtube": "YOUTUBE  //  ", "widget": "WIDGETS  //  ", "ilustra": "ILUSTRA  //  "}.get(modo, "TERMINAL  //  ") + jarra.slice(i + 5, i + 4 + l).get_string_from_utf8()
		i += 4 + l
	if i > 0: jarra = jarra.slice(i)
	if ult.size() > 0:
		var im_ := Image.new()
		if im_.load_jpg_from_buffer(ult) == OK:
			visto = 0.0; cuadros += 1
			if modo == "terminal": im_.generate_mipmaps()
			if not hay or tex.get_size() != Vector2(im_.get_size()) or modo == "terminal": tex.set_image(im_)
			else: tex.update(im_)
			hay = true; vivo = false; txt.visible = false
			for s in capas: s.set_shader_parameter("imagen", tex); s.set_shader_parameter("asp", float(im_.get_width()) / im_.get_height())

func _input(e: InputEvent) -> void:      # Espacio abre el teclado; Enter manda; Esc lo cierra
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and e.pressed and prendido and c != null:      # clic derecho: cierra la gema abierta
		get_viewport().set_input_as_handled(); _teclado(false); _cierra_yt(); pon(false); return
	if not (e is InputEventKey and e.pressed) or c == null: return
	if e.ctrl_pressed and e.keycode in [KEY_ENTER, KEY_KP_ENTER]:      # Control + Enter: solo Tonatiuh, sin gemas
		get_viewport().set_input_as_handled(); if not e.echo: _teclado(false); _cierra_yt(); pon(false)
		return
	if e.ctrl_pressed and c.pinta == 2 and e.keycode in [KEY_SPACE, KEY_Y, KEY_M, KEY_W, KEY_I]:      # Control + Espacio terminal, Y YouTube, M monitor, W widgets, I ilustra
		get_viewport().set_input_as_handled(); if e.echo: return
		var cual: String = {KEY_SPACE: "terminal", KEY_Y: "youtube", KEY_M: "monitor", KEY_W: "widget", KEY_I: "ilustra"}[e.keycode]; var ya := prendido and modo == cual; _teclado(false)
		if cual != "youtube" or ya: orden(("no " if ya else "si ") + cual + " ")
		else: _cierra_yt(); modo = "youtube"; txt.visible = false; titulo.text = "YOUTUBE  //  ¿QUÉ VIDEO QUIERES VER?"; prendido = true; c.onda = 0.0; _teclado(true)
		return
	if lista > 0 and not escribe:      # elegir un resultado con su numero
		var nu: int = e.keycode - KEY_1 if e.keycode >= KEY_1 and e.keycode <= KEY_9 else e.keycode - KEY_KP_1
		if nu >= 0 and nu < lista: _elige(nu); get_viewport().set_input_as_handled(); return
		if e.keycode == KEY_ESCAPE: pon(false); get_viewport().set_input_as_handled(); return
	if escribe:
		if not campo.has_focus(): campo.grab_focus()
		if e.keycode in [KEY_ENTER, KEY_KP_ENTER]: _manda(campo.text); get_viewport().set_input_as_handled(); return
		if e.keycode == KEY_ESCAPE:
			_teclado(false); if modo == "youtube" or (modo in ["widget", "ilustra"] and con == null): pon(false)
			get_viewport().set_input_as_handled()
	elif e.keycode == KEY_SPACE and not e.echo and not e.ctrl_pressed and prendido and modo in ["terminal", "widget", "ilustra"] and c.pinta == 2: _teclado(true); get_viewport().set_input_as_handled()

func _oye(n: float) -> void:      # el sonido del video: "ritmo" sigue el volumen y cada golpe lanza una onda desde la gema
	nivel = n; tope = maxf(tope * 0.997, maxf(n, 0.03)); var r := n / tope      # se acomoda solo a videos bajitos o fuertes
	ritmo = lerpf(ritmo, r, 0.55 if r > ritmo else 0.12)
	if r > lento * 1.22 + 0.08 and t_golpe > 0.30: t_golpe = 0.0; golpes += 1; c.onda = 0.0
	lento = lerpf(lento, r, 0.05)

func _elige(i: int) -> void:
	if con == null or i >= lista: return
	con.put_data("abcde"[i].to_ascii_buffer()); lista = 0; vivo = false; txt.visible = false; titulo.text = "YOUTUBE  //  Cargando..."

func _pon_lista(a: Array) -> void:
	lista = a.size(); vivo = true; txt.visible = true; visto = 0.0; var b := ""
	for i in a.size():
		var ti := String(a[i].t); if ti.length() > 36: ti = ti.left(35) + "…"
		b += "[color=#8fe9ff]%d[/color] [color=#fff3dc]%s[/color]\n   [color=#d99a4a]%s[/color]\n" % [i + 1, ti.replace("[", "[lb]"), (String(a[i].d) + "  " + String(a[i].c)).left(36).replace("[", "[lb]")]
	txt.text = b.strip_edges()

func _teclado(si: bool) -> void:
	escribe = si; campo.editable = si; campo.text = ""; visto = 0.0
	if si: campo.grab_focus()
	else: campo.release_focus()

func _manda(s: String) -> void:
	_teclado(false); s = s.strip_edges()
	if modo == "youtube":
		if s == "": pon(false)
		else: _youtube(s, true)
		return
	if modo in ["widget", "ilustra"]:
		if s != "": _widget(s, modo)
		elif con == null: pon(false)
		return
	if s == "": return
	var f := FileAccess.open(ruta.get_base_dir().path_join("pregunta.tmp"), FileAccess.WRITE)
	if f: f.store_string(s); f.close(); DirAccess.rename_absolute(ruta.get_base_dir().path_join("pregunta.tmp"), ruta.get_base_dir().path_join("pregunta.txt"))

func pon(si: bool) -> void:
	if si and modo == "terminal" and con == null: _lanza("ventana.py", [])
	if not si: _cierra_yt()
	prendido = si; visto = 0.0; c.onda = 0.0; var f := FileAccess.open(ruta.get_base_dir().path_join("../gema.txt"), FileAccess.WRITE); if f: f.store_string("terminal" if si and modo == "terminal" else "nada")

func _lee() -> void:
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null: return
	var n := f.get_length(); if n < pos: pos = 0
	if n == pos: return
	f.seek(pos); var d := f.get_buffer(n - pos); var u := d.rfind(10); if u < 0: return
	pos += u + 1
	for l in d.slice(0, u).get_string_from_utf8().split("\n"):
		var j = JSON.parse_string(l)
		if not j is Dictionary: continue
		if j.tipo == "orden": orden(str(j.texto)); continue
		entra(j.tipo, j.texto)
		if j.tipo == "hace" and prendido: c.mira_holo()

func _process(d: float) -> void:
	if c == null: return
	t += d; t_lee -= d; visto += d; t_golpe += d
	if t_lee <= 0.0: t_lee = 0.15; _lee()
	_ve_yt()
	var si: bool = prendido and c.pinta == 2; abre = move_toward(abre, 1.0 if si and t > 1.2 else 0.0, d * 1.6); visible = abre > 0.001; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED; c.lado_h = lerpf(c.lado_h, lerpf(1.02, 1.42, (esc - 1.0) / 0.45) if si else 0.0, 1.0 - exp(-d * 2.5)); if not visible: return
	if escribe: visto = 0.0
	van = minf(van + vel * d, total); txt.visible_characters = -1 if vivo else int(van); pie.text = ("HABLANDO" if c.suena else haciendo.to_upper()) + ("_" if fmod(t, 1.0) < 0.5 else " ")
	if escribe: pie.text = ({"youtube": "VIDEO > ", "widget": "PIDE > ", "ilustra": "EXPLICA > "}.get(modo, "ESCRIBE > ")) + campo.text.right(44) + ("_" if fmod(t, 0.8) < 0.4 else " ")
	elif lista > 0: pie.text = "ELIGE CON EL NÚMERO: 1 A %d" % lista
	elif modo == "ilustra" and not hay: pie.text = "DIBUJANDO..."
	elif c.suena and (hay or vivo) and lineas.size() > 0: var fr: String = lineas[-1][1]; pie.text = ">> " + fr.left(int(maxf(van - antes - 3.0, 0.0))).right(52)      # subtitulo
	elif modo == "terminal" and not c.suena and visto > 4.0: pie.text = "ESPACIO PARA ESCRIBIR" + ("_" if fmod(t, 1.0) < 0.5 else " ")
	elif modo == "ilustra": pie.text = "ESPACIO PARA PREGUNTAR MÁS"
	elif modo == "widget": pie.text = "ESPACIO PARA PEDIR O CAMBIAR" if hay else "CONSTRUYENDO..."
	elif modo == "monitor": pie.text = "EN VIVO" + ("_" if fmod(t, 1.0) < 0.5 else " ")
	elif modo == "youtube": pie.text = "REPRODUCIENDO" if cuadros > 0 else "CARGANDO..."
	if modo == "monitor":
		for q in ["cpu", "ram", "disco", "gpu"]: if datos.has(q): suave[q] = lerpf(suave.get(q, 0.0), float(datos[q]), 1.0 - exp(-d * 4.0))
		tabla.queue_redraw()
	var k := abre * abre * (3.0 - 2.0 * abre); var fz: float = lerpf(1.0, 0.72, smoothstep(12.0, 25.0, visto)) * (1.0 + 0.10 * c.energia)
	for s in capas: s.set_shader_parameter("abre", k); s.set_shader_parameter("fuerza", fz); s.set_shader_parameter("video", (1.0 if modo == "youtube" else 2.0) if hay else 0.0)
	esc = lerpf(esc, 1.45 if ((hay or vivo) and modo in ["terminal", "widget", "ilustra"]) or lista > 0 else 1.0, 1.0 - exp(-d * 3.0)); var ag := (esc - 1.0) / 0.45
	var y: float = c.gx * lerpf(0.80, 0.92, ag); panel.position = Vector3(0.0, 2.32 + 0.03 * sin(t * 1.1), 0.0) + Basis(Vector3.UP, y) * Vector3(lerpf(2.42, 2.80, ag), 0.0, 1.05); panel.rotation = Vector3(-c.gy * 0.5, y - lerpf(0.30, 0.16, ag), 0.012 * sin(t * 0.7))
	panel.scale = Vector3.ONE * esc
	var g: Vector3 = PIV + c._cabeza() * (GEMA - PIV); var e := []
	for q in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]: e.append(panel.transform * Vector3(q.x * TAM.x * 0.5, q.y * TAM.y * 0.5 * k, 0.0))
	im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		for v in [[g, 0.0, 0.5, 1.6], [e[i], 1.0, 0.0, 0.10], [e[(i + 1) % 4], 1.0, 1.0, 0.10]]: im.surface_set_color(Color(1, 1, 1, v[3] / 1.6)); im.surface_set_uv(Vector2(v[1], v[2] + i)); im.surface_add_vertex(v[0])
	im.surface_end()
