shader_type spatial;
render_mode unshaded;

#include "res://materials/ink/paper.gdshaderinc"

uniform vec4 lampblack : source_color = vec4(0.192, 0.151, 0.151, 1.0);
uniform vec4 warm_lift : source_color = vec4(0.429, 0.342, 0.315, 1.0);
uniform vec4 window_wash : source_color = vec4(0.565, 0.488, 0.427, 1.0);
uniform vec4 soot : source_color = vec4(0.097, 0.076, 0.083, 1.0);

varying vec3 nose_point;
varying vec3 nose_normal;

void vertex() {
	nose_point = VERTEX;
	nose_normal = NORMAL;
}

void fragment() {
	vec3 p = nose_point;
	float bloom = wash_bloom(p * 26.0);
	float offset = abs(p.x) - 0.104;
	float nostril = wool_gauss(vec2(offset / 0.064, (p.y + 0.051 - 0.19 * offset) / 0.026));
	nostril *= smoothstep(0.068, 0.121, p.z) * (1.0 - smoothstep(0.15, 0.18, p.z));
	float norm_light = dot(normalize(nose_normal), normalize(vec3(-0.44, 0.72, 0.59)));
	float glaze = smoothstep(-0.085, 0.126, p.y - 0.18 * p.x + 0.019 * (bloom - 0.5));
	float dab = wool_gauss(vec2((p.x + 0.098 + 0.045 * p.y) / 0.071, (p.y - 0.080 + 0.22 * p.x) / 0.042));
	float pores = filtered_wool(p * vec3(117.0, 138.0, 124.0) + 1.45);
	vec3 color = mix(lampblack.rgb, warm_lift.rgb, clamp(0.53 * glaze + 0.26 * smoothstep(0.05, 0.890, norm_light) + 0.11 * bloom, 0.0, 1.0));
	color = mix(color, window_wash.rgb, dab * (0.20 + 0.21 * pores) * smoothstep(-0.06, 0.91, norm_light));
	color = mix(color, soot.rgb, clamp(nostril * 0.92 + wool_gauss(vec2(p.x / 0.035, (p.y + 0.125) / 0.052)) * 0.28, 0.0, 1.0));
	ALBEDO = color * (0.90 + 0.070 * bloom + 0.13 * pores + 0.79 * paper_tooth(FRAGCOORD.xy));
}
