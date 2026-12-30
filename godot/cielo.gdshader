shader_type sky;
uniform float giro = 0.0;       // tres cajas de luz de estudio: solo se ven en reflejos
uniform float merc = 0.0;       // con el skin de mercurio hay mas que reflejar, para que el metal no se vea negro
float caja(vec3 d, vec3 c, float w, float h) { c = normalize(c); if (dot(d, c) < 0.1) { return 0.0; } vec3 u = normalize(cross(vec3(0, 1, 0), c)); vec3 v = cross(c, u); vec2 q = abs(vec2(dot(d, u), dot(d, v)) / dot(d, c)); vec2 m = 1.0 - smoothstep(vec2(w, h) * 0.86, vec2(w, h), q); return m.x * m.y; }
void sky() {
	vec3 d = EYEDIR; float s = sin(giro); float c = cos(giro); d.xz = mat2(vec2(c, -s), vec2(s, c)) * d.xz;
	COLOR = vec3(0.012) + vec3(1.0, 0.985, 0.96) * (caja(d, vec3(-0.62, 0.55, 0.62), 0.42, 0.50) * 5.0 + caja(d, vec3(0.85, 0.12, 0.55), 0.26, 0.60) * 1.6 + caja(d, vec3(0.75, 0.45, -0.75), 0.20, 0.75) * 5.0);
	COLOR += merc * (vec3(0.55, 0.62, 0.74) * smoothstep(-0.15, 0.95, d.y) + vec3(0.75, 0.78, 0.82) * exp(-pow((d.y - 0.05) / 0.10, 2.0)) + vec3(0.16, 0.11, 0.07) * smoothstep(0.0, -0.8, d.y) + vec3(0.25, 0.55, 0.90) * pow(max(-d.x, 0.0), 6.0));
}
