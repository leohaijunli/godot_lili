shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

#include "res://materials/textile.gdshaderinc"

uniform vec4 outline : source_color = vec4(0.27, 0.193, 0.177, 1.0);
uniform bool delicate_face = false;
varying float trace;
varying float light_taper;

void vertex() {
	trace = wool_noise(VERTEX * 14.0 + 9.2);
	light_taper = smoothstep(0.23, 0.87, dot(normalize(MODEL_NORMAL_MATRIX * NORMAL), normalize(vec3(-0.41, 0.83, 0.53))));
	float width = (0.006 + 0.009 * trace) * (1.0 - 0.66 * light_taper);
	if (delicate_face) {
		float face = smoothstep(0.21, 0.86, VERTEX.z) * (1.0 - smoothstep(0.38, 0.74, VERTEX.y));
		width *= 0.80 - face * 0.57;
	}
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = outline.rgb * (0.96 + 0.25 * light_taper + 0.12 * trace);
}
