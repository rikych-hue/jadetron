shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
uniform sampler2D espejo : source_color, filter_linear_mipmap; uniform float fuerza = 1.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {      // reflejo planar: piso negro satinado que se difumina con la distancia
	float r = length(w.xz); vec3 s = vec3(0.0); float t = 0.0; float b = 1.5 + smoothstep(1.0, 4.0, r) * 4.0;
	for (int i = 0; i < 16; i++) { float a = float(i) * 2.399; vec2 o = vec2(cos(a), sin(a)) * sqrt(float(i) / 16.0) * b * 0.0035; s += textureLod(espejo, vec2(SCREEN_UV.x, SCREEN_UV.y) + o * vec2(0.6, 1.0), 1.5).rgb; t += 1.0; }
	float f = 0.20 + 0.6 * pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	ALBEDO = vec3(0.0); EMISSION = s / t * f * fuerza * (1.0 - smoothstep(2.0, 6.0, r)); ROUGHNESS = 1.0;
}
