shader_type spatial;
render_mode sss_mode_skin, cull_disabled;
#include "res://cabeza.gdshaderinc"
#include "res://marca_roja.gdshaderinc"
#include "res://personaje.gdshaderinc"
#include "res://gesto.gdshaderinc"
uniform sampler2D color_t : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_t : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D mapas : filter_linear_mipmap_anisotropic;      // r oclusion, g rugosidad, b pelo
uniform sampler2D poros : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ligero = 0.0;      // 1: sin poros, pecas ni manchitas, para graficos integrados
 uniform sampler2D lisa_t : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D zonas : filter_linear_mipmap; uniform vec4 rasura = vec4(0.0); uniform float base_y = -1.0; uniform float camisa = 0.0; uniform float parpado = 0.0; uniform float q_normal = 1.0; uniform float q_rug = 1.0; uniform float q_ao = 1.0; uniform float q_sss = 1.0;
uniform vec3 boca = vec3(0.0); varying float den; varying vec3 loc; varying vec3 nl;
vec3 deo(float e) { float y = floor(e / 4096.0); vec2 p = vec2(e - y * 4096.0, y) / 4095.0 * 2.0 - 1.0; vec3 n = vec3(p, 1.0 - abs(p.x) - abs(p.y)); if (n.z < 0.0) { n.xy = (1.0 - abs(n.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0); } return normalize(n); }
void vertex() { loc = VERTEX; nl = NORMAL; den = COLOR.r; if (boca.x + boca.y + boca.z > 0.0001) { NORMAL = normalize(NORMAL + (deo(CUSTOM1.w) - NORMAL) * boca.x + (deo(CUSTOM2.w) - NORMAL) * boca.y + (deo(CUSTOM3.w) - NORMAL) * boca.z); } VERTEX += CUSTOM0.xyz * parpado + CUSTOM1.xyz * boca.x + CUSTOM2.xyz * boca.y + CUSTOM3.xyz * boca.z + expresa(UV, VERTEX.x); if (vis > 0.01) { VERTEX += nl * v_alza(loc) * (1.0 - COLOR.r); } NORMAL = normalize(NORMAL + expresa_n(UV, loc.x)); { float wc = peso_cab(loc); VERTEX = gira_cab(respira(VERTEX), wc); NORMAL = gira_n(NORMAL, wc); } }
float az(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float ru(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(az(i), az(i + vec3(1, 0, 0)), f.x), mix(az(i + vec3(0, 1, 0)), az(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(az(i + vec3(0, 0, 1)), az(i + vec3(1, 0, 1)), f.x), mix(az(i + vec3(0, 1, 1)), az(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
vec3 poro(vec3 p, vec3 n) { vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z; vec2 s = vec2(2.2, 2.9); return texture(poros, p.zy * s).rgb * w.x + texture(poros, p.xz * s).rgb * w.y + texture(poros, p.xy * s).rgb * w.z - 0.5; }
float pecas(vec3 p, float llena) {      // manchitas irregulares, cada una con su tamano y su fuerza
	p += (vec3(ru(p * 3.0), ru(p * 3.0 + 9.0), ru(p * 3.0 + 17.0)) - 0.5) * 0.35; vec3 i = floor(p); float s = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) { vec3 c = i + vec3(float(x), float(y), float(z)); float h = az(c + 3.7); if (h < llena) { vec3 o = vec3(az(c + 11.0), az(c + 23.0), az(c + 41.0)); float r = mix(0.12, 0.34, az(c + 57.0)); s = max(s, (1.0 - smoothstep(r * 0.35, r, length(p - c - o))) * mix(0.35, 1.0, az(c + 71.0))); } }
	return s; }
void fragment() {
	if (camisa > 0.5 && loc.y < 1.12 && length(vec2(loc.x / 0.80, (loc.z + 0.57) / 0.75)) > 1.0 && ((loc.z < 0.08 && nl.y > 0.02) || loc.y < 0.62 + 0.25 * (0.12 - loc.z))) { discard; }      // lo que tapa la camiseta
	if (loc.y < base_y) { discard; }      // al ver desde abajo se quita el pecho para que no tape
	vec4 m = texture(mapas, UV);
	vec4 zo = texture(zonas, UV); zo.a = 1.0 - zo.a; float ras = clamp(dot(zo, rasura), 0.0, 1.0); m.b *= 1.0 - ras; ALBEDO = mix(texture(color_t, UV).rgb, texture(lisa_t, UV).rgb, ras);
	{ float qg = ALBEDO.g / max(ALBEDO.r, 0.001); float ma2 = smoothstep(0.55, 0.70, qg) * (1.0 - 0.6 * m.b) * smoothstep(0.9, 1.1, loc.y); ALBEDO.gb *= mix(vec2(1.0), vec2(0.59 / max(qg, 0.59)), ma2 * 0.9); }      // quita manchas amarillentas
	NORMAL_MAP = texture(normal_t, UV).rgb; NORMAL_MAP_DEPTH = q_normal * 0.30;
	vec3 po = vec3(0.0); if (ligero < 0.5) { po = poro(loc, normalize(nl)) * (1.0 - m.b); } float fino = 0.5 + po.b; ALBEDO *= 1.0 + po.b * 0.42;
	float li = 1.0 - m.b; vec2 q2 = vec2(abs(loc.x + 0.014), loc.y); float fr = smoothstep(0.15, 0.5, loc.z);      // rojeces: nariz, cachetes y manchas sueltas
	float zona = 0.0;
	if (ligero < 0.5) { zona = fr * (exp(-dot((q2 - vec2(0.0, 1.93)) * vec2(5.0, 4.5), (q2 - vec2(0.0, 1.93)) * vec2(5.0, 4.5))) + 0.75 * exp(-dot((q2 - vec2(0.42, 1.93)) * 4.2, (q2 - vec2(0.42, 1.93)) * 4.2)));
	float ma = ru(loc * 5.0) * 0.45 + ru(loc * 12.0) * 0.33 + ru(loc * 30.0) * 0.22 - 0.5; float me = ru(loc * 48.0 + 5.0) * 0.6 + ru(loc * 95.0) * 0.4 - 0.5; float rojo = (ma * 1.25 + zona * (0.55 + ma) + me * 0.38) * li;
	ALBEDO *= vec3(1.0) + rojo * vec3(0.03, -0.30, -0.24); float am = (ru(loc * 7.0 + 31.0) * 0.6 + ru(loc * 19.0 + 7.0) * 0.4 - 0.5) * li; ALBEDO *= vec3(1.0) + am * vec3(-0.05, -0.08, -0.26);
	float pe = pecas(loc * 9.0, 0.16) * 0.55 + pecas(loc * 21.0 + 4.0, 0.13) * 0.45; ALBEDO *= mix(vec3(1.0), vec3(0.70, 0.55, 0.44), clamp(pe, 0.0, 1.0) * li * 0.75); NORMAL_MAP.xy = clamp(NORMAL_MAP.xy + po.rg * vec2(1.0, -1.0) * 0.75, 0.0, 1.0); }      // poros reales
	float fk = clamp(dot(zo, vec4(1.0, 1.0, 1.0, 0.7)), 0.0, 1.0) * ras * m.a;      // en los labios no hay puntos de barba
	if (fk > 0.02 && ligero < 0.5) { float ce = 1.0 - smoothstep(0.25, 0.8, length(fwidth(loc)) * 58.0); ALBEDO *= mix(vec3(1.0), vec3(0.50, 0.47, 0.50), fk * mix(0.10, pecas(loc * 58.0, 0.75) * 0.62, ce)); }      // punto de cada pelo rasurado
	ROUGHNESS = mix(0.5, clamp(m.g - 0.03 - zona * 0.06 + (fino - 0.5) * 0.24 * (1.0 - m.b), 0.22, 0.95), q_rug);
	if (roja > 0.01) {      // pintura gastada: se mete en los poros, se cuartea y deja ver la piel
		float ti = tinta(loc, 1.0) * roja; if (ti > 0.001) { float ma = mr(loc * 7.0) * 0.40 + mr(loc * 19.0) * 0.32 + mr(loc * 58.0) * 0.28; float des = smoothstep(0.50, 0.78, ma); float gra = mr(loc * vec3(170.0, 120.0, 170.0)); float cub = ti * (0.95 - 0.42 * des - 0.20 * des * gra - 0.55 * clamp(-po.b * 2.6, 0.0, 1.0) - 0.10 * gra); float lum = dot(ALBEDO, vec3(0.35, 0.5, 0.15)); vec3 ro = mix(vec3(0.150, 0.0065, 0.0060), vec3(0.235, 0.013, 0.010), mr(loc * 5.0 + 4.0) * 0.6 + gra * 0.4) * (0.35 + lum * 1.9); ALBEDO = mix(ALBEDO, ro, clamp(cub, 0.0, 1.0)); ROUGHNESS = mix(ROUGHNESS, 0.52 + 0.12 * des, ti); SPECULAR *= mix(1.0, 0.85, ti); } }
	{ vec2 nv = fwidth(NORMAL_MAP.xy); ROUGHNESS = sqrt(min(ROUGHNESS * ROUGHNESS + min(dot(nv, nv) * 2.0, 0.10), 1.0)); }      // sin chispitas
	SPECULAR = mix(0.5, mix(0.34, 0.12, m.b), q_rug);
	float o = mix(1.0, m.r, q_ao); AO = o; AO_LIGHT_AFFECT = 0.45 * q_ao; ALBEDO *= mix(vec3(1.0), pow(vec3(o), vec3(0.10, 0.30, 0.34)), q_ao);
	SSS_STRENGTH = q_sss * 0.20 * (1.0 - 0.9 * m.b);
	EMISSION = vec3(0.0);
	if (base_y > -0.9) { float fu = smoothstep(base_y, base_y + 0.20, loc.y); ALBEDO *= fu; SPECULAR *= fu; SSS_STRENGTH *= fu; }      // el cuello se pierde en lo oscuro
	if (vis > 0.01) {
		if (v_fuera(loc, FRAGCOORD.xy) || (fase > 0.01 && !FRONT_FACING)) { discard; }
		float dp = v_placa(loc); float ju = v_juntas(loc, dp); float hu = max(presion, 0.0); vec4 ge = v_gema(vec3(vec2(-0.014, 2.79) + (loc.xy - vec2(-0.014, 2.79)) * (1.0 + 0.22 * hu * exp(-dot(loc.xy - vec2(-0.014, 2.79), loc.xy - vec2(-0.014, 2.79)) * 60.0)), loc.z));      // hu: la gema hundida por el dedo
		 ju *= 1.0 - ge.y; float ver = 1.0 - smoothstep(-0.004, 0.004, dp); float lu = clamp(dot(ALBEDO, vec3(0.35, 0.5, 0.15)) * 2.6, 0.55, 1.25); float va = mr(loc * 6.0) * 0.6 + mr(loc * 26.0) * 0.4; float gr = ligero > 0.5 ? 0.5 : mr(loc * vec3(150.0, 150.0, 150.0)); float mic = ligero > 0.5 ? 0.0 : v_micro(loc); float cor = v_corre(loc);
		vec3 rj = mix(vec3(0.520, 0.500, 0.455), vec3(0.640, 0.620, 0.575), smoothstep(0.2, 0.8, va)) * lu * (0.94 + 0.12 * gr) * (1.0 + po.b * 0.5); vec3 vd = mix(vec3(0.004, 0.230, 0.250), vec3(0.020, 0.420, 0.400), va) * (0.92 + 0.16 * gr); vec3 co = mix(rj, vd, ver); float ga = smoothstep(0.030, 0.0, abs(dp)) * smoothstep(0.42, 0.68, mr(loc * 31.0) * 0.6 + mr(loc * 9.0) * 0.4) * ver; co = mix(co, vec3(0.30, 0.36, 0.33), ga * 0.7);      // orillas gastadas
		co = mix(co, mix(vec3(0.030, 0.004, 0.008), vec3(0.42, 0.33, 0.14), ver * 0.75), ju * 0.88);
		float mi = mic * (1.0 - ge.y); co *= 1.0 - mi * mix(0.20, 0.28, ver); co = mix(co, vec3(0.45, 0.34, 0.13), ge.y); EMISSION += vec3(1.0, 0.40, 0.08) * mi * cor * vis * 0.16; co = mix(co, vec3(0.95, 0.55, 0.05), ge.x); ALBEDO = mix(ALBEDO, co, vis); ROUGHNESS = mix(ROUGHNESS, mix(mix(0.54, 0.38, ver) + 0.10 * (va - 0.5) - po.b * 0.12, mix(0.28, 0.12, ge.x), ge.y), vis); METALLIC = vis * mix(mix(0.05, 0.50, ver), 0.75 * (1.0 - ge.x), ge.y); SPECULAR = mix(SPECULAR, mix(0.34, 0.5, max(ver, ge.y)), vis); SSS_STRENGTH *= 1.0 - vis * mix(0.55, 1.0, max(ver, ge.y));
		EMISSION += vec3(1.0, 0.52, 0.06) * ge.x * vis * mix(1.9, 0.55, smoothstep(0.0, 1.0, ge.z)) * (0.55 + 1.3 * energia); EMISSION += vec3(1.0, 0.45, 0.05) * vis * (0.02 + 0.16 * energia) * exp(-max(ge.z - 1.36, 0.0) * 0.9) * (1.0 - ge.y) * step(0.3, loc.z);
		EMISSION += vec3(1.0, 0.55, 0.10) * ju * cor * vis * 1.6; EMISSION += vec3(0.25, 0.75, 0.60) * fase * vis * (0.05 + 0.35 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5));
		float al = -ju * 0.0035 + (ge.y - ge.x) * 0.010 + ge.x * 0.012 * (1.0 - 2.4 * hu) * (1.0 - ge.z * ge.z * 0.6) + smoothstep(0.004, -0.034, dp) * 0.020 - v_lin(dp + 0.15, 0.022) * 0.007 + mic * 0.00022 * (1.0 - ge.y); vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1); vec3 g = sign(det) * (dFdx(al) * r1 + dFdy(al) * r2); NORMAL = normalize(abs(det) * NORMAL - g * vis); NORMAL_MAP_DEPTH *= 1.0 - 0.8 * ge.y;
		if (arte > 0.5) { float am; float ar; float inc; vec3 ac = v_arte(loc, am, ar, inc); float k = (1.0 - ge.y) * vis; if (base_y > -0.9) { ac *= smoothstep(base_y, base_y + 0.20, loc.y); } ALBEDO = mix(ALBEDO, ac, k); METALLIC = mix(METALLIC, am, k); ROUGHNESS = mix(ROUGHNESS, ar - po.b * 0.12, k); SSS_STRENGTH *= 1.0 - 0.5 * k;
			EMISSION *= 1.0 - 0.75 * k; EMISSION += vec3(1.0, 0.52, 0.08) * inc * k * (0.16 + 1.5 * cor + 0.35 * energia + 1.2 * v_anillo(loc)); EMISSION += vec3(1.0, 0.55, 0.06) * ge.x * vis * (0.9 + 1.2 * energia);      // las grecas encendidas
			float cu = (1.0 - smoothstep(1.02, 1.12, loc.y)) * vis;      // los escudos son del cuerpo, nunca de la cara
			if (cu > 0.001) { vec4 ca = v_calendario(loc, normalize(nl)); float ke = ca.y * cu; if (base_y > -0.9) { ke *= smoothstep(base_y, base_y + 0.20, loc.y); } ALBEDO = mix(ALBEDO, v_solcol(ca) * 0.50, ke * ca.x); METALLIC = mix(METALLIC, 0.45, ke * ca.x); ROUGHNESS = mix(ROUGHNESS, 0.40, ke * ca.x); EMISSION += v_poder(ca, loc) * ke; }
			EMISSION += vec3(1.0, 0.70, 0.30) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * k * 0.14; }      // luz de contorno de cine
		vec4 mu = v_muda(loc);
		if (mu.x > 0.5) {      // mercurio: todo plata liquida menos la gema; las lineas quedan hundidas y encendidas
			float mk = (1.0 - ge.y) * vis; vec3 pl = vec3(0.78, 0.80, 0.84) * (1.0 - 0.75 * ju) * (1.0 - 0.12 * mic); if (base_y > -0.9) { pl *= smoothstep(base_y, base_y + 0.20, loc.y); }
			ALBEDO = mix(ALBEDO, pl, mk); METALLIC = mix(METALLIC, 1.0, mk); ROUGHNESS = mix(ROUGHNESS, 0.10 + 0.25 * ju, mk); SSS_STRENGTH = 0.0; AO_LIGHT_AFFECT = 0.2; NORMAL_MAP_DEPTH *= 0.35;
			float hm = v_ola(loc) * 0.022 * mk; vec3 mx = dFdx(VERTEX); vec3 my = dFdy(VERTEX); vec3 m1 = cross(my, NORMAL); vec3 m2 = cross(NORMAL, mx); float md = dot(mx, m1); vec3 mg = sign(md) * (dFdx(hm) * m1 + dFdy(hm) * m2); NORMAL = normalize(abs(md) * NORMAL - mg);
			EMISSION += vec3(1.0, 0.50, 0.06) * (ju * cor * 1.2 + mi * cor * 0.20 + v_anillo(loc) * (1.0 - ge.y) * 0.22) * vis; }
		mu.yzw *= (1.0 - ge.y) * vis; EMISSION = mix(v_verde(EMISSION, loc), vec3(0.02, 1.0, 0.22) * (0.5 + 1.6 * energia), ge.x * vis * oye); ALBEDO = mix(ALBEDO, vec3(0.02, 0.45, 0.10), ge.x * vis * oye); EMISSION *= mix(1.0, 1.0 - 0.85 * hu + 3.0 * max(-presion, 0.0), ge.x * vis); ALBEDO *= 1.0 - 0.65 * hu * ge.x * vis; if (fase > 0.01 && mu.x > 0.5 && loc.y < 1.12) { float os = v_sombra_n(loc) * vis; ALBEDO *= 1.0 - 0.90 * os; ROUGHNESS = mix(ROUGHNESS, 0.55, os); } if (loc.y < 1.12) { EMISSION += v_brasa(loc, normalize(nl)) * vis * (1.0 - smoothstep(1.02, 1.12, loc.y)); } V_ESCAMAS(mu) }
	if (den > 0.01) { float os = mix(0.05, 1.0, exp(-pow(max(0.72 - loc.z, 0.0) * 4.0, 2.0))); ALBEDO = mix(ALBEDO, vec3(0.20, 0.060, 0.055) * os * os, den); ROUGHNESS = mix(ROUGHNESS, 0.35, den); SPECULAR *= mix(1.0, os * 0.4, den); AO = mix(AO, os, den); SSS_STRENGTH *= 1.0 - den; METALLIC *= 1.0 - den; NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5, 0.5, 1.0), den); }      // por dentro de la boca
	if (!FRONT_FACING && (loc.y < 1.2 || base_y > -0.9)) { ALBEDO = vec3(0.004); SSS_STRENGTH = 0.0; SPECULAR = 0.0; }
}
