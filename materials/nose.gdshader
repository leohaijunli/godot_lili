shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://materials/textile.gdshaderinc"

uniform vec4 soft_black : source_color = vec4(0.153, 0.136, 0.120, 1.0);
uniform vec4 nostril : source_color = vec4(0.064, 0.043, 0.039, 1.0);
uniform vec4 highlight : source_color = vec4(0.301, 0.245, 0.215, 1.0);
varying vec3 sculpt_pos;
varying vec3 sculpt_normal;

void vertex() {
	sculpt_pos = VERTEX;
	sculpt_normal = NORMAL;
}

void fragment() {
	vec3 p = sculpt_pos;
	float pores = filtered_wool(p * vec3(137.0, 165.0, 157.0));
	float variation = wool_noise(p * 29.8);
	float cavity = wool_gauss(vec2((abs(p.x) - 0.103) / 0.065, (p.y + 0.051 - 0.19 * (abs(p.x) - 0.104)) / 0.034));
	cavity *= smoothstep(0.075, 0.122, p.z) * (1.0 - smoothstep(0.150, 0.181, p.z));
	float center = wool_gauss(vec2(p.x / 0.032, (p.y + 0.114) / 0.076)) * smoothstep(0.046, 0.134, p.z);
	vec3 tint = mix(soft_black.rgb, highlight.rgb, smoothstep(-0.07, 0.16, p.y) * (0.22 + 0.29 * variation));
	tint = mix(tint, nostril.rgb, max(cavity * 0.89, center * 0.49));
	NORMAL = wool_bump(NORMAL, VERTEX, pores, 0.00096);
	ALBEDO = tint * (0.77 + 0.37 * pores);
	SPECULAR = 0.39;
	ROUGHNESS = 0.54 + 0.13 * cavity + variation * 0.09;
	AO = 1.0 - 0.46 * cavity;
	AO_LIGHT_AFFECT = 0.48;
}
