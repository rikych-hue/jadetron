// marca de guerra roja: baja del craneo, cruza el ojo izquierdo y termina en punta en el cachete; otra curva rodea la sien
uniform float roja = 0.0;
float mz(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float mr(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(mz(i), mz(i + vec3(1, 0, 0)), f.x), mix(mz(i + vec3(0, 1, 0)), mz(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(mz(i + vec3(0, 0, 1)), mz(i + vec3(1, 0, 1)), f.x), mix(mz(i + vec3(0, 1, 1)), mz(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
float tinta(vec3 p, float fino) {      // x cuanto cubre, 0 a 1
	if (p.y < 1.55 || p.x < -0.25) { return 0.0; }
	float on = (mr(p * 9.0) - 0.5) * 0.030 + (mr(p * 34.0) - 0.5) * 0.014 * fino; float t = clamp((p.y - 1.62) / 1.8, 0.0, 1.0);      // 0 cachete, 1 coronilla
	float cx = mix(0.385, 0.285, smoothstep(0.0, 0.36, t)) - 0.20 * smoothstep(0.40, 1.0, t); float an = mix(0.0, 0.092, smoothstep(0.0, 0.34, t)) + 0.030 * smoothstep(0.5, 0.95, t); float d = abs(p.x - cx) - an + on; float a = (1.0 - smoothstep(-0.016, 0.014, d + (mr(p * 90.0) - 0.5) * 0.022 * fino)) * smoothstep(-0.45, -0.25, p.z);
	vec2 q = vec2(length(vec2(p.x - 0.10, (p.z - 0.35) * 0.62)), p.y); float yb = 2.98 - 0.62 * smoothstep(0.25, 0.95, q.x); float gr = 0.062 * smoothstep(1.02, 0.55, q.x); float b = (1.0 - smoothstep(-0.010, 0.012, abs(p.y - yb) - gr + on + (mr(p * 90.0) - 0.5) * 0.022 * fino)) * step(0.12, p.x) * smoothstep(-0.75, -0.55, p.z);
	return max(a, b); }
