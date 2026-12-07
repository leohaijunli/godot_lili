shader_type spatial;
render_mode unshaded;

#include "res://materials/ink/paper.gdshaderinc"

uniform float eye_side = 1.0;
uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform vec4 obsidian : source_color = vec4(0.121, 0.093, 0.102, 1.0);
uniform vec4 sienna : source_color = vec4(0.415, 0.278, 0.190, 1.0);
uniform vec4 eyelid : source_color = vec4(0.281, 0.209, 0.183, 1.0);
uniform vec4 cream_point : source_color = vec4(0.952, 0.859, 0.658, 1.0);

void fragment() {
	vec2 eye = UV * 2.0 - 1.0;
	vec2 g = eye * vec2(1.49, 1.0) + vec2(eye_side * 0.21, -0.039);
	float r = length(g);
	float brush = wool_noise(vec3(UV * 17.0, 4.0));
	float amber = smoothstep(0.47, 0.61, r) * (1.0 - smoothstep(0.77, 0.99, r));
	amber *= (1.0 - smoothstep(-0.54, 0.40, eye.y)) * (0.75 + brush * 0.32);
	vec3 darkest = mix(obsidian.rgb, sienna.rgb, amber * 0.77);
	float lid_edge = smoothstep(0.86, 1.02, length(vec2(eye.x, pow(abs(eye.y), 0.79))));
	vec2 highlight_at = vec2(-0.220 + eye_side * 0.084, 0.389 - eye_side * 0.071);
	float point = 1.0 - smoothstep(0.086, 0.151, length((g - highlight_at) * vec2(0.86, 1.19)) + 0.028 * (brush - 0.5));
	float tiny = (1.0 - smoothstep(0.032, 0.080, length(g - vec2(0.268, 0.216)))) * 0.41;
	darkest = mix(darkest, cream_point.rgb, clamp(point * 0.86 + tiny, 0.0, 1.0));
	float top = mix(0.97 - abs(eye.x) * 0.09, -0.20, blink);
	float bottom = mix(-1.05, -0.20, blink);
	float awake = smoothstep(bottom - 0.031, bottom + 0.037, eye.y) * (1.0 - smoothstep(top - 0.028, top + 0.047, eye.y));
	float seam = wool_gauss(vec2(eye.x / 0.98, (eye.y + 0.20) / 0.082)) * smoothstep(0.84, 1.0, blink);
	vec3 skin = mix(eyelid.rgb, obsidian.rgb, seam * 0.71 + lid_edge * 0.21);
	ALBEDO = mix(skin, mix(darkest, eyelid.rgb * 0.80, lid_edge * 0.71), awake) * (1.0 + 0.37 * paper_tooth(FRAGCOORD.xy));
}
