shader_type spatial;
render_mode cull_disabled, unshaded;
#include "res://cabeza.gdshaderinc"
uniform float parpado = 0.0;
uniform vec3 gesto = vec3(0.0); uniform float ladeo = 0.0;
void vertex() { VERTEX += CUSTOM0.xyz * parpado + CUSTOM1.xyz * max(gesto.x + ladeo * clamp(VERTEX.x * 4.0, -1.0, 1.0), 0.0) + CUSTOM2.xyz * gesto.y + CUSTOM3.xyz * gesto.z; VERTEX = gira_cab(VERTEX, 1.0); }
void fragment() { ALBEDO = vec3(0.020, 0.012, 0.008); }
