extends Node3D
## Jadetron en tiempo real. Clic y arrastrar gira, rueda acerca
var oreja; var q := [true, true, true, true, true, true, true, true, true, true]
var cam := Camera3D.new(); var cam2 := Camera3D.new(); var espejo := SubViewport.new(); var amb := Environment.new(); var amb2: Environment
var luces := []; var ojos := []; var t_parp := 2.0; var parp := 9.0; var mir := Vector2.ZERO; var sac := Vector2.ZERO; var t_sac := 0.0; var eje := Node3D.new(); var piel: ShaderMaterial; var pest: ShaderMaterial; var malla_piel: MeshInstance3D; var sub := 0.0; var piso: ShaderMaterial; var cielo: ShaderMaterial;
var gx := 0.35; var gy := 0.03; var vx := 0.0; var vy := 0.0; var dist := 9.3; var dmeta := 9.3; var luz := 0.0; var quieto := 99.0; var info: Dictionary; var centro := 1.38

func _tex(n: String, mip := true) -> ImageTexture:
	var i := Image.load_from_file(ProjectSettings.globalize_path("res://" + n)); if mip: i.generate_mipmaps(n == "normales.png")
	return ImageTexture.create_from_image(i)

func _ready() -> void:
	q[5] = false      # el reflejo del piso arranca apagado (tecla 6)
	info = JSON.parse_string(FileAccess.get_file_as_string("res://cabeza.json"))
	var col := _tex("piel.png"); var nor := _tex("normales.png"); var map := _tex("mapas.png")
	var f := FileAccess.open("res://cabeza.bin", FileAccess.READ); var fb := FileAccess.open("res://boca.bin", FileAccess.READ); boca_t = ImageTexture.create_from_image(Image.create_from_data(512, 4608, false, Image.FORMAT_RGBF, FileAccess.get_file_as_bytes("res://boca_pelo.bin")))
	for nom in ["piel", "ojos", "cornea", "dientes", "encias"]:
		var n := int(info[nom]); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
		var v := f.get_buffer(n * 12).to_float32_array(); var de := f.get_buffer(n * 12).to_float32_array(); var no := f.get_buffer(n * 12).to_float32_array(); var uv := f.get_buffer(n * 8).to_float32_array()
		var bm := PackedFloat32Array(); var bd := []; var hb: bool = nom in ["piel", "dientes", "encias"]
		if hb:
			bm = fb.get_buffer(n * 4).to_float32_array(); for j in 3: bd.append(fb.get_buffer(n * 16).to_float32_array()); st.set_custom_format(j + 1, SurfaceTool.CUSTOM_RGBA_FLOAT)
		for k in n:
			if hb:
				st.set_color(Color(bm[k], 0, 0)); for j in 3: var b: PackedFloat32Array = bd[j]; st.set_custom(j + 1, Color(b[k * 4], b[k * 4 + 1], b[k * 4 + 2], b[k * 4 + 3]))
			st.set_custom(0, Color(de[k * 3], de[k * 3 + 1], de[k * 3 + 2])); st.set_normal(Vector3(no[k * 3], no[k * 3 + 1], no[k * 3 + 2])); st.set_uv(Vector2(uv[k * 2], uv[k * 2 + 1])); st.add_vertex(Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2]))
		st.index(); st.generate_tangents(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); add_child(mi); mallas[nom] = mi
		if nom == "piel":
			piel = ShaderMaterial.new(); piel.shader = load("res://piel.gdshader"); piel.set_shader_parameter("color_t", col); piel.set_shader_parameter("normal_t", nor); piel.set_shader_parameter("mapas", map); piel.set_shader_parameter("poros", _tex("poros.png")); piel.set_shader_parameter("lisa_t", _tex("piel_lisa.png")); piel.set_shader_parameter("zonas", _tex("zonas.png")); piel.set_shader_parameter("boca_t", boca_t); mi.material_override = piel; malla_piel = mi
		elif nom == "ojos" or nom == "cornea":
			var m := ShaderMaterial.new(); m.shader = load("res://ojo.gdshader" if nom == "ojos" else "res://cornea.gdshader"); mi.material_override = m; ojos.append(m); if nom == "cornea": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for k in 2:
				var o: Dictionary = info.ojos_datos[k]; m.set_shader_parameter("c%d" % k, Vector3(o.c[0], o.c[1], o.c[2])); m.set_shader_parameter("e%d" % k, Vector3(o.e[0], o.e[1], o.e[2]))
		else:
			var m := ShaderMaterial.new(); m.shader = load("res://boca.gdshader"); mi.material_override = m; m.set_shader_parameter("diente", 1.0 if nom == "dientes" else 0.0); bocas.append(m)
	ojos[0].set_shader_parameter("iris_t", _tex("iris.png")); var fp := FileAccess.open("res://pestanas.bin", FileAccess.READ); var np := fp.get_32(); var pv := fp.get_buffer(np * 12).to_float32_array(); var pd := fp.get_buffer(np * 12).to_float32_array()
	var sp := SurfaceTool.new(); sp.begin(Mesh.PRIMITIVE_TRIANGLES); sp.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	var fg := FileAccess.open("res://pestanas_gesto.bin", FileAccess.READ); var pg := []
	for j in 3: pg.append(fg.get_buffer(np * 12).to_float32_array()); sp.set_custom_format(j + 1, SurfaceTool.CUSTOM_RGB_FLOAT)
	for k in np:
		for j in 3: var g: PackedFloat32Array = pg[j]; sp.set_custom(j + 1, Color(g[k * 3], g[k * 3 + 1], g[k * 3 + 2]))
		sp.set_custom(0, Color(pd[k * 3], pd[k * 3 + 1], pd[k * 3 + 2])); sp.set_normal(Vector3(0, 0.3, 0.95)); sp.add_vertex(Vector3(pv[k * 3], pv[k * 3 + 1], pv[k * 3 + 2]))
	var mp := MeshInstance3D.new(); mp.mesh = sp.commit(); mallas["pest"] = mp; pest = ShaderMaterial.new(); pest.shader = load("res://pestana.gdshader"); mp.material_override = pest; add_child(mp)
	_camiseta()
	# tres luces de estudio
	add_child(eje)
	for d in [[Vector3(-3.6, 4.6, 7.4), 1.30, 0.8, Color(1, 0.965, 0.92)], [Vector3(5.4, 2.4, 6.4), 0.36, 2.0, Color(0.95, 0.975, 1)], [Vector3(5.0, 5.2, -6.2), 1.1, 0.9, Color(1, 0.99, 0.97)]]:
		var l := SpotLight3D.new(); eje.add_child(l); l.look_at_from_position(d[0], Vector3(0, 1.8, 0)); l.light_energy = d[1]; l.light_size = d[2]; l.light_color = d[3]; l.spot_range = 30.0; l.spot_angle = 34.0; l.spot_attenuation = 0.35; l.shadow_enabled = true; l.shadow_bias = 0.014; l.shadow_normal_bias = 1.0; l.light_specular = 0.75; l.set_meta("t", d[2]); luces.append(l)
		if d[0].z < 0.0: l.light_specular = 0.16; l.shadow_caster_mask = 0xFFFFFFFB
	var sk := Sky.new(); cielo = ShaderMaterial.new(); cielo.shader = load("res://cielo.gdshader"); sk.sky_material = cielo; sk.radiance_size = Sky.RADIANCE_SIZE_512; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	amb.background_mode = Environment.BG_COLOR; amb.background_color = Color.BLACK; amb.sky = sk; amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; amb.ambient_light_color = Color(1, 0.98, 0.96); amb.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; amb.ambient_light_energy = 0.36
	amb.ssao_radius = 0.35; amb.ssao_intensity = 1.5; amb.ssao_power = 1.4; amb.glow_intensity = 0.55; amb.glow_bloom = 0.03; amb.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT; amb.glow_hdr_threshold = 0.9
	amb2 = amb.duplicate(); var we := WorldEnvironment.new(); we.environment = amb; add_child(we)
	cam.fov = 26.0; cam.attributes = CameraAttributesPractical.new(); add_child(cam); cam.make_current(); cam.cull_mask = 7
	# piso con reflejo planar
	espejo.world_3d = get_world_3d(); espejo.use_hdr_2d = false; espejo.msaa_3d = Viewport.MSAA_2X; add_child(espejo); cam2.fov = 26.0; cam2.cull_mask = 5; amb2.tonemap_mode = Environment.TONE_MAPPER_LINEAR; amb2.ssao_enabled = false; amb2.glow_enabled = false; cam2.environment = amb2; espejo.add_child(cam2)
	piso = ShaderMaterial.new(); piso.shader = load("res://piso.gdshader"); piso.set_shader_parameter("espejo", espejo.get_texture()); var pl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); pl.mesh = pm; pl.material_override = piso; pl.layers = 2; pl.position.y = -0.02; add_child(pl); suelo = pl; farol.omni_range = 40.0; farol.omni_attenuation = 0.2; farol.light_specular = 0.2; farol.light_energy = 0.0; add_child(farol)
	get_viewport().set_positional_shadow_atlas_quadrant_subdiv(0, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1); get_viewport().set_positional_shadow_atlas_quadrant_subdiv(1, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1); get_viewport().set_positional_shadow_atlas_quadrant_subdiv(2, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1)      # sombra nitida de cada pelito
	var cp := CanvasLayer.new(); cp.layer = 0; add_child(cp); pelicula = ColorRect.new(); pelicula.set_anchors_preset(Control.PRESET_FULL_RECT); pelicula.mouse_filter = Control.MOUSE_FILTER_IGNORE; var mf := ShaderMaterial.new(); mf.shader = load("res://pelicula.gdshader"); pelicula.material = mf; cp.add_child(pelicula)
	_aplicar()
	if OS.get_cmdline_user_args().is_empty(): _platica("--platica")
	for a in OS.get_cmdline_user_args(): if a.begins_with("--platica"): _platica(a)
# hablar: silabas al azar (A, O, E) con cierres, pausas y enfasis. Cada frase trae su animo: angulo de cabeza, sonrisa leve, cejas; en la silaba fuerte la cabeza asiente y las cejas acompanan
var boca_t: ImageTexture; var bocas := []; var boca := Vector3.ZERO; var boca_m := Vector3.ZERO; var boca_v := Vector3.ZERO; var hablando := false; var t_sil := 0.0; var silabas := 6; var abre := false
var gesto := Vector3.ZERO; var gesto_b := Vector3.ZERO; var golpe := 0.0; var golpe_s := 0.0; var ladeo := 0.0; var ladeo_m := 0.0; var t_ceja := 1.5; var giro := Vector3.ZERO; var giro_m := Vector3.ZERO; var t_giro := 0.0; var t_ani := 0.0; var vivo := false; var hacia := 3; var animo := 0
var aire := 0.35; var t_inh := 0.0; var inh := 0.0; var gasto := 0.15; var t_res := 0.0; var ritmo := 1.0; var fuerza := 1.0; var t_si := 9.0; var si_f := 0.0; var hondo := 0.95; var ruido := FastNoiseLite.new()

func _frase() -> void:      # animo, ritmo y fuerza de la siguiente frase
	var antes := animo; animo = randi() % 5; if animo == antes: animo = (animo + randi_range(1, 4)) % 5
	silabas = randi_range(3, 7) if randf() < 0.3 else randi_range(8, 18); hacia = randi_range(1, 3); ritmo = randf_range(0.95, 1.32); fuerza = randf_range(0.95, 1.18)
	gesto_b = [Vector3(0.25, 0.0, 0.95), Vector3(0.62, 0.0, 0.70), Vector3(0.18, 0.18, 0.50), Vector3(0.32, 0.0, 0.78), Vector3(0.48, 0.0, 0.52)][animo] * randf_range(0.8, 1.12)      # risueno, emocionado, intrigado, calido, sorprendido
	; _angulo(1.0)

func _angulo(f: float) -> void:      # x asiente, y voltea, z ladea (radianes); a veces apenas se mueve
	var g := f * (0.35 if randf() < 0.3 else 1.0); giro_m = Vector3(randfn(-0.006, 0.030), clampf(giro_m.y * -0.35 + randfn(0.0, 0.095), -0.19, 0.19), randfn(0.0, 0.050)).clampf(-0.19, 0.19) * g; t_giro = randf_range(0.8, 2.6)
	if randf() < 0.3: t_parp = minf(t_parp, 0.05)      # al cambiar de angulo es comun parpadear

func _pausa() -> void:      # termina la frase: si queda poco aire respira hondo; si no, pausa corta
	boca_m = Vector3.ZERO; abre = false
	if aire < 0.42: t_inh = randf_range(0.65, 1.0); hondo = randf_range(0.85, 1.0); t_sil = t_inh + randf_range(0.05, 0.25)
	else: t_sil = randf_range(0.18, 0.60)
	if randf() < 0.5: t_si = 0.0; si_f = randf_range(0.7, 1.3)      # asiente
	if randf() < 0.6: t_parp = minf(t_parp, randf_range(0.03, 0.2))
	_frase()

func _respira(d: float, habla: bool) -> void:
	if habla:
		if t_inh > 0.0: t_inh -= d; aire = lerpf(aire, hondo, 1.0 - exp(-d * 4.2))
		elif boca.length() > 0.05: aire = maxf(aire - d * gasto * lerpf(0.7, 1.3, minf(boca.length(), 1.0)), 0.0)      # el aire se gasta al hablar
	else:
		t_inh = 0.0; t_res += d * 0.25; var c := fposmod(t_res, 1.0); var obj := 0.16 + 0.42 * (smoothstep(0.0, 0.38, c) * (1.0 - smoothstep(0.46, 0.95, c))); aire = lerpf(aire, obj, 1.0 - exp(-d * 4.0))      # en reposo: respiracion tranquila
	inh = lerpf(inh, 1.0 if t_inh > 0.0 else 0.0, 1.0 - exp(-d * (5.5 if t_inh > 0.0 else 3.0))); piel.set_shader_parameter("aire", aire); camisa.material_override.set_shader_parameter("aire", aire)

func _habla(d: float) -> void:
	d = minf(d, 0.05); var corre: bool = hablando; _respira(d, corre and (not platica or suena or t_inh > 0.0))
	if not corre: boca_m = Vector3.ZERO; t_sil = 0.0; abre = false; gesto_b = Vector3.ZERO; giro_m = Vector3.ZERO; ladeo_m = 0.0; golpe = 0.0; t_si = 9.0      # al cortar se queda quieto y al frente
	else:
		if not vivo: vivo = true; ruido.frequency = 0.35; ruido.seed = randi(); _pausa(); t_inh = 0.7; hondo = 0.95; t_sil = 0.75      # antes de empezar toma aire
		t_sil -= d; t_ani += d; t_giro -= d; t_ceja -= d
		if t_giro <= 0.0: _angulo(1.0)
		if t_ceja <= 0.0:      # de repente levanta una sola ceja
			if ladeo_m == 0.0: ladeo_m = (1.0 if randf() < 0.65 else -1.0) * randf_range(0.35, 0.85); t_ceja = randf_range(0.35, 1.2)
			else: ladeo_m = 0.0; t_ceja = randf_range(2.5, 8.0)
		if platica: _sigue_audio()
		elif t_sil <= 0.0:
			if abre:
				abre = false; silabas -= 1; hacia -= 1
				if silabas <= 0 or aire < 0.04: _pausa()
				else: boca_m *= 0.0 if randf() < 0.35 else randf_range(0.12, 0.42); t_sil = randf_range(0.05, 0.10) / ritmo
			else:
				var fuerte := hacia <= 0; abre = true; var f := (randf_range(0.80, 1.05) if fuerte else randf_range(0.30, 0.72)) * fuerza * lerpf(0.72, 1.0, smoothstep(0.0, 0.4, aire)); var r := randf(); var otra := randf_range(0.0, 0.25) * f; t_sil = (randf_range(0.16, 0.27) if fuerte else randf_range(0.075, 0.16)) / ritmo
				boca_m = Vector3(f, 0, otra) if r < 0.45 else (Vector3(otra * 0.5, f, 0) if r < 0.70 else Vector3(otra, 0, f))
				if not fuerte and randf() < 0.035: boca_m = Vector3(0.16, 0, 0.20); t_sil = randf_range(0.28, 0.50)      # titubea: "eh..."
				if fuerte: golpe = randf_range(0.6, 1.1); hacia = randi_range(2, 4)
	if not vivo: return
	var bm := boca_m + Vector3(0.13, 0.0, 0.0) * inh * float(t_inh > 0.0)      # entreabre los labios al tomar aire
	boca = boca.lerp(bm, 1.0 - exp(-d * (32.0 if suena else 20.0 if t_inh <= 0.0 else 8.0))).clamp(Vector3.ZERO, Vector3.ONE * 1.1); golpe *= exp(-d * 4.2); golpe_s = lerpf(golpe_s, golpe, 1.0 - exp(-d * 15.0)); t_si += d
	var gm := gesto_b + (Vector3(0.40, 0.10, 0.10) if animo == 2 else Vector3(0.70, 0.0, 0.18)) * golpe_s + Vector3(0.14, 0.0, 0.0) * inh + (Vector3(0.0, 0.0, 0.22) if corre and not abre and t_sil > 0.12 else Vector3.ZERO); gm.z = minf(gm.z, 1.1) * (1.0 - 0.45 * minf(boca.y, 1.0)); if platica: gm = Vector3(gm.x * 0.8 + 0.30, -0.55, clampf(gm.z * 0.45 + 0.85, 0.0, 1.45) * (0.55 if pinta == 2 else 1.0) * (1.0 - 0.15 * minf(boca.y, 1.0)))      # platicando: siempre amable, sonrisa puesta y ceno relajado
	if pinta == 2: gm = Vector3(gm.x * 0.38 - 0.05, 0.10, clampf(gm.z * 0.30, 0.0, 0.42))      # Jadetron: sereno, atento, seguro
	gesto = gesto.lerp(gm, 1.0 - exp(-d * 9.0)); ladeo = lerpf(ladeo, ladeo_m, 1.0 - exp(-d * 11.0)); giro = giro.lerp(giro_m, 1.0 - exp(-d * 3.0))
	if not corre and boca.length() + gesto.length() + absf(ladeo) + giro.length() * 4.0 + golpe_s + inh < 0.008: boca = Vector3.ZERO; gesto = Vector3.ZERO; ladeo = 0.0; giro = Vector3.ZERO; golpe_s = 0.0; inh = 0.0; vivo = false
	_boca()

# te sigue con la camara: primero voltean los ojos y luego la cabeza. Las imagenes no se guardan ni salen de la computadora
var srv := TCPServer.new(); var con: StreamPeerTCP; var texto := ""; var pid_cam := -1; var ves := false; var t_ves := 9.0; var a_ti := Vector2.ZERO; var cab_s := Vector2.ZERO; var vista := Vector2.ZERO; var desvio := Vector2.ZERO; var desvio_m := Vector2.ZERO; var error_mira := 0.0; var largo_m := Vector2.ZERO; var punto := Vector2.ZERO; var busca := Vector2.ZERO; var t_vis := 0.0; var lado_ojo := 1.0; var cab_m := Vector2.ZERO; var t_cab := 0.0; var base_yy := 0.0; var hay_base := false; var foco: Label; var falsa := false; var estado := ""; var t_est := 0.0; var ult_x := 0.0; var ult_y := 0.0; var base_x := 0.0; var prim := []

func _camara_ojo(si: bool) -> void:
	if not si:
		if con: con.disconnect_from_host()
		con = null; srv.stop(); ves = false; if foco: foco.text = "Cámara apagada: F2 la prende"
		return
	if srv.listen(0, "127.0.0.1") != OK: return
	var v := cola.get_base_dir(); pid_cam = OS.create_process(v.path_join("../venv/Scripts/pythonw.exe").simplify_path(), [v.path_join("cabeza_simulada.py" if falsa else "cabeza.py"), str(srv.get_local_port())]); if foco: foco.text = "Prendiendo cámara..."

# al terminar una frase corta a otro angulo, se queda un momento y rebota de regreso al frente. Solo sin gemas ni menu; F7 lo pide. En mensajes largos, tambien entre frases cada ocho segundos o mas
var t_cine := 99.0; var t_msj := 0.0; var pide_c := false; var escena := -1.0; var toma := Vector3.ZERO; const QUEDA := 2.4
func _cine(d: float) -> void:
	var libre: bool = holo == null or not (holo.prendido or holo.escribe); libre = libre and not (cal and cal.caja.visible)
	t_msj += d
	if escena < 0.0:
		t_cine += d; var va := pide_c; pide_c = false
		if not va or not libre: return
		var li := [Vector3(0.95, 0.05, 6.6), Vector3(-1.10, 0.03, 6.8), Vector3(0.60, -0.12, 6.0), Vector3(-0.55, 0.26, 6.4), Vector3(-1.40, 0.02, 7.0)]; var ot: Vector3 = li.pick_random(); while ot == toma: ot = li.pick_random()
		toma = ot; escena = 0.0
	escena += d
	if escena < QUEDA and not libre: escena = QUEDA      # abriste una gema: regresa ya
	var u := escena - QUEDA; var k := 1.0 if u < 0.0 else exp(-5.0 * u) * cos(10.0 * u)
	if u >= 0.0 and u < d: onda = 0.0      # al regresar la gema lanza su onda
	var pase := 0.05 * minf(escena, QUEDA) * signf(toma.x)      # la toma camina despacito
	gx += (toma.x + pase) * k; gy += toma.y * k; dist += (toma.z - dist) * k
	if u > 1.3: escena = -1.0; t_cine = 0.0; pide_c = false

func _te_sigue(d: float) -> void:
	if srv.is_listening() and srv.is_connection_available(): con = srv.take_connection(); con.set_no_delay(true); texto = ""
	t_ves += d
	if con:
		con.poll(); var n := con.get_available_bytes()
		if n > 0:
			texto += con.get_utf8_string(n); var l := texto.split("\n"); texto = l[-1]
			for i in range(l.size() - 1):
				var j = JSON.parse_string(l[i]); if not (j is Dictionary): continue
				if j.has("error"): foco.text = str(j.error); continue
				if j.get("cara", false):
					if not hay_base:      # el primer segundo que te ve lo toma como tu lugar de frente
						prim.append(Vector2(j.x, j.y)); t_ves = 9.0; if prim.size() < 24: continue
						var xs := prim.map(func(q: Vector2) -> float: return q.x); var ys := prim.map(func(q: Vector2) -> float: return q.y); xs.sort(); ys.sort(); base_x = xs[12]; base_yy = ys[12]; hay_base = true
					base_yy = lerpf(base_yy, j.y, 0.002); base_x = lerpf(base_x, j.x, 0.0015); ult_x = j.x; ult_y = j.y; a_ti = Vector2(clampf(atan((float(j.x) - base_x) / 58.0) * 1.75, -0.80, 0.80), clampf(atan((float(j.y) - base_yy * 0.8) / 58.0) * 1.35, -0.30, 0.30)); t_ves = 0.0
				foco.text = "● Cámara" if j.get("cara", false) else "● Cámara: no te veo"
	t_est += d; if foco and (foco.text != estado or t_est > 2.0): t_est = 0.0; estado = foco.text; var fe := FileAccess.open(cola.path_join("../estado.txt"), FileAccess.WRITE); if fe: fe.store_string(estado + "  fps %d  giro %.1f  x %.1f  centro %.1f" % [Engine.get_frames_per_second(), rad_to_deg(a_ti.x), ult_x, base_x])      # solo el letrero, nunca imagenes
	# a donde mira, como una persona: tus ojos (uno y otro), un instante tu boca, a veces desvia la vista para pensar; si te vas, te busca
	t_vis -= d; var te_ve := t_ves < 0.8 and hay_base
	if te_ve != ves:
		ves = te_ve; t_vis = 0.0; if ves: ladeo_m = 0.0; golpe = 0.7; t_parp = minf(t_parp, 0.05)      # te reconoce al volver
	if t_vis <= 0.0:
		var az := randf(); punto = Vector2.ZERO; busca = Vector2.ZERO
		if not ves:
			t_vis = randf_range(0.9, 2.2); if hay_base and t_ves > 1.5 and t_ves < 12.0: busca = Vector2(randf_range(-0.30, 0.30), randf_range(-0.05, 0.06))
		elif suena and az < 0.015: busca = Vector2(randf_range(0.12, 0.20) * (1.0 if randf() < 0.5 else -1.0), randf_range(-0.10, 0.04)); t_vis = randf_range(0.30, 0.55)      # piensa, y regresa a ti
		else: lado_ojo = -lado_ojo; punto = Vector2(0.010 * lado_ojo, 0.0); t_vis = randf_range(1.0, 3.2)      # tus ojos
	# el punto de vista se mueve contigo, como si la pantalla fuera una ventana
	if ves: vista = vista.lerp(a_ti, 1.0 - exp(-d * 9.0))
	gx = vista.x * 0.90; gy = 0.02 - vista.y * 0.80; vx = 0.0; vy = 0.0; _camara(); var ori := cam.get_camera_transform().origin; var di := dist; _cine(d)      # la cabeza te sigue a ti, no al corte de camara
	if escena >= 0.0: _camara(); dist = di
	# y mira exactamente a ese punto
	var desde := Vector3(0.0, 2.31, 0.45); var u := ori - desde; var m := Vector2(atan2(u.x, u.z), -atan2(u.y, Vector2(u.x, u.z).length())); var mb := busca + punto
	if mb.distance_to(desvio_m) > 0.005: if mb.distance_to(desvio_m) > 0.15 and randf() < 0.6: t_parp = minf(t_parp, 0.02)
	desvio_m = mb; desvio = desvio.lerp(desvio_m, 1.0 - exp(-d * 30.0)); var mc := m + busca * 0.3
	if mc.distance_to(cab_m) > 0.05 or t_cab > 0.0: t_cab += d
	if t_cab > 0.14: cab_m = cab_m.lerp(mc, 1.0 - exp(-d * 9.0)); if mc.distance_to(cab_m) < 0.012: t_cab = 0.0      # la cabeza reacciona despues que los ojos
	largo_m = largo_m.lerp(mc, 1.0 - exp(-d * 0.8)); cab_s = cab_s.lerp(cab_m * Vector2(0.78, 0.66) + largo_m * Vector2(0.34, 0.33) + Vector2(0.0, -0.105), 1.0 - exp(-d * 6.0))

var descanso; var linea := false; var lleno := 1.0; var trazos: MeshInstance3D; var holo; var lado_h := 0.0; var atras := 0.0; var t_holo := 0.0; var flota := 0.0; var capa: MeshInstance3D; var mallas := {}; var caras := {}; var con_vis := false; var energia := 0.0; var fase := 0.0; var t_fase := 5.0; var onda := 9.0
func _cambia_cara(vi: bool) -> void:      # carga la cabeza del personaje
	if vi == con_vis: return
	if caras.is_empty():
		var y := {"info": info, "nor": piel.get_shader_parameter("normal_t"), "map": piel.get_shader_parameter("mapas"), "boca": boca_t}
		for n in mallas: y[n] = mallas[n].mesh
		caras = {false: y, true: y}
	con_vis = vi; var c: Dictionary = caras[vi]; info = c.info; piel.set_shader_parameter("normal_t", c.nor); piel.set_shader_parameter("mapas", c.map); piel.set_shader_parameter("boca_t", c.boca)
	for n in mallas: mallas[n].mesh = c[n]
	for m in ojos:
		for k in 2: var o: Dictionary = info.ojos_datos[k]; m.set_shader_parameter("c%d" % k, Vector3(o.c[0], o.c[1], o.c[2])); m.set_shader_parameter("e%d" % k, Vector3(o.e[0], o.e[1], o.e[2]))
	if vi and capa == null:
		var f := FileAccess.open("res://capa.bin", FileAccess.READ); var nv := f.get_32(); var ni := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); capa = MeshInstance3D.new(); capa.mesh = am; var m := ShaderMaterial.new(); m.shader = load("res://capa.gdshader"); capa.material_override = m; add_child(capa)
	if capa: capa.visible = vi
	cam.v_offset = 0.0; cam.h_offset = 0.0; lado_h = 0.0
	pide_som = true

func mira_holo() -> void:      # de reojo ve su terminal, y regresa a ti
	if t_holo > 0.0 or not ves: return
	t_holo = 9.0; busca = Vector2(0.34, 0.02); punto = Vector2.ZERO; t_vis = 0.65

func _poder(d: float) -> void:      # la gema late con la voz, la energia sale de ella por las lineas, y a veces cambia de densidad
	t_holo -= d
	if pinta != 2: return
	var voz := minf(boca.length() * 1.3, 1.0) if suena else 0.0; var mus: bool = holo and holo.modo == "youtube" and holo.cuadros > 0      # con video, sus poderes siguen el sonido del video
	var ene := maxf(voz, 0.04 + 1.25 * holo.ritmo * holo.ritmo) if mus else 0.25 + 0.75 * voz; var oi: float = oreja.brillo if oreja else 0.0; if oi > 0.01: ene = lerpf(ene, 0.10 + 1.7 * oreja.nivel_s, oi)      # te escucha: su poder sigue tu voz
	energia = lerpf(energia, ene, 1.0 - exp(-d * (22.0 if mus or oi > 0.5 else 8.0))); onda += d * (2.4 if mus else 1.5); t_fase -= d
	if not mus and ((golpe > 0.8 and onda > 2.2) or onda > 6.0): onda = 0.0
	_traza(d)
	if t_fase < -5.0: t_fase = randf_range(9.0, 16.0)
	fase = smoothstep(0.0, 1.1, -t_fase) * (1.0 - smoothstep(3.9, 5.0, -t_fase)) if cal == null or cal.nivel > 0 else 0.0; capa.material_override.set_shader_parameter("aire", aire); flota += d; cam.v_offset = 0.055 * sin(flota * 0.9) + 0.018 * sin(flota * 2.1); cam.h_offset = lado_h + 0.022 * sin(flota * 0.53);      # flota apenas
	var ms: Array = [piel, camisa.material_override, capa.material_override] + ojos
	for m in ms: m.set_shader_parameter("energia", energia); m.set_shader_parameter("onda", onda); m.set_shader_parameter("fase", fase); m.set_shader_parameter("oye", oi)
	if holo: holo.t_pres += d; var tp_: float = holo.t_pres; piel.set_shader_parameter("presion", smoothstep(0.0, 0.07, tp_) * (1.0 - smoothstep(0.15, 0.26, tp_)) - smoothstep(0.22, 0.30, tp_) * exp(-maxf(tp_ - 0.30, 0.0) * 4.5))      # se hunde, regresa y destella
	for s in (holo.capas if holo else []): s.set_shader_parameter("oye", oi)


var pinta := 0; var mercurio := false; var muda := 1.0
func _muda(v: float) -> void:      # avance de la ola de escamas; el cielo se queda en mercurio mientras dura para que el metal no se vea negro
	muda = v
	for mt in [piel, camisa.material_override, capa.material_override] + ojos: mt.set_shader_parameter("muda", v)
	cielo.set_shader_parameter("merc", float(mercurio) if v >= 1.0 else 1.0)

var sonaja := AudioStreamPlayer.new()
func _cascabel() -> void:      # ruido de cascabel mientras cambian las escamas: muchos chasquidos cortos, hecho aqui mismo
	var hz := 22050; var n := int(hz * 2.2); var s := PackedFloat32Array(); s.resize(n); var t := 0.0
	while t < 2.15:
		var a := int(t * hz); var f := randf_range(2600.0, 5200.0); var vol := randf_range(0.35, 1.0) * sin(PI * clampf((t + 0.1) / 2.35, 0.0, 1.0))
		for i in mini(int(hz * 0.02), n - a):
			var k := float(i) / hz; s[a + i] += (sin(TAU * f * k) * 0.6 + randf_range(-0.6, 0.6)) * exp(-k * 320.0) * vol
		t += randf_range(0.012, 0.030)
	var datos := PackedByteArray(); datos.resize(n * 2)
	for i in n: datos.encode_s16(i * 2, int(clampf(s[i] * 0.35, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = hz; w.data = datos
	if not sonaja.is_inside_tree(): add_child(sonaja)
	sonaja.stream = w; sonaja.play()

var arte := 1      # 1: skin mexicano, 0: plateado
func _ligero() -> void:      # las lineas no necesitan sombras, piel ni desenfoque: la tarjeta trabaja mucho menos
	if not linea: return
	var v := get_viewport(); v.msaa_3d = Viewport.MSAA_DISABLED; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED); q[7] = false; cam.attributes.dof_blur_far_enabled = false; cam.attributes.dof_blur_near_enabled = false; piel.set_shader_parameter("ligero", 1.0); pelicula.visible = false
	for l in luces: l.shadow_enabled = false
	if grande: v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = minf(0.75, v.scaling_3d_scale)

func _traza(d: float) -> void:
	lleno = move_toward(lleno, 0.0 if linea else 1.0, minf(d, 0.1) / 1.8)
	if trazos: trazos.visible = lleno < 1.0
	if lleno < 1.0:
		if trazos == null:
			trazos = MeshInstance3D.new(); var qm := QuadMesh.new(); trazos.mesh = qm; trazos.extra_cull_margin = 16384.0; trazos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var mt := ShaderMaterial.new(); mt.shader = load("res://lineas.gdshader"); mt.render_priority = -120; trazos.material_override = mt; add_child(trazos)
		trazos.visible = true; var mm: ShaderMaterial = trazos.material_override; var ta := get_viewport().get_visible_rect().size; mm.set_shader_parameter("lleno", lleno); mm.set_shader_parameter("energia", energia); mm.set_shader_parameter("onda", onda); mm.set_shader_parameter("oye", oreja.brillo if oreja else 0.0); mm.set_shader_parameter("gema", cam.unproject_position(holo.PIV + _cabeza() * (holo.GEMA - holo.PIV)) / ta if holo else Vector2(0.5, 0.2))
		if holo:      # donde caen en pantalla los rasgos que van en blanco
			var cb = _cabeza(); var pv: Vector3 = holo.PIV; var u: float = (cam.unproject_position(pv + cb * (Vector3(-0.014, 1.62, 0.72) - pv)) - cam.unproject_position(pv + cb * (Vector3(-0.014, 2.79, 0.72) - pv))).length() / 1.17 / ta.y; var ra := []
			for r in [[Vector3(-0.32, 2.31, 0.62), 0.21, 0.125], [Vector3(0.29, 2.31, 0.62), 0.21, 0.125], [Vector3(-0.014, 2.05, 0.85), 0.17, 0.25], [Vector3(-0.014, 1.63, 0.72), 0.42, 0.12], [Vector3(-0.014, 2.79, 0.72), 0.10, 0.125], [Vector3(-0.014, 2.31, 0.45), 0.86, 0.20]]: var sp := cam.unproject_position(pv + cb * (r[0] - pv)) / ta; ra.append(Vector4(sp.x, sp.y, r[1] * u, r[2] * u))
			var pe := cam.unproject_position(Vector3(-0.014, 0.45, 0.25)) / ta; mm.set_shader_parameter("rasgo", ra); mm.set_shader_parameter("pecho", Vector4(pe.x, pe.y, 0.56 * u, smoothstep(0.5, 1.0, fase)))

func _skin(m: bool, anima := true, li := false) -> void:      # F8 o "skin plateado" / "skin mexicano" / "skin lineas"; se recuerda en voz/skin_2.txt
	var cambia := anima and m != mercurio
	mercurio = m; arte = 0 if m else 1; var v := float(m); var era := linea; linea = li; if not anima: lleno = 0.0 if li else 1.0
	for x in ([piel, capa.material_override if capa else null, camisa.material_override if camisa else null]): if x: x.set_shader_parameter("trazo", float(li))
	if cal and era != li: cal.aplica(cal.nivel)
	for mt in [piel, camisa.material_override, capa.material_override] + ojos: mt.set_shader_parameter("merc", v)
	_muda(0.0 if cambia else 1.0)
	if cambia: _cascabel()
	var f := FileAccess.open(cola.path_join("../skin_2.txt"), FileAccess.WRITE); if f: f.store_string("lineas" if li else "mercurio" if m else "mexico")
	if platica: dmeta = 8.0; meta_sub = 0.42 if m else 0.50      # se aleja un poco para que se vea el calendario del cuerpo
	onda = 0.0; pide_som = true

func _pinta(_k: int) -> void:      # 0 sin pintura, 1 marca roja, 2 Jadetron completo
	var k := 2; pinta = k; _cambia_cara(k == 2); var v := float(k == 2); ojos[0].set_shader_parameter("vis", v); piel.set_shader_parameter("rasura", Vector4.ONE); piel.set_shader_parameter("vis", v); (camisa.material_override as ShaderMaterial).set_shader_parameter("vis", v)
	if luces.size() > 2:      # luz de pelicula: principal mas contrastada y contraluz azulado
		luces[0].light_energy = 1.12 if k == 2 else 1.30; luces[1].light_energy = 0.16 if k == 2 else 0.36; luces[2].light_energy = 3.4 if k == 2 else 1.1; luces[2].light_color = Color(0.62, 0.84, 1.0) if k == 2 else Color(1, 0.99, 0.97); luces[2].light_specular = 0.5 if k == 2 else 0.16; amb.ambient_light_energy = 0.24 if k == 2 else 0.36
	mallas["pest"].visible = k != 2
	pide_som = true

func _angulos() -> Vector3:      # postura + enfasis + asentir + echarse atras al respirar + temblorcito que nunca se repite
	var am := clampf(giro.length() * 12.0, 0.0, 1.0); var si := sin(t_si * 8.4) * 0.042 * si_f * exp(-t_si * 1.3) * (1.0 - smoothstep(1.1, 1.5, t_si)); var t := t_ani
	var pl := (0.55 if pinta == 2 else 0.85) if platica else 1.0      # platicando contigo mueve un poco menos la cabeza
	return giro * Vector3(pl, pl, 1.0) + Vector3(cab_s.y, cab_s.x, 0.0) + Vector3((golpe_s * 0.060 + si - inh * 0.075) * lerpf(1.0, pl, 0.6) + ruido.get_noise_1d(t) * 0.028 * am, ruido.get_noise_1d(t + 300.0) * 0.036 * am, ruido.get_noise_1d(t + 700.0) * 0.024 * am)

func _cabeza() -> Basis: return Basis.from_euler(_angulos())

func _boca() -> void:
	var b := _cabeza(); var ms := bocas + ojos + [piel, pest]; pide_som = true
	for m in ms: m.set_shader_parameter("boca", boca); m.set_shader_parameter("gesto", gesto); m.set_shader_parameter("ladeo", ladeo); m.set_shader_parameter("cabz", b)

# platica: ventana chica que habla con la voz que genera voz/voz.py; la boca sigue el sonido de verdad
var platica := false; var suena := false; var cola := ""; var bocina := AudioStreamPlayer.new(); var pista := PackedFloat32Array(); var golpes := []; var i_golpe := 0; var t_sig := 0.0; var t_mira := 0.0; var fin_f := true; var dichas := 0

func _platica(a: String) -> void:
	platica = true; cola = ProjectSettings.globalize_path("res://").path_join("../voz/cola").simplify_path(); add_child(bocina)
	var w := get_window(); w.title = "Claude"; w.min_size = Vector2i(427, 240); _tamano(not a.ends_with("chica"))
	gx = 0.0; gy = 0.02; dist = 8.0; dmeta = 8.0; sub = 0.42; meta_sub = 0.42; hablando = true; bocina.pitch_scale = 0.95      # un poco mas grave
	_pinta(2); var sg := FileAccess.get_file_as_string(cola.path_join("../skin_2.txt")).strip_edges(); _skin(sg == "mercurio", false, sg == "lineas"); get_viewport().msaa_3d = Viewport.MSAA_2X; get_viewport().positional_shadow_atlas_size = 4096; amb.ssao_enabled = false; t_somb = 0.066      # para que vaya fluido a 1080
	var cl := CanvasLayer.new(); add_child(cl); foco = Label.new(); foco.position = Vector2(28, 1020); foco.add_theme_font_size_override("font_size", 28); foco.modulate = Color(1, 1, 1, 0.5); foco.add_theme_color_override("font_color", Color("f2d9a0")); cl.add_child(foco)
	amb.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL      # el cielo de reflejos por partes: rehacerlo entero en cada cuadro era mas de la mitad del trabajo
	holo = load("res://holograma.gd").new(); add_child(holo); holo.armar(self)
	oreja = load("res://oido.gd").new(); add_child(oreja); oreja.armar(self)
	if not falsa: descanso = load("res://descanso.gd").new(); add_child(descanso); descanso.armar(self)
	falsa = a.begins_with("--platica-prueba") or a == "--platica-mide" or a.begins_with("--platica-foto") or a.begins_with("--platica-cine"); _camara_ojo(true); cal = load("res://calidad.gd").new(); add_child(cal); cal.armar(self)
	var voz := cola.get_base_dir(); OS.create_process(voz.path_join("venv/Scripts/pythonw.exe"), [voz.path_join("voz.py"), str(OS.get_process_id())] + (["" + a.get_slice("=", 2)] if a.count("=") > 1 else []))
	if a == "--platica-mide": _mide_platica()
	if a.begins_with("--platica-cine="):      # revisa que el corte llegue al terminar cada frase
		var t0 := Time.get_ticks_msec(); var hab := false; var cor := false; var pone := false
		while Time.get_ticks_msec() - t0 < 50000:
			await get_tree().process_frame; var t := (Time.get_ticks_msec() - t0) / 1000.0
			if suena != hab: hab = suena; print("cine %5.1f " % t, "habla: " + holo.lineas[-1][1].left(50) if hab else "termina, fin de frase %s" % fin_f)
			if (escena >= 0.0) != cor: cor = escena >= 0.0; print("cine %5.1f " % t, "   CORTE" if cor else "   de regreso al frente")
			if t > 15.0 and not pone:
				pone = true; var fd := FileAccess.open(cola.path_join("di_prueba.txt"), FileAccess.WRITE); fd.store_string("Primero reviso los archivos del proyecto con calma. Después comparo cada imagen con la anterior para ver si algo cambió. Luego mido la velocidad en las dos tarjetas de video. También pruebo los atajos del teclado uno por uno. Al final guardo una copia de respaldo de todo. Y con eso queda listo para usarse."); fd.close()
		get_tree().quit(); return
	if a.begins_with("--platica-foto="):      # foto fija para comparar cambios
		await get_tree().create_timer(2.0).timeout; set_process(false); cal.aplica(3); boca = Vector3.ZERO; gesto = Vector3.ZERO; ladeo = 0.0; giro = Vector3.ZERO; cab_s = Vector2.ZERO; golpe_s = 0.0; inh = 0.0; si_f = 0.0; ruido.seed = 1; t_ani = 0.0; parp = 9.0; lado_h = 0.0; cam.v_offset = 0.0; cam.h_offset = 0.0; sub = 0.42; gy = 0.02; mir = Vector2.ZERO
		piel.set_shader_parameter("parpado", 0.0); for m in [piel, camisa.material_override, capa.material_override] + ojos: m.set_shader_parameter("energia", 0.0); m.set_shader_parameter("onda", 9.0); m.set_shader_parameter("fase", 0.0); m.set_shader_parameter("aire", 0.35)
		var kk := 0
		for g in [0.0, 0.9, -1.4]: gx = g; dist = dmeta if arte == 1 else 7.0; sub = meta_sub if arte == 1 else 0.42; _boca(); _camara(); _ojos(); tic = 1 - tic; await get_tree().create_timer(0.7).timeout; get_viewport().get_texture().get_image().save_png(a.get_slice("=", 1) + "/f%d.png" % kk); kk += 1
		get_tree().quit()
	if a.begins_with("--platica-prueba="): _prueba_platica(a.get_slice("=", 1))

var grande := true; var t_somb := 0.05; var luz_c := 99.0; var cal
func _tamano(g: bool, ventana := true) -> void:      # F: pantalla completa o ventanita 480p siempre visible
	grande = g; var w := get_window()
	var es: float = cal.escala() if cal else 0.77; var tope: int = cal.cuadros() if cal else 60
	if ventana and g: w.always_on_top = false; w.mode = Window.MODE_FULLSCREEN
	if g: get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if es > 0.45 else Viewport.SCALING_3D_MODE_BILINEAR; get_viewport().fsr_sharpness = 0.25; get_viewport().scaling_3d_scale = es; Engine.max_fps = tope
	else:
		if ventana: w.mode = Window.MODE_WINDOWED; w.always_on_top = true; w.size = Vector2i(854, 480); var u := DisplayServer.screen_get_usable_rect(w.current_screen); w.position = u.end - Vector2i(854 + 24, 480 + 24)
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; get_viewport().scaling_3d_scale = es * 1.69; Engine.max_fps = tope

func _calla() -> void:
	bocina.stop(); suena = false; boca_m = Vector3.ZERO; t_inh = 0.0
	for f in DirAccess.get_files_at(cola): if f.ends_with(".json") or f.ends_with(".wav"): DirAccess.remove_absolute(cola.path_join(f))

func _sigue_audio() -> void:
	if FileAccess.file_exists(cola.path_join("calla")): DirAccess.remove_absolute(cola.path_join("calla")); _calla()      # escribiste algo nuevo: deja de hablar y escucha
	if suena:
		if not bocina.playing:
			if bocina.stream_paused: boca_m = Vector3.ZERO; return
			suena = false; boca_m = Vector3.ZERO; dichas += 1; t_mira = randf_range(1.5, 3.0); t_sig = randf_range(0.08, 0.22)
			if (fin_f and t_cine > 3.0) or (t_msj > 8.0 and t_cine > 8.0): pide_c = true      # termino la frase: cambio de camara
			if fin_f: t_sig = 0.35; t_si = 0.0; si_f = 1.0
			elif aire < 0.45: t_inh = randf_range(0.38, 0.55); hondo = randf_range(0.8, 0.95); t_sig = t_inh * 0.9      # toma aire antes de seguir
			return
		var t := bocina.get_playback_position() + (AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()) * bocina.pitch_scale + 0.035; var k := clampi(int(t * 60.0), 0, pista.size() / 3 - 1) * 3
		boca_m = Vector3(pista[k], pista[k + 1], pista[k + 2]) if not bocina.stream_paused else Vector3.ZERO
		while i_golpe < golpes.size() and t >= float(golpes[i_golpe]): golpe = randf_range(0.55, 1.05); i_golpe += 1
		return
	t_sig -= get_process_delta_time(); boca_m = Vector3.ZERO
	if t_sig > 0.0: return
	var l := Array(DirAccess.get_files_at(cola)).filter(func(f: String) -> bool: return f.ends_with(".json")); t_sig = 0.06
	if l.is_empty():
		t_mira -= 0.06
		if t_mira <= 0.0: t_mira = randf_range(3.0, 6.5); gesto_b = Vector3(randf_range(0.05, 0.25), 0.0, randf_range(0.25, 0.50)); _angulo(0.55)      # escuchando: sonrisa ligera
		t_giro = 9.0; return
	l.sort(); var b := cola.path_join(l[0].get_basename()); var j = JSON.parse_string(FileAccess.get_file_as_string(b + ".json")); var datos := FileAccess.get_file_as_bytes(b + ".wav"); DirAccess.remove_absolute(b + ".json"); DirAccess.remove_absolute(b + ".wav")
	if j == null or datos.size() < 100: return
	pista = PackedFloat32Array(j.boca); golpes = j.golpes; i_golpe = 0; if fin_f: t_msj = 0.0
	fin_f = j.fin; bocina.stream = AudioStreamWAV.load_from_buffer(datos); bocina.play(); suena = true; holo.entra("dice", str(j.get("texto", "")), bocina.stream.get_length() / bocina.pitch_scale); _frase(); t_giro = randf_range(0.8, 2.0)
	if j.alegre: gesto_b = Vector3(0.45, 0.0, 1.0)
	if j.pregunta: gesto_b.x = 0.7; giro_m.z = 0.09 * (1.0 if randf() < 0.5 else -1.0)

func _mide_platica() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; await get_tree().create_timer(3.0).timeout; var v := get_viewport()
	var L: Array = []; for i in 5: L.append([cal.NOM[i], func() -> void: cal.elige(i + 1, false); Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)])
	if OS.get_environment("JADETRON_BAJA") != "":      # revisa el menu y que en automatica baje sola
		var car := OS.get_environment("JADETRON_BAJA"); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED); holo.orden("si monitor "); cal.elige(0, false); cal.aplica(3)
		var te := func(k: int) -> void: var ev := InputEventKey.new(); ev.keycode = k; ev.pressed = true; Input.parse_input_event(ev)
		for k in 9:
			await get_tree().create_timer(4.0).timeout; print("t ", (k + 1) * 4, " ", cal.NOM[cal.nivel], " fps ", Engine.get_frames_per_second())
			if k == 7: te.call(KEY_F4); await get_tree().create_timer(0.6).timeout; get_viewport().get_texture().get_image().save_png(car + "/menu.png"); te.call(KEY_5); await get_tree().create_timer(0.3).timeout; print("tecla 5 -> ", cal.NOM[cal.nivel], " auto ", cal.auto); te.call(KEY_2); te.call(KEY_ESCAPE); await get_tree().create_timer(0.3).timeout; print("tecla 2 -> ", cal.NOM[cal.nivel], " menu ", cal.caja.visible); holo.orden("si calidad baja"); print("orden -> ", cal.NOM[cal.nivel]); te.call(KEY_F11)
		get_viewport().get_texture().get_image().save_png(car + "/chica.png"); print("ventanita escala ", get_viewport().scaling_3d_scale, " ", get_window().size); get_tree().quit(); return
	print("automatica elige: ", cal.NOM[cal._de_fabrica()])
	for k in L:
		k[1].call(); await get_tree().create_timer(0.7).timeout
		var t0 := Time.get_ticks_usec(); var n := 0
		while Time.get_ticks_usec() - t0 < 1500000: await get_tree().process_frame; n += 1
		print("mide ", k[0], ": ", snappedf((Time.get_ticks_usec() - t0) / 1000.0 / n, 0.1), " ms"); if OS.get_environment("JADETRON_FOTOS") != "": get_viewport().get_texture().get_image().save_png(OS.get_environment("JADETRON_FOTOS").path_join("cal_%s.png" % k[0].left(3).replace("í", "i")))
	get_tree().quit()

func _prueba_platica(car: String) -> void:
	var t0 := Time.get_ticks_msec(); while not suena and Time.get_ticks_msec() - t0 < 20000: await get_tree().process_frame
	print("empezo a hablar a los ms ", Time.get_ticks_msec() - t0, " ventana ", get_window().size); var n := 0; var k := 0; var de := 0.0; var iz := 0.0; var sx := 0.0; var sy := 0.0; var sxy := 0.0; var sxx := 0.0; var syy := 0.0; var peor := 0; var t1 := Time.get_ticks_usec(); var ini := t1
	var fl := FileAccess.open(cola.path_join("pantalla.log"), FileAccess.WRITE)
	if fl: fl.seek_end(); fl.store_string('{"tipo":"tu","texto":"que de la gema proyecte una terminal"}\n{"tipo":"hace","texto":"Edita holograma.gd"}\n'); fl.close()
	if car.ends_with("tec"):      # teclea como una persona: Espacio, texto con espacios y acento, Enter
		var te := func(k: int, u: int) -> void:
			for ap in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.unicode = u if ap else 0; e.pressed = ap; Input.parse_input_event(e)
		await get_tree().create_timer(2.0).timeout; te.call(KEY_SPACE, 32); await get_tree().process_frame; await get_tree().process_frame
		for l in "di hola en japonés": te.call(KEY_SPACE if l == " " else KEY_A, l.unicode_at(0)); await get_tree().process_frame
		print("tecleado: [", holo.campo.text, "] escribe ", holo.escribe); for i in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(car + "/t.png"); te.call(KEY_ENTER, 0)
	if car.ends_with("atajo"):
		var tc := func(k: int, u := 0, ct := true) -> void:
			for ap in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.unicode = u if ap else 0; e.ctrl_pressed = ct; e.pressed = ap; Input.parse_input_event(e)
		var di := func(q: String) -> void: await get_tree().create_timer(1.2).timeout; print("atajo ", q, ": ", holo.modo, " prendido ", holo.prendido, " escribe ", holo.escribe, " texto [", holo.campo.text, "]")
		await get_tree().create_timer(2.0).timeout; await di.call("inicio")
		tc.call(KEY_M); await di.call("ctrl M"); tc.call(KEY_M); await di.call("ctrl M otra vez"); tc.call(KEY_M); await di.call("monitor"); tc.call(KEY_ENTER); await di.call("ctrl enter"); tc.call(KEY_M); await di.call("monitor"); tc.call(KEY_Q, 113, false); await di.call("q"); print("al centro ", snappedf(lado_h, 0.01)); tc.call(KEY_SPACE); await di.call("ctrl espacio"); tc.call(KEY_SPACE, 32, false); await get_tree().create_timer(0.3).timeout
		for l in "my": tc.call(l.to_upper().unicode_at(0), l.unicode_at(0), false); await get_tree().process_frame
		await di.call("espacio y letras m y"); tc.call(KEY_Y); await di.call("ctrl Y")
		for l in "big buck bunny": tc.call(KEY_A, l.unicode_at(0), false); await get_tree().process_frame
		await di.call("nombre"); tc.call(KEY_ENTER, 0, false); await get_tree().create_timer(4.0).timeout; print("atajo resultados ", holo.lista, " ", holo.txt.get_parsed_text()); get_viewport().get_texture().get_image().save_png(car + "/l.png"); tc.call(KEY_2, 50, false); await get_tree().create_timer(5.0).timeout; await di.call("video"); get_viewport().get_texture().get_image().save_png(car + "/w.png"); print("imagenes ", holo.cuadros); tc.call(KEY_Y); await di.call("ctrl Y apaga")
	if car.ends_with("der"):
		await get_tree().create_timer(2.0).timeout
		for gq in ["monitor", "terminal", "youtube", "ilustra"]:
			if gq in ["youtube", "ilustra"]: var tk := InputEventKey.new(); tk.keycode = KEY_Y if gq == "youtube" else KEY_I; tk.ctrl_pressed = true; tk.pressed = true; Input.parse_input_event(tk)
			else: holo.orden("si " + gq + " ")
			await get_tree().create_timer(1.5).timeout; var es1 := "%s %s escribe %s" % [holo.modo, holo.prendido, holo.escribe]
			for ap in [true, false]: var cl := InputEventMouseButton.new(); cl.button_index = MOUSE_BUTTON_RIGHT; cl.pressed = ap; cl.position = Vector2(700, 500); Input.parse_input_event(cl)
			await get_tree().create_timer(0.7).timeout; print("DER ", es1, " -> abierta ", holo.prendido, " escribe ", holo.escribe, " conexion ", holo.con != null)
		get_tree().quit(); return
	if car.ends_with("son"):
		await get_tree().create_timer(2.0).timeout; holo.orden("si youtube rock instrumental sin copyright")
		for i in 12: if holo.cuadros == 0: await get_tree().create_timer(1.0).timeout
		await get_tree().create_timer(3.0).timeout; var xs := []; var ys := []; var lo := 9.0; var hi := -1.0; var g0: int = holo.golpes; var ti := Time.get_ticks_msec()
		while Time.get_ticks_msec() - ti < 14000:
			await get_tree().process_frame
			if suena: continue
			xs.append(holo.ritmo); ys.append(energia)
			if energia < lo - 0.03: lo = energia; get_viewport().get_texture().get_image().save_png(car + "/bajo.png")
			if energia > hi + 0.05: hi = energia; get_viewport().get_texture().get_image().save_png(car + "/alto.png")
		var pmx := 0.0; var pmy := 0.0; for i in xs.size(): pmx += xs[i] / xs.size(); pmy += ys[i] / xs.size()
		var cxy := 0.0; var cxx := 0.0; var cyy := 0.0; for i in xs.size(): cxy += (xs[i] - pmx) * (ys[i] - pmy); cxx += pow(xs[i] - pmx, 2); cyy += pow(ys[i] - pmy, 2)
		print("SONIDO energia de %.2f a %.2f  sigue al sonido %.2f  golpes %d en 14 s  muestras %d" % [lo, hi, cxy / sqrt(maxf(cxx * cyy, 1e-9)), holo.golpes - g0, xs.size()]); holo.orden("no youtube "); await get_tree().create_timer(1.0).timeout; print("SONIDO al quitar: modo ", holo.modo, " ritmo ", holo.ritmo); get_tree().quit(); return
	if car.ends_with("ilu"):
		await get_tree().create_timer(2.0).timeout; holo.orden("si ilustra explícame cómo se forma un eclipse de sol")
		for i in 46:
			await get_tree().create_timer(1.0).timeout
			if i % 5 == 4: get_viewport().get_texture().get_image().save_png(car + "/i%02d.png" % i); print("ilustra ", i, " hay ", holo.hay, " ", holo.pie.text)
		get_tree().quit(); return
	if car.ends_with("wid"):
		var fo := func(n: String) -> void: print("widget ", n, " modo ", holo.modo, " imagenes ", holo.cuadros, " hay ", holo.hay, " | ", holo.titulo.text); get_viewport().get_texture().get_image().save_png(car + "/" + n + ".png")
		await get_tree().create_timer(2.0).timeout; holo.orden("si widget timer de 10 minutos"); await get_tree().create_timer(7.0).timeout; fo.call("w1")
		for i in 40: if not holo.hay: await get_tree().create_timer(1.0).timeout
		await get_tree().create_timer(2.0).timeout; fo.call("w2"); holo._widget("agrega abajo un reloj con la hora"); await get_tree().create_timer(3.0).timeout
		for i in 45: if not holo.hay: await get_tree().create_timer(1.0).timeout
		await get_tree().create_timer(2.0).timeout; fo.call("w3"); print("tiempo ", Time.get_ticks_msec()); get_tree().quit(); return
	if car.ends_with("mon"): holo.orden("si monitor ")
	if car.ends_with("yt"): holo.orden("si youtube big buck bunny blender")
	while Time.get_ticks_msec() - t0 < 24000:
		await RenderingServer.frame_post_draw; var t2 := Time.get_ticks_usec(); if n % 40 != 1: peor = maxi(peor, t2 - t1)
		t1 = t2; n += 1
		var o0: Dictionary = info.ojos_datos[0]; var bz := _cabeza(); var ge := bz * _mira_a(0, bz) * Vector3(o0.e[0], o0.e[1], o0.e[2]); var pv := Vector3(-0.011, 1.38, -0.32); var ce := pv + bz * (Vector3(o0.c[0], o0.c[1], o0.c[2]) - pv); if busca == Vector2.ZERO: de = maxf(de, ge.angle_to(cam.get_camera_transform().origin - ce)); iz = maxf(iz, absf(gx))
		if suena: var x := boca_m.length(); var y := boca.length(); sx += x; sy += y; sxy += x * y; sxx += x * x; syy += y * y; k += 1
		if n % 40 == 0 and n <= 320: get_viewport().get_texture().get_image().save_png("%s/v%d.png" % [car, n / 40 - 1])
	print("cuadros de video ", holo.cuadros); print("cuadros por segundo ", n * 1e6 / (t1 - ini), " peor cuadro ms ", peor / 1000.0, " frases dichas ", dichas, " te sigue: ", ves or t_ves < 0.5, " giro ", rad_to_deg(cab_s.x), " punto de vista hasta ", rad_to_deg(iz), " grados; la pupila falla cuando mucho ", rad_to_deg(de), " grados;", " centro ", base_x, " estado ", foco.text, " boca sigue al sonido: ", (k * sxy - sx * sy) / sqrt(maxf((k * sxx - sx * sx) * (k * syy - sy * sy), 1e-9))); get_tree().quit()

var camisa: MeshInstance3D; var con_camisa := true

func _camiseta() -> void:
	var f := FileAccess.open("res://camiseta.bin", FileAccess.READ); var nv := f.get_32(); var ni := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); camisa = MeshInstance3D.new(); camisa.mesh = am; var m := ShaderMaterial.new(); m.shader = load("res://tela.gdshader"); camisa.material_override = m; add_child(camisa)

func _aplicar() -> void:
	piel.set_shader_parameter("q_normal", float(q[0])); piel.set_shader_parameter("q_rug", float(q[1])); piel.set_shader_parameter("q_ao", float(q[2])); amb.ssao_enabled = q[2]
	for l in luces: l.light_size = l.get_meta("t") if q[3] else 0.0
	piel.set_shader_parameter("q_sss", float(q[4])); piso.set_shader_parameter("fuerza", float(q[5])); espejo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if q[5] else SubViewport.UPDATE_DISABLED
	luces[2].visible = q[6]; cam.attributes.dof_blur_far_enabled = q[7]; cam.attributes.dof_blur_near_enabled = q[7]; amb.glow_enabled = q[8]
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC if q[9] else Environment.TONE_MAPPER_LINEAR; amb.tonemap_white = 6.0; amb.tonemap_exposure = 1.0 if q[9] else 0.8

func _unhandled_input(e: InputEvent) -> void:
	if holo and holo.escribe and e is InputEventKey: return
	if e is InputEventKey:      # + acerca, - aleja; apretada sigue
		var s := 1 if e.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD] or e.unicode == 43 else (-1 if e.keycode in [KEY_MINUS, KEY_KP_SUBTRACT] or e.unicode == 45 else 0)
		if s != 0:
			if e.pressed and not e.echo: _zoom(0.92 if s > 0 else 1.087)
			tecla_z = s if e.pressed else 0; return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:      # como en Photoshop: Ctrl+Alt y arrastrar con clic izquierdo
		if e.pressed and e.ctrl_pressed and e.alt_pressed: zoom_m = true; return
		if not e.pressed and zoom_m: zoom_m = false; return
	if platica:      # puras teclas F, para que ninguna letra cambie algo al escribir; Esc cierra
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode == KEY_F6: _calla(); return
			if e.keycode == KEY_F3:      # siguiente voz
				_calla(); var rv := cola.path_join("../voz.txt"); var nv := int(FileAccess.get_file_as_string(rv)) if FileAccess.file_exists(rv) else 0; var fv := FileAccess.open(rv, FileAccess.WRITE); if fv: fv.store_string(str((nv + 1) % 3))
				return
			if e.keycode == KEY_F5: base_x = ult_x; base_yy = ult_y; return      # F5: aqui estoy de frente
			if e.keycode == KEY_F11: _tamano(not grande); return
			if e.keycode == KEY_F7: pide_c = true; return
			if e.keycode == KEY_F8: _skin(not mercurio and not linea, true, mercurio); return      # mexicano, plateado, lineas
			if e.keycode == KEY_F2: _camara_ojo(not srv.is_listening()); return
			if e.keycode != KEY_ESCAPE: return
	if zoom_m and e is InputEventMouseMotion: _zoom(exp(-(e.relative.x - e.relative.y) * 0.006)); return
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT: vx = -e.relative.x * 0.0068; vy = e.relative.y * 0.0062; gx += vx; gy = clampf(gy + vy, GMIN, GMAX); quieto = 0.0
		elif e.button_mask & MOUSE_BUTTON_MASK_MIDDLE: meta_sub = clampf(meta_sub + e.relative.y * dist * 0.0004, -1.6, 0.9); sub = meta_sub
		elif e.button_mask & MOUSE_BUTTON_MASK_RIGHT: luz += e.relative.x * 0.006; quieto = 0.0
	elif e is InputEventMouseButton and e.pressed:
		quieto = 0.0
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom(0.90)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom(1.11)
		elif e.button_index == MOUSE_BUTTON_LEFT and e.double_click: gx = 0.0; gy = 0.03; meta_sub = 0.46 if platica else 0.0; dmeta = 8.0 if platica else 9.3; vx = 0.0; vy = 0.0; luz = 0.0
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE: get_tree().quit()

func _zoom(f: float) -> void:
	dmeta = clampf(dmeta * f, 1.9, 14.0)
	if f > 1.0: meta_sub = sub * 0.75

var tic := 0; var t_som := 0.0; var pide_som := false; var fino := false; var t_fino := 0.0; var pelicula: ColorRect; var zoom_m := false; var tecla_z := 0; const GMIN := -1.30; const GMAX := 1.42; var suelo: MeshInstance3D; var base_y := -1.0; var farol := OmniLight3D.new(); var meta_sub := 0.0

func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT: tecla_z = 0; zoom_m = false

func _process(d: float) -> void:
	var z := tecla_z
	if z != 0: _zoom(exp(-z * d * 1.3))
	sub = lerpf(sub, meta_sub, 1.0 - exp(-d * 8.0))
	quieto += d; t_som -= d
	var mueve: bool = absf(vx) + absf(vy) > 0.0002 or absf(dist - dmeta) > 0.004 or absf(sub - meta_sub) > 0.004 or hablando or vivo or Input.get_mouse_button_mask() != 0
	t_fino = 0.0 if mueve else t_fino + d
	if not platica and fino != (t_fino > 0.5): fino = not fino; get_viewport().scaling_3d_scale = 1.4 if fino else 1.0      # quieto: mas resolucion
	if pide_som and t_som <= 0.0: tic = 1 - tic; pide_som = false; t_som = t_somb if vivo else 0.18      # la sombra del pelo se vuelve a calcular solo si cambio
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): gx += vx * d * 60.0; gy = clampf(gy + vy * d * 60.0, GMIN, GMAX); vx *= exp(-d * 4.0); vy *= exp(-d * 6.0)
	dist = lerpf(dist, dmeta, 1.0 - exp(-d * 8.0)); if platica: _te_sigue(d); _poder(d)
	else: _camara()
	if muda < 1.0: _muda(minf(muda + d / 2.2, 1.0))
	_habla(d); _vida(d)

func _vida(d: float) -> void:      # mirada siempre al frente, con temblorcito natural, y parpadea
	t_sac -= d; t_parp -= d; parp += d
	if t_sac <= 0.0: t_sac = randf_range(0.5, 2.4); sac = Vector2(randfn(0.0, 0.018), randfn(0.0, 0.010))
	if t_parp <= 0.0: t_parp = 0.32 if randf() < 0.15 else randf_range(2.2, 5.5); parp = 0.0
	mir = mir.lerp(sac * 0.5, 1.0 - exp(-d * 16.0)); var p := smoothstep(0.0, 0.075, parp) * (1.0 - smoothstep(0.11, 0.27, parp))
	p -= ((0.07 if pinta != 2 else -0.11) + clampf((_angulos().x + 0.06) * 1.1, 0.0, 0.14) if platica else clampf(_angulos().x * 1.3, 0.0, 0.18)) * (1.0 - p)      # si agacha la cara y sigue mirando al frente, el parpado sube
	piel.set_shader_parameter("parpado", p); pest.set_shader_parameter("parpado", p); _ojos()

func _mira_a(k: int, b: Basis) -> Basis:      # giro exacto de cada ojo para que la pupila apunte a quien ve la pantalla
	var o: Dictionary = info.ojos_datos[k]; var c := Vector3(o.c[0], o.c[1], o.c[2]); var e := Vector3(o.e[0], o.e[1], o.e[2]).normalized(); var piv := Vector3(-0.011, 1.38, -0.32); var w := piv + b * (c - piv); var u := cam.get_camera_transform().origin - w; var der := cam.global_basis.x; var arr := cam.global_basis.y
	u += (der * tan(desvio.x + mir.x * 0.35) - arr * tan(desvio.y + mir.y * 0.35)) * u.length(); var l := (b.inverse() * u).normalized(); var an := e.angle_to(l); if k == 0: error_mira = maxf(an - 0.60, 0.0)
	return Basis(Quaternion(Basis.IDENTITY)) if an < 0.0001 else Basis(e.cross(l).normalized(), minf(an, 0.60))

func _ojos() -> void:
	if platica:
		var b := _cabeza(); var g0 := _mira_a(0, b); var g1 := _mira_a(1, b)
		for m in ojos: m.set_shader_parameter("g0", g0); m.set_shader_parameter("g1", g1); m.set_shader_parameter("giro", luz)
		return
	var an := _angulos()
	for m in ojos:
		for k in 2: m.set_shader_parameter("g%d" % k, Basis(Vector3.UP, mir.x - an.y * 0.92 + (-0.012 if k == 0 else 0.012)) * Basis(Vector3.RIGHT, -mir.y + 0.075 - an.x * 0.92))
		m.set_shader_parameter("giro", luz)

func _camara() -> void:
	var y := lerpf(2.12, centro, smoothstep(3.0, 7.5, dist)) + sub; var m := Vector3(0, y, 0.1); var o := Vector3(sin(gx) * cos(gy), sin(gy), cos(gx) * cos(gy)) * (dist + atras); var p := m + o; suelo.visible = p.y > 0.05 and not con_camisa
	var ab := 1.0 - smoothstep(-0.42, -0.14, gy); base_y = lerpf(-1.0, 0.74, ab) if ab > 0.0 else -1.0; piel.set_shader_parameter("base_y", base_y); camisa.visible = con_camisa and ab < 0.98; piel.set_shader_parameter("camisa", 1.0 if camisa.visible else 0.0); camisa.material_override.set_shader_parameter("base_y", base_y); farol.light_energy = 0.42 * ab; farol.position = p + Vector3(0, 0.6, 0)
	cam.look_at_from_position(p, m); eje.rotation.y = luz + tic * 0.00002; if luz != luz_c: luz_c = luz; cielo.set_shader_parameter("giro", luz)
	espejo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if suelo.visible and q[5] else SubViewport.UPDATE_DISABLED      # sin piso a la vista no hay reflejo que calcular
	var a: CameraAttributesPractical = cam.attributes; a.dof_blur_near_enabled = q[7] and atras < 0.05; var foco := dist + atras - 0.95 * cos(gx) * maxf(cos(gx), 0.0) - 0.6 * absf(sin(gx)) ; a.dof_blur_far_distance = foco + 0.35; a.dof_blur_far_transition = 1.5; a.dof_blur_near_distance = maxf(foco - 0.35, 0.1); a.dof_blur_near_transition = 1.4; a.dof_blur_amount = 0.085
	var t := get_viewport().get_visible_rect().size; espejo.size = Vector2i(t * 0.75) if t.x > 0 else Vector2i(960, 540)
	# camara reflejada en el plano del piso (imagen de cabeza: se corrige volteando la vista)
	var py := -0.02; var b := cam.global_transform; var pr := Vector3(b.origin.x, 2.0 * py - b.origin.y, b.origin.z); var fr := -b.basis.z; fr.y = -fr.y; var ur := b.basis.y; ur.y = -ur.y
	cam2.global_transform = Transform3D(Basis.looking_at(fr, -ur), pr)

