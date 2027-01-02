// piel de piedra: mascara marfil, mosaico de turquesa, juntas finas y gema solar en la frente. vis 0 a 1
uniform float vis = 0.0; uniform float energia = 0.0; uniform float onda = 9.0; uniform float oye = 0.0; uniform float presion = 0.0; uniform float fase = 0.0; uniform float trazo = 0.0;
float v_tri(float x, float c, float w) { return max(1.0 - abs(x - c) / w, 0.0); }
float v_placa(vec3 p) {      // menor que 0: placa verde; mayor: rojo
	float ax = abs(p.x + 0.014); float zb = mix(0.02, 0.20, smoothstep(1.25, 1.9, p.y)) + 0.10 * smoothstep(2.35, 2.75, p.y) + 0.17 * v_tri(p.y, 2.02, 0.20) - 0.10 * v_tri(p.y, 2.36, 0.16);
	float d = p.z - zb; float tira = 0.10 + 0.13 * smoothstep(2.85, 3.35, p.y); d = min(d, max(2.88 + 0.55 * max(0.30 - ax, 0.0) - p.y, tira - ax)); if (p.y > 2.3) { d = max(d, (tira - ax) * 0.9); }
	return min(d, max(p.y - 1.24, p.z - 0.42)); }
float v_lin(float d, float w) { float f = fwidth(d); f = min(f, 0.05); return (1.0 - smoothstep(w, w + f + 0.003, abs(d))) * clamp(w * 2.0 / max(f, 0.0001), 0.25, 1.0); }
const float arte = 1.0;      // skin de Mexico (guerrero azteca en la cara, calendario azteca en el cuerpo)
vec4 v_gema(vec3 p) { vec2 q = (p.xy - vec2(-0.014, 2.79)) / vec2(0.062, 0.088);float r = length(q); float s = step(0.3, p.z); float f = fwidth(r); return vec4((1.0 - smoothstep(1.0 - f, 1.0 + f, r)) * s, (1.0 - smoothstep(1.36 - f, 1.36 + f, r)) * s, r, 0.0); }
float v_corre(vec3 p) {      // brillo que recorre las lineas: ola desde la gema y chispas que caminan solas
	float r = length(p - vec3(-0.014, 2.79, 0.75)); float o = exp(-pow((r - onda * 1.25) / 0.16, 2.0)) * smoothstep(2.4, 1.6, onda); float c = pow(0.5 + 0.5 * sin(r * 9.0 - TIME * 3.2 + mr(p * 3.0) * 5.0), 10.0); return o * 1.6 + c * (0.12 + 0.75 * energia); }
uniform float merc = 0.0;      // skin de mercurio: metal liquido, con los mismos poderes
uniform float muda = 1.0;      // cambio de skin por escamas que se levantan y voltean: a plateado suben, a mexicano bajan. 0 empieza, 1 termino
vec4 v_muda(vec3 p) {      // x: skin de este punto, y: escama volteandose, z: hueco entre escamas, w: altura de la escama levantada
	if (muda >= 1.0) { return vec4(merc, 0.0, 0.0, 0.0); }
	vec2 u = vec2(p.x + p.z * 0.6, p.y) * 15.0; vec2 r = vec2(1.0, 1.732); vec2 a = mod(u, r) - r * 0.5; vec2 b = mod(u - r * 0.5, r) - r * 0.5; vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 c = (u - g) / 15.0;
	float dir = merc > 0.5 ? 1.0 : -1.0; float paso = merc > 0.5 ? mix(-1.2, 4.6, muda) - c.y : c.y - mix(4.6, -3.2, muda);
	float t = clamp((paso - 0.6 * mr(vec3(c * 40.0, 1.0))) / 0.45, 0.0, 1.0); float f = abs(sin(t * TAU)) * (t < 0.5 ? 1.0 : 0.6);      // cada pieza a su tiempo: sube, baja (cambia), rebota y cierra
	vec2 q = abs(g); float he = max(dot(q, normalize(r)), q.x); float abre = clamp(0.5 + dir * g.y, 0.0, 1.0);      // 0 en la bisagra, 1 en la orilla libre
	float hu = f * max(smoothstep(0.38, 0.48, he), 0.8 * smoothstep(0.75, 0.95, abre));      // ranura alrededor y sombra en la boca que se abre
	float bis = (1.0 - smoothstep(0.04, 0.09, abs(abre - 0.13))) * step(q.x, 0.30) * step(0.025, abs(q.x - 0.10));      // el perno de la bisagra, en tres nudillos
	float alto = f * ((1.0 - smoothstep(0.42, 0.50, he)) * abre * 0.045 + bis * 0.012);      // placa plana que gira sobre su bisagra
	return vec4(t > 0.5 ? merc : 1.0 - merc, f, hu, alto); }
float v_alza(vec3 p) { if (muda >= 1.0) { return 0.0; } vec4 mu = v_muda(p); return mu.y * 0.022 + mu.w; }      // cuanto sale la malla (para vertex)
// pinta la escama mientras se voltea: azul profundo, con orillas encendidas
#define V_ESCAMAS(mu) if (mu.y > 0.001) { ALBEDO = mix(ALBEDO, vec3(0.015, 0.060, 0.220), mu.y) * (1.0 - 0.85 * mu.z); METALLIC = mix(METALLIC, 0.55, mu.y); ROUGHNESS = mix(ROUGHNESS, 0.30, mu.y); vec3 ex = dFdx(VERTEX); vec3 ey = dFdy(VERTEX); vec3 e1 = cross(ey, NORMAL); vec3 e2 = cross(NORMAL, ex); float ed = dot(ex, e1); NORMAL = normalize(abs(ed) * NORMAL - sign(ed) * (dFdx(mu.w) * e1 + dFdy(mu.w) * e2)); ALBEDO *= 1.0 + mu.w * 22.0; EMISSION += vec3(0.05, 0.25, 0.75) * mu.z * 0.6; }
float v_anillo(vec3 p) { float r = length(p - vec3(-0.014, 2.79, 0.75)); return exp(-pow((r - onda * 1.25) / 0.16, 2.0)) * smoothstep(2.4, 1.6, onda); }      // la onda de la gema
float v_ola(vec3 p) { return (mr(p * 3.0 + vec3(0.0, TIME * 0.35, 0.0)) * 0.7 + mr(p * 7.0 - vec3(TIME * 0.2, TIME * 0.5, 0.0)) * 0.3) * (0.8 + 0.5 * energia) + v_anillo(p) * 0.7; }      // altura del metal que fluye
float v_trama(vec2 f) { return fract(52.9829189 * fract(dot(floor(f), vec2(0.06711056, 0.00583715)))); }
float v_pecho(vec3 p) { vec2 q = (p.xy - vec2(-0.014, 0.45)) / vec2(0.95, 0.80); float r = dot(q, q); return p.z < -0.35 ? 0.0 : exp(-r * r); }      // zona del nucleo
bool v_fuera(vec3 p, vec2 f) {      // cambio de densidad: bandas que se vuelven transparentes de abajo hacia arriba
	if (fase < 0.01 || trazo > 0.5) { return false; } float b = 0.5 + 0.5 * sin(p.y * 26.0 - TIME * 7.0 + mr(p * 6.0) * 3.0); float ax = abs(p.x + 0.014); float q = exp(-pow(length(vec2(ax * 0.75, p.y - 1.60)) / 0.34, 6.0)) + exp(-pow(length(vec2(ax - 0.30, (p.y - 2.31) * 1.1)) / 0.26, 6.0)); if (p.z < 0.2) { q = 0.0; } return v_trama(f) < fase * mix(0.25, 0.80, b) * (1.0 - v_pecho(p)) * clamp(1.0 - q, 0.0, 1.0); }      // boca y ojos se quedan
float v_micro(vec3 p) {      // circuitos finisimos bajo la piel
	float ax = abs(p.x + 0.014); vec2 g = vec2(ax * 1.0 + p.z * 0.35, p.y + 0.10 * sin(ax * 7.0)) * 17.0; vec2 c = floor(g); float h = mz(vec3(c, 3.0)); vec2 f = fract(g) - 0.5; float d = h < 0.35 ? abs(f.x) : (h < 0.7 ? abs(f.y) : (h < 0.88 ? abs(length(f + 0.5) - 0.5) : abs(length(f) - 0.16))); float w = length(fwidth(g)); return (1.0 - smoothstep(0.03, 0.03 + w, d)) * (1.0 - smoothstep(0.25, 0.6, w)); }
float v_ar(float d) { float f = min(fwidth(d), 0.05) + 0.002; return 1.0 - smoothstep(-f, f, d); }      // relleno donde d < 0
float v_seg(vec2 q, vec2 a, vec2 b) { vec2 pa = q - a; vec2 ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float v_hoja(vec2 q, vec2 c, float an, float l) { vec2 d = q - c; d = vec2(cos(an) * d.x + sin(an) * d.y, cos(an) * d.y - sin(an) * d.x); return (length(d / vec2(l, l * 0.38)) - 1.0) * l * 0.38; }
float v_sol(vec2 u) {      // Piedra del Sol en lineas, radio 1: serpientes de fuego, puntas, quincunces, 20 dias, Nahui Ollin y Tonatiuh
	float r = length(u); if (r > 1.04) { return 0.0; } float a = atan(u.y, u.x + 0.00001) / TAU; vec2 w = vec2(abs(u.x), u.y);
	float s = max(v_lin(r - 0.995, 0.008), v_lin(r - 0.875, 0.008)); s = max(s, max(v_lin(r - 0.755, 0.006), v_lin(r - 0.660, 0.006))); s = max(s, max(v_lin(r - 0.635, 0.005), v_lin(r - 0.485, 0.007))); s = max(s, v_lin(r - 0.225, 0.010));
	if (r > 0.875) { float x = (fract(a * 26.0) - 0.5) * r * TAU / 26.0; float y = r - 0.935; float cuerpo = step(0.17, length(w - vec2(0.0, -0.93))) * step(0.10, length(u - vec2(0.0, 0.93)));
		s = max(s, cuerpo * max(v_lin(max(abs(x), abs(y)) - 0.036, 0.005), max(v_lin(max(abs(x), abs(y)) - 0.014, 0.005), v_lin(abs(x) - 0.085 - y * 0.5, 0.004))));      // escamas de las dos serpientes
		s = max(s, v_lin((length((w - vec2(0.085, -0.925)) / vec2(0.075, 0.055)) - 1.0) * 0.055, 0.007)); s = max(s, v_ar(length(w - vec2(0.095, -0.910)) - 0.014)); s = max(s, v_lin(v_seg(w, vec2(0.012, -0.945), vec2(0.085, -0.940)), 0.005));      // sus cabezas, abajo
		s = max(s, v_lin(max(abs(u.x), abs(u.y - 0.935)) - 0.055, 0.007)); s = max(s, v_ar(length(u - vec2(0.0, 0.935)) - 0.018)); }      // la fecha, arriba
	if (r > 0.755 && r < 0.875) { float x = (fract(a * 48.0) - 0.5) * r * TAU / 48.0; s = max(s, v_lin(length(vec2(x, r - 0.815)) - 0.022, 0.004)); }      // cuentas
	if (r > 0.660 && r < 0.755) { float x = (fract(a * 36.0) - 0.5) * r * TAU / 36.0; float y = r - 0.708; s = max(s, v_lin(max(abs(x), abs(y)) - 0.038, 0.004)); s = max(s, v_ar(length(vec2(x, y)) - 0.011)); s = max(s, v_ar(length(vec2(abs(x) - 0.022, abs(y) - 0.022)) - 0.007)); }      // quincunces
	if (r > 0.635 && r < 0.985) { float x = abs(fract(a * 4.0 + 0.5) - 0.5) * r * TAU / 4.0; float x2 = abs(fract(a * 4.0) - 0.5) * r * TAU / 4.0;
		float d = min(x - 0.105 * (0.985 - r) / 0.35, x2 - 0.075 * (0.90 - r) / 0.265); s *= 1.0 - v_ar(d); s = max(s, v_lin(d, 0.008)); s = max(s, v_lin(min(x, x2), 0.004) * step(r, 0.84)); }      // las ocho puntas del sol
	if (r > 0.485 && r < 0.635) { float t = a * 20.0; float x = (fract(t) - 0.5) * r * TAU / 20.0; float y = r - 0.560; float n = mod(floor(t) + 20.0, 5.0); vec2 q = vec2(x, y); float g;
		if (n < 0.5) { g = min(length(q) - 0.034, length(q) - 0.012); s = max(s, v_ar(length(q) - 0.010)); }
		else if (n < 1.5) { g = min(v_seg(q, vec2(-0.035, -0.035), vec2(0.035, 0.035)), v_seg(q, vec2(-0.035, 0.035), vec2(0.035, -0.035))); }
		else if (n < 2.5) { g = min(v_seg(q, vec2(-0.040, -0.030), vec2(0.0, 0.040)), min(v_seg(q, vec2(0.0, 0.040), vec2(0.040, -0.030)), v_seg(q, vec2(-0.040, -0.030), vec2(0.040, -0.030)))); }
		else if (n < 3.5) { g = min(max(abs(x), abs(y)) - 0.032, v_seg(q, vec2(-0.032, 0.0), vec2(0.032, 0.0))); }
		else { g = min(length(q - vec2(0.0, 0.015)) - 0.024, v_seg(q, vec2(-0.030, -0.035), vec2(0.030, -0.035))); }
		s = max(s, v_lin(g, 0.005)); s = max(s, v_lin(abs(x) - r * TAU / 40.0, 0.004)); }      // los veinte dias
	if (r > 0.225 && r < 0.485) { vec2 q = abs(u) - vec2(0.215, 0.235); s = max(s, v_lin(max(abs(q.x), abs(q.y)) - 0.090, 0.008)); s = max(s, v_lin(length(q) - 0.045, 0.006)); s = max(s, v_ar(length(q) - 0.016));      // las cuatro eras
		s = max(s, v_lin(length(w - vec2(0.375, 0.0)) - 0.070, 0.008)); s = max(s, v_lin(v_seg(w, vec2(0.345, -0.025), vec2(0.410, 0.025)), 0.006)); s = max(s, v_ar(length(w - vec2(0.375, 0.0)) - 0.018));      // las garras
		s = max(s, v_lin(min(v_seg(w, vec2(0.085, 0.25), vec2(0.0, 0.465)), v_seg(w, vec2(0.085, 0.25), vec2(0.0, 0.25))), 0.007)); s = max(s, v_lin(length(w - vec2(0.070, -0.340)) - 0.042, 0.007)); }
	if (r < 0.225) { s = max(s, v_lin(abs(u.y - 0.120) - 0.026, 0.005) * step(w.x, 0.175)); s = max(s, v_ar(length(vec2(abs(w.x - 0.035) - 0.035, u.y - 0.120)) - 0.012));      // diadema
		s = max(s, v_lin((length((w - vec2(0.080, 0.045)) / vec2(0.048, 0.028)) - 1.0) * 0.028, 0.006)); s = max(s, v_ar(length(w - vec2(0.080, 0.045)) - 0.015));      // ojos
		s = max(s, v_lin(min(v_seg(w, vec2(0.022, 0.060), vec2(0.032, -0.015)), v_seg(w, vec2(0.0, -0.022), vec2(0.032, -0.015))), 0.006));      // nariz
		s = max(s, v_lin(max(w.x - 0.085, abs(u.y + 0.068) - 0.028), 0.007)); s = max(s, v_lin((fract(u.x / 0.034) - 0.5) * 0.034, 0.004) * step(w.x, 0.070) * step(abs(u.y + 0.058), 0.014));      // boca y dientes
		s = max(s, v_lin(min(v_seg(w, vec2(0.042, -0.096), vec2(0.0, -0.205)), v_seg(w, vec2(0.0, -0.100), vec2(0.0, -0.180))), 0.007));      // lengua de pedernal
		s = max(s, v_lin(length(w - vec2(0.175, 0.0)) - 0.028, 0.006)); s = max(s, v_lin(length(w - vec2(0.165, -0.065)) - 0.018, 0.005)); }      // orejeras
	return s; }
float v_nucleo(vec2 q, float s) {      // el destello de Claude con sus aros, trazado con lineas como el calendario. s: cuanto va dibujado
	float r = length(q); float a = atan(q.x, q.y) / TAU + 0.5; float la = 1.0 + 0.05 * pow(0.5 + 0.5 * sin(TIME * 5.0), 3.0) + 0.10 * energia;
	float an = atan(q.y, q.x + 1e-5); float k = floor(an / TAU * 12.0 + 0.5); float h = fract(sin(mod(k, 12.0) * 12.9898 + 4.1) * 43758.5453); float g = k * TAU / 12.0 + (h - 0.5) * 0.14; vec2 e = vec2(cos(g) * q.x + sin(g) * q.y, cos(g) * q.y - sin(g) * q.x);
	float lg = mix(0.120, 0.180, h) * la * smoothstep(0.0, 0.55, s); float x = 1.0 - smoothstep(0.0, 0.004 + fwidth(r), length(e - vec2(clamp(e.x, 0.0, lg), 0.0)) - mix(0.0135, 0.0075, clamp(e.x / 0.18, 0.0, 1.0)));
	x = max(x, v_lin(r - 0.222, 0.0065) * step(0.30, fract(a * 9.0 + TIME * 0.35)) * step(a, s * 1.6 - 0.35)); x = max(x, v_lin(r - 0.246, 0.0025) * step(1.0 - a, s * 1.6 - 0.45)); x = max(x, v_lin(r - 0.272, 0.0080) * step(0.55, fract(a * 24.0 - TIME * 0.5)) * step(a, s * 1.6 - 0.55));
	float c = (fract(a * 8.0) - 0.5) * r * TAU / 8.0; x = max(x, v_lin(c, 0.0040) * step(0.285, r) * step(r, 0.285 + 0.33 * smoothstep(0.55, 1.0, s)));      // conductos que salen hacia el cuerpo
	return x; }
vec4 v_calendario(vec3 p, vec3 n) {      // la Piedra del Sol, grande y centrada en el pecho. x: linea, y: dentro, z: radio
	vec2 q = (p.xy - vec2(-0.014, 0.45)) / 1.85;
	float r = length(q); float de = (1.0 - smoothstep(1.0, 1.04, r)) * smoothstep(-0.45, -0.10, n.z);
	if (fase < 0.01) { return vec4(v_sol(q), de, r, 0.0); }
	float bo = fase * 2.4 - r; float ca = bo > 0.03 ? 0.0 : v_sol(q); float nu = r < 0.65 ? v_nucleo(q, smoothstep(0.30, 1.0, fase)) : 0.0; float fr = exp(-abs(bo) * 60.0) * step(0.02, r) * (1.0 - smoothstep(0.85, 1.1, r));      // una orilla de luz borra el calendario y nace el nucleo
	return vec4(max(ca, nu), de, r, max(nu, fr * 0.6)); }      // solo al frente
vec3 v_verde(vec3 e, vec3 p) {      // mientras escucha, sus lineas son el medidor de un estereo: suben y bajan en verde con la voz de la persona
	if (oye < 0.002) { return e; }
	float ni = clamp((energia - 0.10) / 1.7, 0.0, 1.0); float co = floor((p.x + 0.014) * 9.0 + 0.5); float a = fract(sin(co * 91.7) * 437.5); float al = ni * (0.72 + 0.38 * sin(TIME * (7.0 + 6.0 * a) + a * 40.0));
	float y = p.y > 1.12 ? (p.y - 1.15) / 1.85 : (p.y + 0.95) / 2.0; float pr = smoothstep(al + 0.04, al - 0.02, y) * step(0.01, ni); float tr = smoothstep(0.10, 0.22, abs(fract(y * 15.0) - 0.5) * 2.0);      // prendido hasta esa altura, en tramos
	float lu = dot(e, vec3(0.6, 0.35, 0.1)); vec3 v = mix(vec3(0.02, 1.0, 0.20), vec3(0.45, 1.0, 0.08), smoothstep(0.45, 1.0, y)); return mix(e, v * min(lu, 0.9) * (0.35 + 4.5 * pr * tr), oye); }
float v_sombra_n(vec3 p) { float r = length(p.xy - vec2(-0.014, 0.45)) / 1.85; return p.z < -0.35 ? 0.0 : (1.0 - smoothstep(0.24, 0.40, r)) * smoothstep(0.2, 0.9, fase); }      // sobre la plata, un fondo oscuro para que el dibujo se lea
vec3 v_brasa(vec3 p, vec3 n) {      // luz del nucleo dibujado: igual en todos los trajes
	if (fase < 0.01) { return vec3(0.0); } vec4 c = v_calendario(p, n); float co = pow(0.5 + 0.5 * sin(c.z * 42.0 - TIME * 9.0), 4.0); float ha = exp(-c.z * c.z * 26.0) * smoothstep(0.35, 1.0, fase);
	return (mix(vec3(1.0, 0.30, 0.08), vec3(1.0, 0.74, 0.46), exp(-c.z * c.z * 260.0)) * c.w * (1.1 + 1.3 * co + 1.6 * energia) + vec3(1.0, 0.27, 0.07) * ha * (0.05 + 0.10 * energia)) * c.y; }
vec3 v_solcol(vec4 c) { if (c.w > 0.01) { return vec3(1.0, 0.36, 0.10); } return mix(vec3(0.05, 0.75, 0.30), vec3(1.0, 0.62, 0.12), smoothstep(0.45, 0.90, c.z)); }      // verde al centro, oro afuera
vec3 v_poder(vec4 c, vec3 p) {      // la energia corre por las lineas: pulsos desde el centro y la onda de la gema
	float pu = pow(0.5 + 0.5 * sin(c.z * 11.0 - TIME * 2.6), 10.0);
	if (c.w > 0.01) { return vec3(0.0); } return v_solcol(c) * c.x * (0.07 + pu * (0.20 + 0.65 * energia) + v_anillo(p) * 1.2); }
float v_greca(vec2 q) {      // greca escalonada (xicalcoliuhqui): escalera y gancho, en una celda de 0 a 1
	vec2 v[11] = vec2[](vec2(0.0, 0.0), vec2(0.0, 0.33), vec2(0.33, 0.33), vec2(0.33, 0.66), vec2(0.66, 0.66), vec2(0.66, 1.0), vec2(1.0, 1.0), vec2(1.0, 0.08), vec2(0.52, 0.08), vec2(0.52, 0.40), vec2(0.76, 0.40));
	float d = 10.0; for (int i = 0; i < 10; i++) { d = min(d, v_seg(q, v[i], v[i + 1])); } return d; }
vec3 v_mosaico(vec2 u) {      // teselas de turquesa y jade. x: tono, y: junta, z: brillo propio de cada piedra
	vec2 c = floor(u); vec2 f = fract(u); float a = 8.0; float b = 8.0; vec2 id = c;
	for (int j = -1; j <= 1; j++) { for (int i = -1; i <= 1; i++) { vec2 o = vec2(float(i), float(j)); vec2 p = o + 0.15 + 0.7 * vec2(mz(vec3(c + o, 1.0)), mz(vec3(c + o, 2.0))) - f; float d = dot(p, p); if (d < a) { b = a; a = d; id = c + o; } else if (d < b) { b = d; } } }
	return vec3(mz(vec3(id, 5.0)), 1.0 - smoothstep(0.03, 0.11, sqrt(b) - sqrt(a)), mz(vec3(id, 9.0))); }
vec3 v_arte(vec3 p, out float met, out float rug, out float inc) {      // skin de Mexico: guerrero azteca. Cara blanco marfil, mosaico de turquesa como mascara mexica y grecas de oro por donde corre la energia
	float ax = abs(p.x + 0.014); float fr = smoothstep(0.08, 0.20, p.z); float va = mr(p * 9.0); float dp = v_placa(p); float gr = 0.5;
	vec3 orocol = vec3(0.90, 0.56, 0.12); vec3 negro = vec3(0.004, 0.004, 0.006);
	vec3 cara = mix(vec3(0.520, 0.500, 0.455), vec3(0.640, 0.620, 0.575), va) * (0.93 + 0.14 * gr);      // blanco marfil
	float ojo = abs(p.y - 2.31 - 0.05 * ax);
	cara = mix(cara, mix(vec3(0.205, 0.008, 0.024), vec3(0.290, 0.015, 0.032), va), v_ar(ojo - 0.125) * v_ar(ax - 0.66));      // antifaz rojo de grana
	float o = v_lin(ojo - 0.140, 0.009) * v_ar(ax - 0.66);      // filos del antifaz
	float x = fract(ax / 0.150) - 0.5; float h = 0.028 * (3.0 - floor(abs(x) * 6.0)); float fy = p.y - 2.475;
	o = max(o, v_ar(max(-fy, fy - h)) * v_ar(ax - 0.52));      // friso de piramides en la frente
	vec2 c = vec2(ax - 0.235, p.y - 1.74) / 0.30; if (c.x > -0.2 && c.x < 1.2 && c.y > -0.2 && c.y < 1.2) { o = max(o, v_lin(v_greca(c) * 0.30, 0.010)); }      // grecas en los pomulos
	o = max(o, v_lin(ax - 0.052, 0.007) * step(p.y, 1.50)); cara = mix(cara, negro, v_ar(ax - 0.045) * v_ar(p.y - 1.50));      // menton
	o = max(o, v_lin(p.y - (1.66 - 0.22 * ax), 0.007) * v_ar(0.10 - ax) * v_ar(ax - 0.46));      // linea de la mandibula
	vec2 g = (p.xy - vec2(-0.014, 2.79)) / vec2(0.062, 0.088); float r = length(g); float an = atan(g.x, g.y + 0.00001) / TAU;
	float pico = 1.55 + 1.35 * max(1.0 - abs(fract(an * 8.0 + 0.5) - 0.5) * 3.2, 0.0);
	float sol = max(v_ar((r - pico) * 0.07) * v_ar((1.45 - r) * 0.07), v_lin((r - 1.62) * 0.07, 0.006)) * step(0.3, p.z);      // la gema es el centro de un sol de ocho rayos
	vec3 mo = vec3(0.0); if (dp < 0.005) { mo = v_mosaico(vec2(p.x * 1.0 + p.z * 0.55 * sign(p.x), p.y + p.z * 0.25) * 17.0); }
	vec3 piedra = mo.x < 0.55 ? mix(vec3(0.004, 0.230, 0.250), vec3(0.020, 0.420, 0.400), mo.z) : (mo.x < 0.88 ? mix(vec3(0.002, 0.100, 0.050), vec3(0.010, 0.220, 0.110), mo.z) : vec3(0.010, 0.090, 0.230));
	piedra = mix(piedra, negro, mo.y);
	vec3 co = mix(piedra, cara, smoothstep(-0.004, 0.004, dp));
	float filo = v_ar(abs(dp) - 0.017) * fr; o = max(o * step(0.0, dp) * fr, max(filo, sol));
	co = mix(co, orocol * (0.85 + 0.30 * gr), o);
	float placa = 1.0 - step(0.0, dp); met = mix(mix(0.12, 0.35 * (1.0 - mo.y), placa), 0.92, o); rug = mix(mix(0.40, 0.20 + 0.45 * mo.y, placa), 0.24, o);
	inc = o; return co; }
float v_juntas(vec3 p, float d) {      // lineas entre placas
	float ax = abs(p.x + 0.014); float fr = smoothstep(0.10, 0.22, p.z); float j = v_lin(d, 0.007);
	float c = v_lin(ax - (0.31 + 0.10 * sin((p.y - 1.2) * 3.0)), 0.0035) * step(1.25, p.y) * step(p.y, 1.98); c = max(c, v_lin(p.y - (1.98 - 0.35 * (ax - 0.382)), 0.0035) * step(0.380, ax));      // cachete
	c = max(c, v_lin(p.y - (2.70 + 0.42 * ax - 0.55 * max(ax - 0.36, 0.0)), 0.0035) * step(0.085, ax));      // frente, sale de la gema
	c = max(c, v_lin(ax - 0.10 - 0.10 * (p.y - 2.9), 0.0035) * step(2.87, p.y)); c = max(c, v_lin(ax - 0.004, 0.0035) * step(p.y, 1.42));
	c = max(c, v_lin(ax - (0.13 + 0.35 * (1.50 - p.y)), 0.0035) * step(p.y, 1.46)); c *= fr * step(0.0, d);
	float k = max(v_lin(d + 0.13, 0.004), v_lin(d + 0.17, 0.0025)); k = max(k, v_lin(d + 0.36, 0.004)); float y = p.y * 3.4 + 0.25; k = max(k, v_lin((fract(y) - 0.5) / 3.4, 0.0035) * step(d, -0.17) * step(-0.36, d)); k = max(k, v_lin((fract(p.y * 1.7) - 0.5) / 1.7, 0.0035) * step(d, -0.36)); k *= step(d, 0.0);
	return max(j, max(c, k)); }
