// la cabeza gira sobre el cuello; el cuello acompana y el pecho se queda quieto
uniform mat3 cabz = mat3(1.0);
float peso_cab(vec3 p) { return smoothstep(0.85, 1.95, p.y + 0.75 * smoothstep(-0.35, 0.30, p.z)); }
vec3 gira_cab(vec3 p, float w) { vec3 q = p - vec3(-0.011, 1.38, -0.32); return p + (cabz * q - q) * w; }
vec3 gira_n(vec3 n, float w) { return normalize(mix(n, cabz * n, w)); }
// aire en el pecho: 0 sin aire, 1 lleno. El pecho sale al frente y los hombros suben apenas
uniform float aire = 0.0;
vec3 respira(vec3 p) { float ab = 1.0 - smoothstep(-0.35, 0.95, p.y); float fr = smoothstep(-0.75, 0.25, p.z); float pe = exp(-pow((p.y + 0.9) / 0.95, 2.0)); return p + vec3(p.x * 0.030 * pe, 0.075 * ab, 0.150 * fr * pe) * aire; }
