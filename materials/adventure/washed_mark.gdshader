shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://materials/ink/paper.gdshaderinc"

uniform vec4 ink : source_color = vec4(0.42, 0.29, 0.17, 0.75);
uniform float opacity = 1.0;
uniform int shape = 0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float edge = wool_noise(vec3(p * 12.4, 6.4));
	float silhouette = 0.0;
	if (shape == 0) {
		silhouette = exp(-dot(p, p) * 4.1) * (1.0 - smoothstep(0.82, 1.02, radius));
	} else if (shape == 1) {
		silhouette = 1.0 - smoothstep(0.046, 0.173, abs(radius - (0.77 + (edge - 0.5) * 0.13)));
	} else {
		silhouette = (1.0 - smoothstep(0.17, 0.98, abs(p.x))) * (1.0 - smoothstep(0.63, 1.0, abs(p.y))) * (0.60 + 0.40 * edge);
	}
	ALBEDO = ink.rgb;
	ALPHA = opacity * ink.a * silhouette * (0.80 + 0.23 * edge);
}
