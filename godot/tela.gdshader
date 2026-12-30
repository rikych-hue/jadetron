shader_type spatial;
render_mode cull_disabled;
#include "res://cabeza.gdshaderinc"
#include "res://marca_roja.gdshaderinc"
#include "res://personaje.gdshaderinc"
// Algodon blanco: tejido de punto, pelusa en las orillas y luz que pasa un poco
uniform float base_y = -1.0; varying vec3 loc; varying vec3 nl;
void vertex() { loc = VERTEX; nl = NORMAL; if (vis > 0.01) { float hx = abs(VERTEX.x); float hk = smoothstep(0.75, 1.90, hx) * vis; VERTEX.x += sign(VERTEX.x) * hk * 0.16; VERTEX.y += hk * 0.07 * smoothstep(-1.2, 0.2, VERTEX.y); VERTEX.z += sign(VERTEX.z + 0.4) * hk * 0.03; VERTEX += NORMAL * v_alza(loc); } VERTEX = respira(VERTEX); }
float az(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ru(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(az(i), az(i + vec2(1, 0)), f.x), mix(az(i + vec2(0, 1)), az(i + vec2(1, 1)), f.x), f.y); }
float punto(vec2 p) { p *= vec2(150.0, 110.0); float v = abs(fract(p.x) - 0.5); return (0.5 + 0.5 * cos(TAU * (p.y + v * 1.1))) * (0.45 + 0.55 * cos(TAU * (fract(p.x) - 0.5))); }
void fragment() {
	if (base_y > -0.9 && loc.y < base_y + 0.4) { discard; }
	vec3 w = pow(abs(normalize(nl)), vec3(5.0)); w /= w.x + w.y + w.z; bool resorte = UV.y > 0.5; float cerca = 1.0 - smoothstep(0.20, 0.55, length(fwidth(loc)) * 125.0);
	float h = punto(loc.zy) * w.x + punto(loc.xz) * w.y + punto(loc.xy) * w.z; float gr = ru(loc.xy * 60.0 + loc.z * 40.0) * 0.6 + ru(loc.xy * 19.0 - loc.z * 23.0) * 0.4;
	if (resorte) { float cr = 1.0 - smoothstep(0.25, 0.6, fwidth(UV.x) * 34.0); h = mix(0.5, 0.5 + 0.5 * cos(UV.x * 34.0 * TAU), cr); cerca = cr; }
	vec3 n0 = NORMAL; float al = mix(0.5, h, cerca); vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1); float am = (resorte ? 0.0045 : 0.0009) * cerca;
	vec3 g = sign(det) * (dFdx(al) * am * r1 + dFdy(al) * am * r2); NORMAL = normalize(abs(det) * NORMAL - g);
	ALBEDO = vec3(0.60, 0.605, 0.615) * (0.90 + 0.10 * al) * (0.97 + 0.06 * gr); ROUGHNESS = 0.95; SPECULAR = 0.12; RIM = 0.25; RIM_TINT = 0.6;
	if (vis > 0.01) { if (v_fuera(loc, FRAGCOORD.xy)) { discard; }      // traje: placas de tela tecnica, musculo marcado y filos dorados
		float ax = abs(loc.x + 0.014); float y = loc.y; float d1 = ax - (0.50 + 0.50 * (0.75 - y)); float d2 = ax - (1.52 - 0.20 * (0.4 - y)); float f1 = fwidth(d1) + 0.004; float l = resorte ? 0.0 : max(1.0 - smoothstep(0.013, 0.013 + f1, abs(d1)), (1.0 - smoothstep(0.009, 0.009 + f1, abs(d2))) * step(loc.z, 9.0)); bool ro = d1 < 0.0 && loc.z > -0.3 && !resorte;
		vec2 hx = vec2(loc.x, y) * 30.0; vec2 r_ = vec2(1.0, 1.732); vec2 a_ = mod(hx, r_) - r_ * 0.5; vec2 b_ = mod(hx - r_ * 0.5, r_) - r_ * 0.5; vec2 g_ = dot(a_, a_) < dot(b_, b_) ? a_ : b_; g_ = abs(g_); float he = max(dot(g_, normalize(r_)), g_.x); float cx = 1.0 - smoothstep(0.10, 0.45, length(fwidth(hx))); float te = mix(0.5, smoothstep(0.50, 0.40, he), cx);
		float mu = resorte ? 0.0 : 0.150 * exp(-pow((ax - 0.62) / 0.50, 2.0) - pow((y + 0.42) / 0.50, 2.0)) * smoothstep(0.02, 0.22, ax) + 0.055 * exp(-pow((ax - 1.95) / 0.30, 2.0) - pow((y + 0.35) / 0.65, 2.0)) - 0.030 * exp(-pow(ax / 0.07, 2.0)) * smoothstep(0.5, 0.1, y) - 0.022 * exp(-pow((y + 0.94 + 0.10 * ax) / 0.05, 2.0)) * smoothstep(1.2, 0.9, ax);
		float d3 = y - (0.02 + 0.30 * ax); float d4 = y - (-0.46 + 0.22 * ax); float su = resorte ? 0.0 : max(1.0 - smoothstep(0.006, 0.006 + fwidth(d3) + 0.004, abs(d3)), 1.0 - smoothstep(0.006, 0.006 + fwidth(d4) + 0.004, abs(d4)));
		vec3 tr = (ro ? vec3(0.070, 0.002, 0.008) : vec3(0.008, 0.044, 0.033)) * mix(0.72, 1.18, te) * (0.92 + 0.16 * gr) * (1.0 - su * 0.6); float bo_ = 0.0;
		if (resorte) { bo_ = smoothstep(0.66, 0.70, UV.y) * smoothstep(0.80, 0.76, UV.y); tr = mix(vec3(0.030, 0.115, 0.092), vec3(0.42, 0.30, 0.095), bo_); l = bo_; te = 0.5; } tr = mix(tr, vec3(0.42, 0.30, 0.095), l);
		float H = mu + (te * 0.0007 * (1.0 - l) - su * 0.006 + l * 0.0025) * float(!resorte) + bo_ * 0.006; vec3 g2 = sign(det) * (dFdx(H) * r1 + dFdy(H) * r2); NORMAL = normalize(abs(det) * n0 - g2);
		ALBEDO = tr; ROUGHNESS = mix(resorte ? 0.36 : mix(0.66, 0.50, te), 0.32, l); SPECULAR = 0.28; METALLIC = max(l * 0.7, resorte ? 0.45 : 0.08); EMISSION = vec3(1.0, 0.55, 0.10) * l * v_corre(loc) * 1.0; RIM = 0.08;
		if (arte > 0.5) {      // camiseta de Mexico: verde con el calendario azteca grabado, secundario, y energia por sus canales
			vec4 ca = v_calendario(loc, normalize(nl)); float s = ca.y * float(!resorte) * (1.0 - l); vec3 vd = (ro ? vec3(0.090, 0.004, 0.010) : vec3(0.002, 0.060, 0.026)) * mix(0.80, 1.15, te) * (0.92 + 0.16 * gr);
			float rj = resorte ? smoothstep(0.54, 0.57, UV.y) * (1.0 - smoothstep(0.64, 0.67, UV.y)) : 1.0 - smoothstep(0.018, 0.018 + f1, abs(d1 - 0.050));
			vec3 pie = mix(vd, v_solcol(ca) * 0.50, ca.x);      // lineas de color sobre la tela
			ALBEDO = mix(mix(mix(vd, pie, s * 0.85), vec3(0.62, 0.62, 0.59), l), vec3(0.50, 0.006, 0.012), rj); METALLIC = mix(0.08, 0.45, s * ca.x); ROUGHNESS = mix(ROUGHNESS, 0.45, s);
			float hc = ca.x * s * 0.004; vec3 c1 = cross(dy, NORMAL); vec3 c2 = cross(NORMAL, dx); float cd = dot(dx, c1); NORMAL = normalize(abs(cd) * NORMAL - sign(cd) * (dFdx(hc) * c1 + dFdy(hc) * c2));      // relieve
			EMISSION = v_poder(ca, loc) * s * (1.0 - rj); }
		vec4 mud = v_muda(loc);
		if (mud.x > 0.5) { ALBEDO = vec3(0.76, 0.78, 0.82) * (1.0 - 0.65 * max(l, su)); METALLIC = 1.0; ROUGHNESS = 0.12 + 0.20 * l; RIM = 0.0;
			float hm = v_ola(loc) * 0.028; vec3 m1 = cross(dy, NORMAL); vec3 m2 = cross(NORMAL, dx); float md = dot(dx, m1); vec3 mg = sign(md) * (dFdx(hm) * m1 + dFdy(hm) * m2); NORMAL = normalize(abs(md) * NORMAL - mg);
			EMISSION += vec3(1.0, 0.50, 0.06) * v_anillo(loc) * 0.20; }
		EMISSION += v_brasa(loc, normalize(nl)); if (fase > 0.01 && mud.x > 0.5) { float os = v_sombra_n(loc); ALBEDO *= 1.0 - 0.90 * os; ROUGHNESS = mix(ROUGHNESS, 0.55, os); } EMISSION = v_verde(EMISSION, loc); V_ESCAMAS(mud) }
	if (resorte && vis < 0.5) { ALBEDO *= mix(0.86, 1.0, smoothstep(0.60, 0.80, UV.y)); }      // costura
	float ab = smoothstep(-2.3, -1.1, loc.y); ALBEDO *= ab; SPECULAR *= ab; RIM *= ab; if (!FRONT_FACING) { ALBEDO *= 0.35; }
}
