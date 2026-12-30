extends Node
# dos modos: sin holograma se habla; con la terminal abierta solo se escribe (_teclea)
# el oido: mantienes Espacio (o el boton de tu control), hablas, sueltas, lees lo que entendio y Enter lo manda. F9 asigna los botones. Usa el dictado /voice de tu Claude Code abierto (voz/oido.py)
const OCUPADAS := [KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F11, KEY_CTRL, KEY_ALT, KEY_SHIFT, KEY_META, KEY_TAB, KEY_BACKSPACE, KEY_CAPSLOCK]      # ya hacen otra cosa
const NADA := {"tipo": "", "n": -1}
var c; var holo; var udp := PacketPeerUDP.new(); var listo := false; var estado := ""; var texto := ""; var manda := false; var t_boton := 0.0; var con := ""; var fijo := false; var t := 0.0; var t_men := 0.0; var nivel := 0.0; var nivel_s := 0.0; var paso := 0; var t_paso := 0.0; var bot := {"escucha": NADA, "manda": NADA}; var ruta := ""; var gat := {}; var brillo := 0.0; var pico := 0.0; var t_onda := 9.0; var bajo := Label.new(); var mandado := ""; var t_pide := 0.0; var t_mand := 0.0; var choca := false; var oyendo := false; var aviso := ""; var pedido := false; var enfoco := false; var t_tec := 9.0; var hay_cl := true      # pedido: ya se le aviso al dictado

func armar(cara) -> void:
	c = cara; holo = c.holo; var v: String = c.cola.get_base_dir(); ruta = v.path_join("control.txt")
	var g = JSON.parse_string(FileAccess.get_file_as_string(ruta)) if FileAccess.file_exists(ruta) else null
	if g is Dictionary:
		for k in bot:
			if g.get(k) is Dictionary and g[k].has("tipo") and g[k].has("n"): bot[k] = {"tipo": str(g[k].tipo), "n": int(g[k].n)}
	_normal()
	var cl := CanvasLayer.new(); add_child(cl); cl.add_child(bajo); bajo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); bajo.grow_vertical = Control.GROW_DIRECTION_BEGIN; bajo.offset_left = 260; bajo.offset_right = -260; bajo.offset_top = -64; bajo.offset_bottom = -64; bajo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bajo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bajo.visible = false; bajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bajo.add_theme_font_size_override("font_size", 34); bajo.add_theme_color_override("font_color", Color("d8ffe2")); bajo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85)); bajo.add_theme_constant_override("outline_size", 12)
	if udp.bind(0, "127.0.0.1") == OK: OS.create_process(v.path_join("venv/Scripts/pythonw.exe"), [v.path_join("oido.py"), str(OS.get_process_id()), str(udp.get_local_port())])

func _cual(e: InputEvent) -> Dictionary:      # que boton es, venga de teclado, raton, presentador o control de juego
	if e is InputEventKey and not e.echo: return {"tipo": "tecla", "n": int(e.keycode), "si": e.pressed}
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]: return {"tipo": "raton", "n": int(e.button_index), "si": e.pressed}
	if e is InputEventJoypadButton: return {"tipo": "control", "n": int(e.button_index), "si": e.pressed}
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var ya: bool = gat.get(e.axis, false); var si: bool = e.axis_value > (0.3 if ya else 0.6)
		if si != ya: gat[e.axis] = si; return {"tipo": "gatillo", "n": int(e.axis), "si": si}
	return {}

func _nombre(b: Dictionary) -> String:
	if b.tipo == "tecla": return "tecla " + OS.get_keycode_string(b.n)
	return {"raton": "botón %d del ratón", "control": "botón %d del control", "gatillo": "gatillo %d del control"}[b.tipo] % b.n if b.tipo != "" else "la barra o Enter"

func _es(b: Dictionary, k: String) -> bool: return bot[k].tipo == b.tipo and bot[k].n == b.n

func _teclea() -> bool: return holo.prendido and holo.modo == "terminal" and c.pinta == 2 and not holo.escribe      # terminal abierta: puro teclado

func _input(e: InputEvent) -> void:
	if c == null: return
	if paso == 0 and estado in ["", "texto"] and e is InputEventKey and _teclea():
		if e.keycode == KEY_SPACE and not (e.ctrl_pressed or e.alt_pressed or e.meta_pressed):
			if e.echo and texto == "": _dice("Aquí me escribes. Para hablarme, pica la gema")
			elif e.pressed and not e.echo and texto != "": _letra(" ")
			get_viewport().set_input_as_handled(); return
		if not hay_cl and e.pressed and e.unicode >= 32 and e.unicode != 127 and not (e.ctrl_pressed and not e.alt_pressed): holo._teclado(true); holo.campo.text = char(e.unicode); holo.campo.caret_column = 1; get_viewport().set_input_as_handled(); return      # sin Claude Code abierto: platica por su cuenta
		if _edita(e): get_viewport().set_input_as_handled(); return
	if e is InputEventKey and e.echo and (con != "" and e.keycode == KEY_SPACE or paso > 0 or bot.escucha.tipo == "tecla" and e.keycode == bot.escucha.n): get_viewport().set_input_as_handled(); return
	if estado == "texto" and paso == 0 and e is InputEventKey and _edita(e): get_viewport().set_input_as_handled(); return
	var b := _cual(e)
	if b.is_empty(): return
	if paso > 0: _asigna(b); get_viewport().set_input_as_handled(); return
	var tecla: int = b.n if b.tipo == "tecla" else 0
	if tecla == KEY_F9 and b.si:
		paso = 1; t_paso = t; choca = false
		if estado != "": _pide("X"); _borra()
		get_viewport().set_input_as_handled(); return
	var mio := _es(b, "escucha"); var espacio: bool = tecla == KEY_SPACE and not mio
	if (mio or espacio) and holo.prendido and con == "" and not fijo:      # con una gema abierta no se escucha
		if mio:
			if b.si: _dice("Para hablarme, pica la gema")
			get_viewport().set_input_as_handled()
		return
	if espacio and b.si and (holo.escribe or e.ctrl_pressed or e.alt_pressed): return      # escribiendo es un espacio normal
	if mio or espacio:
		if b.si:
			if estado == "oye" and fijo: _suelta()
			elif estado in ["", "texto"]: con = "mio" if mio else "espacio"; fijo = false; t_boton = t; _empieza(mio)
		elif estado == "oye" and not fijo and con == ("mio" if mio else "espacio"):
			if t - t_boton >= (0.35 if mio else 0.25): _suelta()
			elif mio: fijo = true      # toque corto: sigue escuchando hasta el siguiente toque
			else:      # toque corto de Espacio: abre el teclado, como siempre
				var ya: bool = pedido; con = ""; pedido = true
				if texto != "" and not ya: estado = "texto"; _letra(" ")      # toque corto: un espacio
				else:
					if ya: _pide("X")      # ya habia empezado a escuchar: se cancela
					_borra()
					if not holo.prendido: _dice("Deja apretada la barra mientras hablas")
					if holo.prendido and holo.modo in ["terminal", "widget", "ilustra"] and c.pinta == 2: holo._teclado(true)
		elif not (con == "espacio" or mio): return
		get_viewport().set_input_as_handled(); return
	var m := _es(b, "manda")
	if m or tecla in [KEY_ENTER, KEY_KP_ENTER] and estado != "" and not e.ctrl_pressed:
		if b.si:
			if estado == "texto" or m and estado == "": _manda()
			elif estado == "oye": manda = true; _suelta()
			elif estado == "piensa": manda = true
		get_viewport().set_input_as_handled(); return
	if tecla == KEY_ESCAPE and b.si and estado != "":
		_pide("X"); _borra(); get_viewport().set_input_as_handled(); return
	if estado != "" and b.tipo == "tecla" and b.si: get_viewport().set_input_as_handled()      # mientras escucha, ninguna otra tecla hace nada

func _edita(e: InputEventKey) -> bool:      # ya hay texto dictado: tambien se corrige o completa con el teclado, en el mismo renglon
	if _es({"tipo": "tecla", "n": int(e.keycode)}, "escucha") or _es({"tipo": "tecla", "n": int(e.keycode)}, "manda"): return false
	if e.keycode == KEY_BACKSPACE:
		if e.pressed and texto != "": texto = texto.left(-1); t_tec = 0.0; _pide("B")
		if texto == "" and _teclea(): estado = ""
		return true
	if e.keycode == KEY_SPACE or e.unicode < 32 or e.unicode == 127 or (e.ctrl_pressed and not e.alt_pressed) or e.meta_pressed: return false
	if e.pressed: _letra(char(e.unicode))
	return true

func _letra(s: String) -> void:
	if not listo: _dice("Todavía me estoy preparando. Dame unos segundos"); return
	texto += s; estado = "texto"; t_tec = 0.0; _pide("K" + s)

func _asigna(b: Dictionary) -> void:
	if not b.si: return
	if b.tipo == "tecla" and b.n == KEY_ESCAPE: paso = 0; _dice("Sin cambios"); return
	if b.tipo == "tecla" and b.n == KEY_F9: return
	if b.tipo == "tecla" and b.n == KEY_DELETE: bot = {"escucha": NADA, "manda": NADA}; paso = 0; _guarda(); _dice("Listo: Espacio escucha y Enter manda"); return
	if b.tipo == "tecla" and (b.n in OCUPADAS or b.n > KEY_SPACE and b.n < KEY_SPECIAL): t_paso = t; choca = true; return      # letras, numeros y teclas que ya se usan
	choca = false
	var x := {"tipo": b.tipo, "n": b.n}
	if paso == 1: bot.escucha = x; paso = 2; t_paso = t; return
	if _es(b, "escucha"): return      # no puede ser el mismo
	bot.manda = x; paso = 0; _normal(); _guarda(); _dice("Listo. Escuchar: %s.  Mandar: %s" % [_nombre(bot.escucha), _nombre(bot.manda)])

func _normal() -> void:      # Espacio y Enter ya funcionan solos: no se guardan como boton aparte
	if bot.escucha.tipo == "tecla" and bot.escucha.n == KEY_SPACE: bot.escucha = NADA
	if bot.manda.tipo == "tecla" and bot.manda.n in [KEY_ENTER, KEY_KP_ENTER]: bot.manda = NADA

func _guarda() -> void:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(bot))

func _pide(q: String) -> void:
	t_pide = 0.0
	if listo: udp.put_packet(q.to_utf8_buffer())

func _empieza(ya: bool) -> void:
	if not listo: _dice("Todavía estoy preparando mi oído. Dame unos segundos"); con = ""; return
	if holo.escribe: holo._teclado(false)
	estado = "oye"; manda = false; oyendo = false; nivel = 0.0; c.bocina.stream_paused = true; pedido = false
	if ya: pedido = true; _pide("O")

func _suelta() -> void:
	if not pedido: pedido = true; _pide("O")
	estado = "piensa"; con = ""; fijo = false; t_boton = t; _pide("S")

func _borra() -> void: estado = ""; texto = ""; manda = false; con = ""; fijo = false; c.bocina.stream_paused = false

func _manda() -> void: _borra(); c._calla(); _pide("M")

func _dice(s: String) -> void: aviso = s; t_men = 3.0

func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT and estado == "oye" and not fijo and (con == "espacio" or bot.escucha.tipo in ["tecla", "raton"]): _suelta()      # cambio de ventana con la tecla apretada

func _process(d: float) -> void:
	if c == null: return
	t += d; t_tec += d; t_men -= d; enfoco = enfoco or get_window().has_focus()
	while udp.get_available_packet_count() > 0:
		var p := udp.get_packet().get_string_from_utf8()
		if not listo: udp.connect_to_host("127.0.0.1", udp.get_packet_port())      # solo habla con su propio programa
		match p.left(1):
			"L": listo = true; hay_cl = p != "L0"
			"N":
				nivel = float(p.substr(1))
				if not oyendo: oyendo = true; c.onda = 0.0      # la gema avisa que ya puede hablar
			"P":
				if estado == "oye": estado = "piensa"; fijo = false; con = ""; t_boton = t
			"T":
				var ve := p.substr(1).strip_edges()
				if estado != "" and not (estado == "texto" and (t_tec < 0.2 or texto.strip_edges() == ve)): texto = ve      # recien tecleado: espera la siguiente lectura
				if estado == "texto" and texto == "" and _teclea(): estado = ""
			"R":
				if estado != "piensa": continue
				texto = p.substr(1).strip_edges(); estado = "texto"
				if manda: _manda()
			"M": mandado = p.substr(1); t_mand = 0.0
			"E": texto = ""; _borra(); _dice(p.substr(1))
	if estado == "oye" and holo.prendido: _suelta()      # abrio una gema mientras hablaba: termina y se queda en teclado
	if estado == "oye" and not pedido and t - t_boton >= (0.25 if texto != "" else 0.1 if holo.prendido else 0.0): pedido = true; _pide("O")      # Espacio: hasta saber que no fue un toque corto
	t_pide += d
	if estado == "oye" and pedido and not oyendo and t_pide > 0.4: _pide("O")      # insiste hasta que el microfono abra
	if estado == "piensa" and t - t_boton > 40.0: _borra(); _dice("No pude entender el audio")
	if paso > 0 and t - t_paso > 20.0: paso = 0; _dice("Sin cambios")
	if estado != "" and not c.suena: c.t_sig = maxf(c.t_sig, 0.2)      # mientras hablas, el no empieza otra frase
	var oy := estado == "oye" and oyendo; nivel_s = lerpf(nivel_s, clampf((nivel - 0.13) / 0.5, 0.0, 1.0) if oy else 0.0, 1.0 - exp(-d * 16.0)); brillo = move_toward(brillo, 1.0 if oy else 0.0, d * 4.0); t_onda += d      # su energia se pone verde y sigue tu voz
	if oy and nivel_s > pico + 0.18 and t_onda > 0.45: t_onda = 0.0; c.onda = 0.0      # cada golpe de voz lanza una onda desde la gema
	pico = lerpf(pico, nivel_s, 1.0 - exp(-d * 5.0)); var a := ""; var b := ""; var tu := "TÚ > " + texto.right(150)
	if paso > 0: a = ("Esa tecla ya se usa. " if choca else "") + "Presiona el botón para " + ("ESCUCHAR" if paso == 1 else "MANDAR"); b = "ASIGNAR %d DE 2   ESC CANCELA   SUPR BORRA" % paso
	elif estado == "oye" and (pedido or texto != ""): a = tu + ("_" if fmod(t, 0.8) < 0.4 else " "); b = "● TE ESCUCHO" if oyendo else "UN MOMENTO..."
	elif estado == "piensa": a = tu; b = "ENTENDIENDO" + ".".repeat(1 + int(t * 3.0) % 3)
	elif estado == "texto": a = tu + ("_" if fmod(t, 0.8) < 0.4 else " "); b = "ENTER ENVÍA   ESC BORRA" if _teclea() else "ENTER ENVÍA   ESCRIBE PARA CORREGIR   BARRA DICTA MÁS   ESC BORRA"
	elif t_men > 0.0: a = aviso; b = " "
	elif listo and t > 6.0 and not enfoco: a = ""; b = "DAME UN CLIC PARA ESCUCHARTE"      # el teclado sigue en otra ventana
	elif mandado != "":      # se queda hasta que contesta, para que sepas que si llego
		t_mand += d; a = "TÚ > " + mandado.right(150); b = "✓ MANDADO" if t_mand < 2.5 else "✓ MANDADO.  ESTOY EN ELLO" + ".".repeat(1 + int(t * 2.0) % 3)
		if c.suena or t_mand > 45.0: mandado = ""
	bajo.visible = b != "" and not holo.prendido      # holograma apagado: pantalla completa, solo un subtitulo discreto
	if bajo.visible: bajo.text = (b.strip_edges() + "\n" + (a if texto != "" or paso > 0 or estado == "" else "")).strip_edges()
	holo.dicta.text = a; holo.oir = b
