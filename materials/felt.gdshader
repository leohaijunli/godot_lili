shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://materials/textile.gdshaderinc"

uniform bool head = false;
uniform bool lint = false;
uniform vec4 coal : source_color = vec4(0.141, 0.123, 0.110, 1.0);
uniform vec4 coffee : source_color = vec4(0.278, 0.235, 0.202, 1.0);
uniform vec4 golden : source_color = vec4(0.507, 0.402, 0.308, 1.0);
uniform vec4 oat : source_color = vec4(0.691, 0.557, 0.428, 1.0);
uniform vec4 cream : source_color = vec4(0.817, 0.725, 0.585, 1.0);
uniform vec4 inner_ear : source_color = vec4(0.449, 0.294, 0.241, 1.0);
uniform vec4 welt : source_color = vec4(0.113, 0.092, 0.084, 1.0);

varying vec3 felt_pos;
varying vec3 felt_normal;

void vertex() {
	felt_pos = VERTEX;
	felt_normal = NORMAL;
}

void fragment() {
	vec3 p = felt_pos;
	float ax = abs(p.x);
	float n1 = wool_noise(p * vec3(4.2, 4.7, 5.1) + vec3(3.7, 1.4, 6.2));
	float n2 = wool_noise(p * vec3(17.5, 16.0, 19.0) + 3.8);
	vec3 nap_axis = vec3(p.x + sin(p.y * 5.0 + p.z * 6.1) * 0.027, p.y + p.z * 0.41, p.z + p.x * 0.23);
	float tufts = filtered_wool(nap_axis * vec3(68.0, 29.0, 61.0) + 0.51);
	float threads = filtered_wool(nap_axis * vec3(145.0, 64.0, 141.0));
	float curls = filtered_wool(nap_axis.zyx * vec3(77.0, 126.0, 94.0) + 5.81);
	float pepper = filtered_wool((nap_axis + vec3(0.04, p.x * 0.37, p.y * -0.18)) * vec3(89.0, 43.0, 82.0));
	float wool_height = tufts * 0.23 + threads * 0.55 + curls * 0.22;

	// Dark, short uninterrupted fibers dominate; the diagonal bands only emerge on the flank.
	float flank = smoothstep(0.18, 0.68, ax) * (1.0 - smoothstep(-0.28, 0.43, p.z));
	float chest_strand = 0.5 + 0.5 * sin(54.5 * p.x + 6.1 * p.y + 13.7 * p.z + 3.3 * n1 + 1.8 * n2);
	float flank_strand = 0.5 + 0.5 * sin(33.7 * (p.y - 0.54 * p.z + 0.29 * ax) + 2.5 * sin(3.1 * p.z + p.y * 3.6) + 4.9 * n1 + 1.5 * n2);
	float narrow = mix(chest_strand, flank_strand, flank);
	float fiber_dye = 0.31 * tufts + 0.25 * pepper + 0.18 * threads + 0.26 * curls;
	float marling = smoothstep(0.32, 0.725, mix(fiber_dye, narrow, 0.12 + flank * 0.136) + (n2 - 0.5) * 0.092);
	vec3 ground = mix(coal.rgb, coffee.rgb, 0.44 + 0.29 * n1 + 0.14 * tufts);
	vec3 chestnut = mix(golden.rgb, oat.rgb, smoothstep(0.55, 0.89, pepper) * 0.66);
	vec3 dyed = mix(ground, chestnut, marling * mix(0.62, 0.69, flank));
	float ambient_occlusion = 1.0;
	if (head) {
		float front = smoothstep(0.24, 0.55, p.z);
		float cheek = wool_gauss(vec2((ax - 0.537) / 0.20, (p.y + 0.185) / 0.43));
		float cap = smoothstep(0.21, 0.66, p.y);
		float snout = smoothstep(0.52, 0.96, p.z);
		float eye_mask = wool_gauss(vec2((ax - 0.389) / 0.189, (p.y - 0.169 - (ax - 0.39) * 0.18) / 0.151)) * front;
		float blaze = wool_gauss(vec2(p.x / (0.189 + 0.038 * n1), (p.y - 0.43) / 0.36)) * front;
		float dorsal_width = 0.175 + 0.046 * wool_gauss(vec2((p.y + 0.40) / 0.39, 0.0)) + (n2 - 0.5) * 0.066;
		float dorsal = wool_gauss(vec2(p.x / dorsal_width, 0.0)) * smoothstep(0.58, 1.045, p.z);
		dyed = mix(ground, chestnut, marling * (0.17 + cheek * (p.x > 0.0 ? 0.57 : 0.31) + snout * 0.034) * (1.0 - cap * 0.80));
		dyed = mix(dyed, mix(coal.rgb, coffee.rgb, 0.11 + tufts * 0.17), max(max(eye_mask * 0.78, blaze * 0.72), dorsal * 0.84));

		// Tan brows sit toward the middle of the forehead and flow down into the dark bridge.
		float uneven = (p.x > 0.0) ? 0.014 : -0.015;
		float brow_y = 0.366 + 0.78 * (ax - 0.244) + uneven;
		float brow = wool_gauss(vec2((ax - 0.247 + uneven) / 0.142, (p.y - brow_y + (n2 - 0.5) * 0.068) / 0.107));
		brow *= smoothstep(0.360, 0.546, p.z) * (0.32 + fiber_dye * 0.72);
		float jowl_rail = 0.242 + 0.062 * wool_gauss(vec2((p.y + 0.54) / 0.32, 0.0)) + uneven;
		float side_tan = wool_gauss(vec2((ax - jowl_rail + (n2 - 0.5) * 0.050) / 0.108, (p.y + 0.422) / 0.509));
		side_tan *= smoothstep(0.46, 0.916, p.z) * (0.29 + 0.83 * fiber_dye) * (p.x > 0.0 ? 0.99 : 0.63);
		float chin = wool_gauss(vec2(p.x / 0.22, (p.y + 0.695) / 0.120)) * smoothstep(0.49, 0.78, p.z) * (1.0 - smoothstep(0.90, 1.11, p.z));
		dyed = mix(dyed, mix(golden.rgb, oat.rgb, 0.34 + fiber_dye * 0.46), max(brow * 0.93, side_tan * 0.94));
		dyed = mix(dyed, mix(coffee.rgb, oat.rgb, 0.08 + fiber_dye * 0.37), chin * 0.57);

		float ear_height = (p.x > 0.0) ? 0.811 : 0.771;
		float t = clamp((p.y - 0.451) / ear_height, 0.0, 1.0);
		float ear_inner = 0.271 + ((p.x > 0.0) ? 0.046 : 0.076) * t;
		float root_inset = (1.0 - smoothstep(0.424, 0.712, p.y)) * 0.191;
		float ear_outer = 0.784 - ((p.x > 0.0) ? 0.401 : 0.367) * t + 0.035 * sin(3.14159 * t) - root_inset;
		float ear_center = (ear_inner + ear_outer) * 0.5;
		float ear_width = (ear_outer - ear_inner) * 0.5;
		float ear_u = (ax - ear_center) / ear_width;
		float dip = 0.052 * sin(3.14159 * t) * (1.0 - min(ear_u * ear_u, 1.0));
		float ear_z = 0.145 - 0.240 * t + 0.28 * (ax - ear_center) - dip - root_inset * 0.28;
		float ear_front = smoothstep(-0.005, 0.050, p.z - ear_z) * smoothstep(0.01, 0.45, felt_normal.z);
		float inside = smoothstep(0.23, 0.51, t) * (1.0 - smoothstep(0.84, 1.0, t)) * (1.0 - smoothstep(0.61, 0.96, abs(ear_u)));
		float warm_fold = wool_gauss(vec2((ear_u - 0.43 + (n2 - 0.5) * 0.18) / 0.34, (t - 0.63) / 0.31));
		vec3 ear_dye = mix(coal.rgb * 0.83, inner_ear.rgb, warm_fold * (0.65 + tufts * 0.31));
		dyed = mix(dyed, ear_dye, ear_front * inside);

		float lip_y = -0.671 + 0.150 * smoothstep(0.271, 0.583, ax) + 0.046 * (1.0 - smoothstep(0.55, 0.91, p.z));
		float lip = (1.0 - smoothstep(0.007, 0.037, abs(p.y - lip_y))) * smoothstep(0.53, 0.69, p.z) * (1.0 - smoothstep(0.82, 0.94, p.z)) * smoothstep(0.30, 0.46, ax);
		float center_seam = (1.0 - smoothstep(0.015, 0.051, ax)) * smoothstep(0.96, 1.13, p.z) * smoothstep(-0.711, -0.59, p.y) * (1.0 - smoothstep(-0.37, -0.26, p.y));
		float lower_mouth = (1.0 - smoothstep(0.042, 0.108, ax)) * smoothstep(0.739, 0.91, p.z) * (1.0 - smoothstep(-0.709, -0.609, p.y));
		float pinholes = 0.0;
		vec2 j = vec2(ax, p.y);
		pinholes += wool_gauss((j - vec2(0.27, -0.386)) / vec2(0.013, 0.010));
		pinholes += wool_gauss((j - vec2(0.31, -0.453)) / vec2(0.012, 0.010));
		pinholes += wool_gauss((j - vec2(0.245, -0.485)) / vec2(0.011, 0.009));
		pinholes *= smoothstep(0.88, 1.08, p.z) * 0.33;
		dyed = mix(dyed, welt.rgb, clamp(max(max(lip * 0.68, center_seam * 0.75), lower_mouth * 0.83) + pinholes, 0.0, 1.0));
		ambient_occlusion -= lip * 0.15 + eye_mask * 0.13 + inside * ear_front * 0.17 + lower_mouth * 0.16;
	} else {
		// The marking in the reference is a narrow, broken cream flash, not a white bib.
		vec2 mark = p.xy + vec2(n2 - 0.5, tufts - 0.5) * 0.057;
		float bib = wool_segment(mark, vec2(0.037, 0.945), vec2(-0.039, 1.287), 0.008, 0.062);
		bib = min(bib, wool_segment(mark, vec2(-0.037, 1.267), vec2(-0.198, 1.301), 0.050, 0.005));
		bib = min(bib, wool_segment(mark, vec2(-0.027, 1.284), vec2(0.093, 1.395), 0.047, 0.005));
		bib = min(bib, wool_segment(mark, vec2(-0.024, 1.297), vec2(-0.054, 1.447), 0.043, 0.006));
		float white = (1.0 - smoothstep(-0.012, 0.028, bib)) * smoothstep(0.31, 0.560, p.z) * smoothstep(-0.12, 0.49, felt_normal.z);
		dyed = mix(dyed, mix(cream.rgb, oat.rgb, 0.13 + tufts * 0.38), white * (0.80 + tufts * 0.20));
		float floor_tuck = 1.0 - smoothstep(0.0, 0.20, p.y);
		ambient_occlusion -= 0.26 * floor_tuck + 0.09 * (1.0 - smoothstep(0.11, 0.51, ax)) * (1.0 - smoothstep(1.10, 1.61, p.y));
	}
	NORMAL = wool_bump(normalize(NORMAL), VERTEX, wool_height, 0.00385);
	float velvet_edge = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	float wool_dye = 0.86 + 0.12 * tufts + 0.20 * threads + 0.09 * curls;
	if (lint) {
		dyed = mix(dyed, oat.rgb, 0.059 + velvet_edge * 0.087 + pepper * 0.077);
	}
	ALBEDO = dyed * wool_dye * (1.0 + velvet_edge * 0.10);
	ROUGHNESS = 0.94;
	SPECULAR = 0.22;
	AO = clamp(ambient_occlusion, 0.60, 1.0);
	AO_LIGHT_AFFECT = 0.32;
	EMISSION = mix(dyed, oat.rgb, 0.13) * (0.025 + velvet_edge * 0.095);
}
