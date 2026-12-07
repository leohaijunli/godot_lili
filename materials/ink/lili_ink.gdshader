shader_type spatial;
render_mode unshaded;

#include "res://materials/ink/paper.gdshaderinc"

uniform bool head = false;
uniform bool running_limb = false;
uniform vec3 coat_offset = vec3(0.0);
uniform float stride = 0.0;
uniform float lift = 0.0;
uniform sampler2D face_pigment : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 reference_direction = vec3(0.19525, 0.06232, 0.97877);
uniform vec4 inkstone : source_color = vec4(0.291, 0.224, 0.208, 1.0);
uniform vec4 umber : source_color = vec4(0.422, 0.320, 0.270, 1.0);
uniform vec4 chestnut : source_color = vec4(0.674, 0.458, 0.304, 1.0);
uniform vec4 tea_stain : source_color = vec4(0.763, 0.583, 0.408, 1.0);
uniform vec4 biscuit : source_color = vec4(0.924, 0.794, 0.598, 1.0);
uniform vec4 shadow_ink : source_color = vec4(0.225, 0.186, 0.207, 1.0);
uniform vec4 ear_wash : source_color = vec4(0.590, 0.345, 0.285, 1.0);

varying vec3 sculpt;
varying vec3 sculpt_normal;
varying vec3 light_normal;

void vertex() {
	sculpt = VERTEX + coat_offset;
	if (running_limb) {
		float t = clamp(-VERTEX.y / 1.40, 0.0, 1.0);
		VERTEX.z += stride * t * t;
		VERTEX.y += lift * t * (2.0 - t);
		NORMAL = normalize(vec3(NORMAL.x, NORMAL.y + NORMAL.z * stride * 1.42 * t, NORMAL.z));
	}
	sculpt_normal = NORMAL;
	light_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 p = sculpt;
	float x = abs(p.x);
	float grain = paper_tooth(FRAGCOORD.xy);
	float bloom = wash_bloom(p * vec3(4.2, 4.8, 4.2) + 7.32);
	float bleed = wool_noise(p * vec3(13.8, 14.8, 15.6));
	float drag = filtered_wool(vec3((p.x + 0.22 * sin(p.y * 3.6 + p.z * 0.77)) * 46.0, p.y * 13.0 + p.z * 38.0, p.z * 24.0));
	float swept = filtered_wool(vec3((p.x + 0.16 * sin(p.y * 4.0 + p.z * 3.7)) * 70.0, p.y * 18.0 + p.z * 8.5, (p.z + p.x * 0.26) * 52.0));
	float dry = smoothstep(0.53, 0.87, drag);
	float flank = smoothstep(0.11, 0.73, x) * (1.0 - smoothstep(-0.60, 0.40, p.z));
	float ink_flow = mix(p.x * 32.0 + p.y * 11.0 + p.z * 14.0, (p.y - p.z * 0.49 + x * 0.23) * 23.6, flank);
	float filament = 0.5 + 0.5 * sin(ink_flow + bloom * 8.7 + bleed * 2.7 + 0.45 * sin(p.z * 8.7 + p.y * 6.9));
	float dilute = smoothstep(0.30, 0.71, 0.25 * filament + 0.25 * drag + 0.18 * bleed + 0.20 * swept + 0.12 * bloom);
	vec3 dark = mix(inkstone.rgb, umber.rgb, 0.23 + 0.58 * bloom);
	vec3 amber = mix(chestnut.rgb, tea_stain.rgb, 0.25 + bleed * 0.38);
	vec3 pigment = mix(dark, amber, dilute * mix(0.75, 0.81, flank));
	float occlusion = 0.0;
	float reference_mix = 0.0;
	if (head) {
		float front = smoothstep(0.23, 0.57, p.z);
		float cap = smoothstep(0.12, 0.71, p.y);
		float cheek = wool_gauss(vec2((x - 0.535) / 0.20, (p.y + 0.185) / 0.43));
		float eye_smudge = wool_gauss(vec2((x - 0.386) / 0.192, (p.y - 0.183) / 0.135)) * front;
		float crown_smudge = wool_gauss(vec2(p.x / 0.197, (p.y - 0.403) / 0.395)) * front;
		float dorsal = wool_gauss(vec2(p.x / (0.162 + 0.052 * bloom), 0.0)) * smoothstep(0.53, 1.06, p.z);
		pigment = mix(dark, amber, dilute * (0.25 + cheek * (p.x > 0.0 ? 0.57 : 0.40)) * (1.0 - cap * 0.68));
		pigment = mix(pigment, inkstone.rgb * (0.85 + bleed * 0.13), max(max(eye_smudge * 0.68, crown_smudge * 0.77), dorsal * 0.74));

		float skew = p.x > 0.0 ? 0.019 : -0.015;
		float brow_y = 0.363 + 0.72 * (x - 0.246);
		float eyebrow = wool_gauss(vec2((x - 0.247 + skew) / 0.142, (p.y - brow_y + skew + 0.068 * (bleed - 0.5)) / 0.108));
		eyebrow *= smoothstep(0.32, 0.54, p.z) * (0.68 + bloom * 0.35);
		float cheek_x = 0.249 + 0.063 * wool_gauss(vec2((p.y + 0.52) / 0.32, 0.0)) + skew;
		float jowl = wool_gauss(vec2((x - cheek_x + (bleed - 0.5) * 0.058) / 0.107, (p.y + 0.427) / 0.53));
		jowl *= smoothstep(0.47, 0.93, p.z) * (p.x > 0.0 ? 0.89 : 0.67);
		pigment = mix(pigment, mix(chestnut.rgb, tea_stain.rgb, 0.47 + 0.41 * drag), pow(max(eyebrow, jowl), 0.91));

		float ear_h = p.x > 0.0 ? 0.811 : 0.771;
		float t = clamp((p.y - 0.451) / ear_h, 0.0, 1.0);
		float root = (1.0 - smoothstep(0.424, 0.712, p.y)) * 0.191;
		float inside_x = 0.271 + (p.x > 0.0 ? 0.046 : 0.076) * t;
		float outside_x = 0.784 - (p.x > 0.0 ? 0.401 : 0.367) * t + 0.035 * sin(3.14159 * t) - root;
		float ear_u = 2.0 * (x - inside_x) / (outside_x - inside_x) - 1.0;
		float inside = smoothstep(0.22, 0.50, t) * (1.0 - smoothstep(0.87, 1.0, t));
		inside *= smoothstep(-0.03, 0.38, sculpt_normal.z) * (1.0 - smoothstep(0.63, 1.02, abs(ear_u)));
		float fold = wool_gauss(vec2((ear_u - 0.40 + (bleed - 0.5) * 0.25) / 0.36, (t - 0.65) / 0.42));
		pigment = mix(pigment, mix(inkstone.rgb * 0.82, ear_wash.rgb, fold), inside);

		float lip_y = -0.671 + 0.150 * smoothstep(0.271, 0.58, x) + 0.046 * (1.0 - smoothstep(0.55, 0.91, p.z));
		float lip = (1.0 - smoothstep(0.009, 0.037, abs(p.y - lip_y))) * smoothstep(0.53, 0.69, p.z) * (1.0 - smoothstep(0.82, 0.94, p.z)) * smoothstep(0.30, 0.46, x);
		float fold_seam = wool_gauss(vec2(x / 0.025, (p.y + 0.52) / 0.128)) * smoothstep(0.91, 1.13, p.z);
		float notch = (1.0 - smoothstep(0.039, 0.114, x)) * smoothstep(0.73, 0.90, p.z) * (1.0 - smoothstep(-0.72, -0.60, p.y));
		pigment = mix(pigment, shadow_ink.rgb, max(lip * 0.70, max(fold_seam * 0.52, notch * 0.72)));
		occlusion = 0.07 * eye_smudge + 0.10 * notch + inside * 0.04;

		// Calibrated frontal pigment augments the sculpt, not the eye or nose geometry.
		// Its feathered coverage and normal facing suppress any projection onto the back.
		vec4 sample_pigment = texture(face_pigment, UV2);
		float photo_facing = smoothstep(0.05, 0.61, dot(normalize(sculpt_normal), reference_direction));
		float face_front = max(smoothstep(-0.33, 0.32, p.z), smoothstep(0.59, 1.01, p.y) * 0.87);
		reference_mix = 0.94 * sample_pigment.a * photo_facing * face_front;
		pigment = mix(pigment, sample_pigment.rgb, reference_mix);
	} else {
		vec2 bib_pos = p.xy + vec2(bleed - 0.5, drag - 0.5) * 0.054;
		float bib = wool_segment(bib_pos, vec2(0.037, 0.945), vec2(-0.039, 1.287), 0.009, 0.058);
		bib = min(bib, wool_segment(bib_pos, vec2(-0.037, 1.267), vec2(-0.198, 1.301), 0.051, 0.005));
		bib = min(bib, wool_segment(bib_pos, vec2(-0.027, 1.284), vec2(0.093, 1.395), 0.047, 0.005));
		bib = min(bib, wool_segment(bib_pos, vec2(-0.024, 1.297), vec2(-0.054, 1.447), 0.043, 0.005));
		float white = (1.0 - smoothstep(-0.003, 0.031, bib)) * smoothstep(0.31, 0.54, p.z) * smoothstep(-0.13, 0.41, sculpt_normal.z);
		pigment = mix(pigment, mix(tea_stain.rgb, biscuit.rgb, 0.66 + 0.27 * drag), white * 0.95);
		occlusion = (1.0 - smoothstep(0.01, 0.22, p.y)) * 0.18;
	}

	// Three overlapping washes with soft, irregular edges, not a lambert-lit surface.
	float form = 0.5 + 0.5 * dot(normalize(light_normal), normalize(vec3(-0.41, 0.83, 0.53)));
	float bank = (bloom - 0.5) * 0.13 + (bleed - 0.5) * 0.038;
	float middle = smoothstep(0.28, 0.68, form + bank);
	float warm_lift = smoothstep(0.64, 1.0, form + bank);
	vec3 painted = mix(shadow_ink.rgb, pigment, 0.49 + 0.48 * middle - occlusion);
	painted = mix(painted, mix(tea_stain.rgb, pigment, 0.43), warm_lift * (0.28 + bloom * 0.12) * (1.0 - 0.64 * reference_mix));
	float contour = 1.0 - smoothstep(0.03, 0.36, max(dot(normalize(NORMAL), VIEW), 0.0));
	painted = mix(painted, shadow_ink.rgb, contour * (0.14 + 0.18 * bloom));
	ALBEDO = painted * (0.936 + 0.10 * bloom + 0.075 * dry + 1.10 * grain);
}
