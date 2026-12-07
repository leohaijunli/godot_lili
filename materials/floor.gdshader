shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled;

#include "res://materials/textile.gdshaderinc"

uniform vec4 flax : source_color = vec4(0.917, 0.855, 0.764, 1.0);
uniform vec4 shell : source_color = vec4(0.987, 0.949, 0.877, 1.0);
uniform vec4 tea : source_color = vec4(0.821, 0.747, 0.651, 1.0);

varying vec3 studio_point;

void vertex() {
	studio_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float portrait_light = wool_gauss((uv - vec2(0.644, 0.398)) / vec2(0.56, 0.74));
	float warm_floor = smoothstep(0.44, 1.12, uv.y) * 0.37;
	vec3 paper = mix(flax.rgb, shell.rgb, 0.49 + portrait_light * 0.49);
	paper = mix(paper, tea.rgb, warm_floor + pow(abs(uv.x - 0.47), 2.2) * 0.20);
	vec2 pp = studio_point.xz - vec2(0.0, -0.29);
	float contact = 1.0 - smoothstep(1.42, 2.00, length(pp));
	float penumbra = wool_gauss((pp - vec2(0.40, -0.36)) / vec2(1.88, 1.69));
	float paper_grain = wool_hash(vec3(floor(FRAGCOORD.xy), 0.419));
	float threads = wool_noise(vec3(uv * vec2(279.0, 196.0), 9.0));
	paper *= (1.0 - 0.23 * contact - 0.085 * penumbra) * (0.988 + 0.011 * paper_grain + 0.009 * threads);
	ALBEDO = paper * 0.062;
	EMISSION = paper * 0.930;
	ROUGHNESS = 1.0;
}
