shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://materials/textile.gdshaderinc"

uniform bool ceramic = false;
uniform vec4 moss : source_color = vec4(0.314, 0.358, 0.286, 1.0);
uniform vec4 sage : source_color = vec4(0.428, 0.474, 0.380, 1.0);
uniform vec4 biscuit : source_color = vec4(0.558, 0.401, 0.291, 1.0);
uniform vec4 clay : source_color = vec4(0.689, 0.539, 0.408, 1.0);

varying vec3 plinth_pos;

void vertex() {
	plinth_pos = VERTEX;
}

void fragment() {
	vec3 p = plinth_pos;
	float wool = filtered_wool(p * vec3(115.0, 94.0, 141.0));
	float mottle = wool_noise(p * 17.0);
	float r = length(p.xz);
	if (ceramic) {
		float striae = filtered_wool(vec3(p.x * 12.0, p.y * 260.0, p.z * 12.0));
		float edge = smoothstep(-0.274, -0.194, p.y);
		float line_z = p.y + 0.243 + 0.0012 * sin(11.7 * p.x + 13.4 * p.z);
		float incise = (1.0 - smoothstep(0.0015, 0.006, abs(line_z))) * smoothstep(1.57, 1.64, r);
		ALBEDO = mix(biscuit.rgb, clay.rgb, edge * 0.68 + mottle * 0.32) * (0.92 + striae * 0.15 - incise * 0.17);
		ROUGHNESS = 0.70;
		SPECULAR = 0.27;
		NORMAL = wool_bump(NORMAL, VERTEX, wool, 0.00110);
	} else {
		float roundover = smoothstep(-0.154, -0.018, p.y);
		vec3 color = mix(moss.rgb, sage.rgb, roundover * 0.74 + mottle * 0.21);
		float edge_fold = (1.0 - smoothstep(0.005, 0.027, abs(p.y + 0.118))) * smoothstep(1.59, 1.67, r);
		vec2 paws = vec2(abs(p.x), p.z - 0.29);
		float fore_paws = wool_gauss((paws - vec2(0.42, 0.74)) / vec2(0.247, 0.286));
		float hind_paws = wool_gauss((paws - vec2(0.63, -0.35)) / vec2(0.211, 0.373));
		float haunch = wool_gauss((p.xz - vec2(0.0, -0.35)) / vec2(0.55, 0.53));
		float tuck = smoothstep(-0.05, 0.01, p.y) * (0.21 * fore_paws + 0.15 * hind_paws + 0.10 * haunch);
		ALBEDO = color * (0.91 + wool * 0.20 - edge_fold * 0.11 - tuck);
		NORMAL = wool_bump(NORMAL, VERTEX, wool * 0.78 + mottle * 0.22, 0.00222);
		ROUGHNESS = 0.96;
		SPECULAR = 0.23;
		EMISSION = color * 0.019;
	}
}
