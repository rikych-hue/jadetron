// Lo que va antes (marca_roja y personaje) sale tal cual de Jadetron. Aqui solo se calcula cuanta luz tiene cada punto; el trazo sale de sus cambios.
uniform int pieza; uniform float lleno; uniform float oyeS; uniform vec3 ojoCam; uniform vec3 c0; uniform vec3 e0; uniform vec3 c1; uniform vec3 e1;
in vec3 loc; in vec3 nl; in vec3 nw; in vec3 cab; in vec2 uv; in float den;
out vec4 sale;
// traje plateado: lo que refleja el metal es el cielo de estudio de Jadetron
float caja(vec3 d, vec3 c, float w, float h) { c = normalize(c); if (dot(d, c) < 0.1) { return 0.0; } vec3 u = normalize(cross(vec3(0.0, 1.0, 0.0), c)); vec3 v = cross(c, u); vec2 q = abs(vec2(dot(d, u), dot(d, v)) / dot(d, c)); vec2 m = 1.0 - smoothstep(vec2(w, h) * 0.80, vec2(w, h) * 1.05, q); return m.x * m.y; }
vec3 cielo(vec3 d) {
	return vec3(0.012) + vec3(1.0, 0.985, 0.96) * (caja(d, vec3(-0.62, 0.55, 0.62), 0.42, 0.50) * 5.0 + caja(d, vec3(0.85, 0.12, 0.55), 0.26, 0.60) * 1.6 + caja(d, vec3(0.75, 0.45, -0.75), 0.20, 0.75) * 5.0)
		+ vec3(0.55, 0.62, 0.74) * smoothstep(-0.15, 0.95, d.y) + vec3(0.75, 0.78, 0.82) * exp(-pow((d.y - 0.05) / 0.10, 2.0)) + vec3(0.16, 0.11, 0.07) * smoothstep(0.0, -0.8, d.y) + vec3(0.25, 0.55, 0.90) * pow(max(-d.x, 0.0), 6.0); }
void main() {
	vec3 alb = vec3(0.0); float met = 0.0; vec3 emi = vec3(0.0); vec3 n = normalize(nw);
	if (pieza == 0 && merc > 0.5) {
		vec4 ge = v_gema(loc); float k = 1.0 - ge.y; float ju = v_juntas(loc, v_placa(loc)) * k; alb = mix(mix(vec3(0.45, 0.34, 0.13), vec3(0.95, 0.55, 0.05), ge.x), vec3(0.78, 0.80, 0.84) * (1.0 - 0.75 * ju), k); met = mix(0.75 * (1.0 - ge.x), 1.0, k);
		float hm = v_ola(loc) * 0.022 * k; vec3 mx = dFdx(loc); vec3 my = dFdy(loc); vec3 m1 = cross(my, n); vec3 m2 = cross(n, mx); float md = dot(mx, m1); n = normalize(abs(md) * n - sign(md) * (dFdx(hm) * m1 + dFdy(hm) * m2));
		emi = vec3(1.0, 0.52, 0.06) * ge.x * (0.9 + 1.2 * energia) + vec3(1.0, 0.50, 0.06) * (ju * v_corre(loc) * 1.2 + v_anillo(loc) * k * 0.22);
		if (den > 0.01) { float os = mix(0.05, 1.0, exp(-pow(max(0.72 - loc.z, 0.0) * 4.0, 2.0))); alb = mix(alb, vec3(0.20, 0.060, 0.055) * os * os, den); met *= 1.0 - den; emi *= 1.0 - den; }
	} else if (pieza == 0) {
		vec4 ge = v_gema(loc); float am; float ar; float inc; vec3 ac = v_arte(loc, am, ar, inc); float k = 1.0 - ge.y; float cor = v_corre(loc);
		alb = mix(mix(vec3(0.45, 0.34, 0.13), vec3(0.95, 0.55, 0.05), ge.x), ac, k); met = mix(0.75 * (1.0 - ge.x), am, k);
		emi = vec3(1.0, 0.52, 0.06) * ge.x * (0.9 + 1.2 * energia) + vec3(1.0, 0.52, 0.08) * inc * k * (0.16 + 1.5 * cor + 0.35 * energia + 1.2 * v_anillo(loc));
		float cu = 1.0 - smoothstep(1.02, 1.12, loc.y);
		if (cu > 0.001) { vec4 ca = v_calendario(loc, normalize(nl)); float ke = ca.y * cu; alb = mix(alb, v_solcol(ca) * 0.50, ke * ca.x); emi += v_poder(ca, loc) * ke; }
		if (den > 0.01) { float os = mix(0.05, 1.0, exp(-pow(max(0.72 - loc.z, 0.0) * 4.0, 2.0))); alb = mix(alb, vec3(0.20, 0.060, 0.055) * os * os, den); met *= 1.0 - den; emi *= 1.0 - den; }
	} else if (pieza == 1) {
		bool resorte = uv.y > 0.5; float ax = abs(loc.x + 0.014); float y = loc.y;
		float d1 = ax - (0.50 + 0.50 * (0.75 - y)); float d2 = ax - (1.52 - 0.20 * (0.4 - y)); float f1 = fwidth(d1) + 0.004;
		float l = resorte ? smoothstep(0.66, 0.70, uv.y) * smoothstep(0.80, 0.76, uv.y) : max(1.0 - smoothstep(0.013, 0.013 + f1, abs(d1)), 1.0 - smoothstep(0.009, 0.009 + f1, abs(d2)));
		bool ro = d1 < 0.0 && loc.z > -0.3 && !resorte; float rj = resorte ? smoothstep(0.54, 0.57, uv.y) * (1.0 - smoothstep(0.64, 0.67, uv.y)) : 1.0 - smoothstep(0.018, 0.018 + f1, abs(d1 - 0.050));
		vec4 ca = v_calendario(loc, normalize(nl)); float s = ca.y * (resorte ? 0.0 : 1.0) * (1.0 - l); vec3 vd = ro ? vec3(0.090, 0.004, 0.010) : vec3(0.002, 0.060, 0.026);
		alb = mix(mix(mix(vd, mix(vd, v_solcol(ca) * 0.50, ca.x), s * 0.85), vec3(0.62, 0.62, 0.59), l), vec3(0.50, 0.006, 0.012), rj); met = mix(0.08, 0.45, s * ca.x); emi = v_poder(ca, loc) * s * (1.0 - rj);
		float ab = smoothstep(-2.3, -1.1, loc.y); alb *= ab; emi *= ab; if (!gl_FrontFacing) { alb *= 0.35; }
	} else if (pieza == 2) {
		float bo = max(smoothstep(0.016, 0.012, min(uv.x, 1.0 - uv.x)), smoothstep(0.022, 0.016, uv.y)); float fu = uv.x + 0.012 * sin(uv.y * 9.0 + uv.x * 14.0); float ab = smoothstep(0.17, 0.36, uv.y); float ho = (0.5 + 0.5 * sin(fu * 74.0)) * ab;
		alb = mix(vec3(0.300, 0.004, 0.010) * 0.95 * mix(1.0, mix(0.50, 1.10, ho), ab), vec3(0.46, 0.33, 0.11), bo); met = mix(0.10, 0.6, bo);
		vec4 ca = v_calendario(loc, normalize(nl)); float ke = ca.y * (1.0 - bo); alb = mix(alb, v_solcol(ca) * 0.50, ke * ca.x); emi = v_poder(ca, loc) * ke;
		float gx = min(uv.x, 1.0 - uv.x); float gh = 0.020 + 0.011 * (3.0 - floor(abs(fract(uv.y * 20.0) - 0.5) * 6.0)); float gre = step(0.028, gx) * step(gx, 0.028 + gh);
		alb = mix(alb, vec3(0.90, 0.56, 0.12), gre); met = mix(met, 0.9, gre); emi += vec3(1.0, 0.52, 0.08) * gre * (0.10 + 1.2 * v_corre(loc));
	} else if (pieza == 5) {
		bool izq = loc.x > 0.0; vec3 c = izq ? c0 : c1; vec3 e = normalize(izq ? e0 : e1); float a = acos(clamp(dot(normalize(loc - c), e), -1.0, 1.0)); float r = a / 0.357;
		float ai = smoothstep(0.05, 0.0, abs(r - 0.62)) + smoothstep(0.04, 0.0, abs(r - 0.86)); float ir = mix(0.14, 0.24, ai) * mix(1.0, 0.14, smoothstep(0.80, 1.0, r)); ir = mix(0.0015, ir, smoothstep(0.27, 0.32, r)) * 1.6;
		vec3 h = normalize(cab - c); float som = smoothstep(0.42, 0.08, h.y) * smoothstep(-0.75, -0.25, h.y) * mix(0.45, 1.0, smoothstep(0.62, 0.25, abs(h.x)));
		alb = mix(vec3(0.10, 1.00, 0.28) * ir, vec3(0.43, 0.34, 0.30), smoothstep(0.92, 1.08, r)) * mix(0.16, 1.0, som); emi = vec3(0.10, 1.00, 0.28) * ir * (1.0 - smoothstep(0.9, 1.0, r)) * (0.10 + 0.22 * energia) * som;
	} else {
		float d = max(0.6 - loc.z, 0.0); float os = mix(0.03, 1.0, exp(-d * d * 22.0)); alb = (pieza == 3 ? vec3(0.61, 0.53, 0.42) * 0.8 : mix(vec3(0.43, 0.17, 0.15), vec3(0.40, 0.16, 0.15), den) * 0.62) * os;
	}
	if (merc > 0.5 && pieza == 1) { float cl = dot(alb, vec3(0.33)); alb = vec3(0.66, 0.68, 0.73) * (1.0 - 0.55 * smoothstep(0.10, 0.45, cl)) * smoothstep(-2.3, -1.1, loc.y) * (gl_FrontFacing ? 1.0 : 0.35); met = 1.0; }
	if (merc > 0.5 && pieza == 2) { float ab = smoothstep(0.17, 0.36, uv.y); float ho = (0.5 + 0.5 * sin((uv.x + 0.012 * sin(uv.y * 9.0 + uv.x * 14.0)) * 74.0)) * ab; alb = vec3(0.66, 0.68, 0.73) * mix(1.0, mix(0.55, 1.05, ho), ab) * (met > 0.5 ? 0.5 : 1.0); met = 1.0; emi *= 0.6; }
	if (merc > 0.5 && pieza == 5) { float bl = smoothstep(0.92, 1.08, acos(clamp(dot(normalize(loc - (loc.x > 0.0 ? c0 : c1)), normalize(loc.x > 0.0 ? e0 : e1)), -1.0, 1.0)) / 0.357); alb = mix(alb, vec3(0.62, 0.65, 0.70) * 0.7, bl); met = bl; emi *= 1.8; }
	// luces de Jadetron, sin sombras
	float dif = 0.24 + 0.51 * max(dot(n, normalize(vec3(-3.6, 2.8, 7.4))), 0.0) + 0.08 * max(dot(n, normalize(vec3(5.4, 0.6, 6.4))), 0.0) + 1.50 * max(dot(n, normalize(vec3(5.0, 3.4, -6.2))), 0.0);
	vec3 c = alb * mix(dif, 0.25 + 0.5 * dif, met) + emi;
	if (lleno > 0.5) {      // a todo color: brillo de metal y piedra, contorno de cine y verde cuando escucha
		vec3 v = normalize(ojoCam - loc); vec3 r = reflect(-v, n); if (merc > 0.5) { float fr = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0); c = alb * dif * (1.0 - met) + mix(alb, vec3(1.0), fr * met) * cielo(r) * met * 0.85 + emi; } float b = pow(max(dot(r, normalize(vec3(-3.6, 2.8, 7.4))), 0.0), mix(18.0, 40.0, met)) + 0.5 * pow(max(dot(r, normalize(vec3(5.4, 0.6, 6.4))), 0.0), 24.0);
		if (pieza != 2 && met * merc < 0.5) { c += mix(vec3(0.10), alb * 1.6, met) * b; } if (pieza == 5) { c += vec3(0.7) * pow(max(dot(r, normalize(vec3(-1.2, 2.2, 7.4))), 0.0), 220.0); }
		c += vec3(0.62, 0.84, 1.0) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0) * 0.10 * step(0.0, n.x + 0.3); c = mix(c, c * 0.8 + vec3(0.02, 1.0, 0.25) * dot(emi, vec3(0.5)), oyeS);
		c *= smoothstep(-1.9, -0.6, loc.y); sale = vec4(pow(c / (1.0 + 0.35 * c), vec3(1.0 / 2.2)), 1.0); return; }
	sale = vec4(pow(clamp(dot(c, vec3(0.30, 0.59, 0.11)), 0.0, 1.0), 0.30), 0.0, 0.0, 1.0);
}
