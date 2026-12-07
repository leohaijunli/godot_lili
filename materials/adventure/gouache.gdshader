shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://materials/ink/paper.gdshaderinc"

uniform vec4 ink : source_color = vec4(0.59, 0.49, 0.36, 1.0);
uniform float strokes = 0.0;
uniform float glow = 0.0;
varying vec3 mark;
varying vec3 lit_normal;

void vertex() {
	mark = VERTEX;
	lit_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	float bloom = wash_bloom(mark * vec3(3.6, 5.4, 4.7) + 4.1);
	float porcelain = wool_noise(mark * vec3(18.0, 5.6, 26.0) + 9.3);
	vec3 light_dir = normalize(vec3(-0.31, 0.83, 0.58));
	float shade = smoothstep(-0.77, 0.79, dot(normalize(lit_normal), light_dir) + 0.36 * (bloom - 0.5));
	float wood = 0.5 + 0.5 * sin(mark.x * 32.2 + mark.y * 11.3 + mark.z * 4.2 + 9.4 * bloom);
	float dry = 0.91 + bloom * 0.18 + porcelain * 0.071 - strokes * wood * 0.15;
	float contour = smoothstep(0.02, 0.45, abs(dot(normalize(NORMAL), VIEW)));
	vec3 pigment = ink.rgb * (0.62 + 0.39 * shade + 0.052 * contour);
	pigment = mix(pigment, pigment * 0.49 + vec3(0.54, 0.448, 0.315), glow);
	ALBEDO = pigment * (dry + paper_tooth(FRAGCOORD.xy));
}
