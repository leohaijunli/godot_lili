shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://materials/textile.gdshaderinc"

uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform float eye_side = 1.0;
uniform vec4 ebony : source_color = vec4(0.067, 0.051, 0.041, 1.0);
uniform vec4 hazel : source_color = vec4(0.197, 0.145, 0.103, 1.0);
uniform vec4 eyelid : source_color = vec4(0.211, 0.173, 0.144, 1.0);
uniform vec4 rim_felt : source_color = vec4(0.145, 0.118, 0.098, 1.0);
uniform vec4 glint_color : source_color = vec4(1.0, 0.949, 0.849, 1.0);

void fragment() {
	vec2 eye = UV * 2.0 - 1.0;
	vec2 g = eye * vec2(1.49, 1.0) - vec2(-eye_side * 0.205, 0.045);
	float r = length(g);
	float theta = atan(g.y, g.x);
	float flecks = 0.5 + 0.5 * sin(31.0 * theta + 3.3 * sin(theta * 17.0) + r * 9.6);
	float iris = smoothstep(0.49, 0.65, r) * (1.0 - smoothstep(0.78, 1.01, r));
	float lower_iris = 0.32 + 0.68 * (1.0 - smoothstep(-0.33, 0.54, eye.y));
	vec3 pigment = mix(ebony.rgb, hazel.rgb, iris * lower_iris * (0.65 + flecks * 0.35));
	float edge = length(vec2(eye.x, sign(eye.y) * pow(abs(eye.y), 0.80)));
	float rim = smoothstep(0.86, 1.0, edge);
	float light_cap = 1.0 - smoothstep(0.048, 0.123, length((g - vec2(-0.205 + eye_side * 0.083, 0.453 - eye_side * 0.078)) * vec2(0.85, 1.22)));
	float soft_cap = wool_gauss((g - vec2(-0.26, 0.415)) / vec2(0.29, 0.16)) * 0.066;
	float counter = (1.0 - smoothstep(0.034, 0.095, length(g - vec2(0.334, 0.250)))) * 0.23;
	float top = mix(0.98 - abs(eye.x) * 0.08, -0.23, blink);
	float bottom = mix(-1.07, -0.23, blink);
	float open_eye = smoothstep(bottom - 0.032, bottom + 0.036, eye.y) * (1.0 - smoothstep(top - 0.034, top + 0.032, eye.y));
	float seam = wool_gauss(vec2(eye.x / 1.09, (eye.y + 0.23) / 0.089)) * smoothstep(0.85, 1.0, blink);
	float skin = wool_noise(vec3(UV * 43.0, 7.0));
	vec3 lid = mix(eyelid.rgb, rim_felt.rgb, clamp(rim * 0.44 + seam * 0.93 + skin * 0.24, 0.0, 1.0));
	ALBEDO = mix(lid, mix(pigment, rim_felt.rgb, rim * 0.93), open_eye);
	SPECULAR = mix(0.14, 0.35, open_eye * (1.0 - rim));
	ROUGHNESS = mix(0.91, 0.36, open_eye * (1.0 - rim));
	EMISSION = (pigment * 0.104 + glint_color.rgb * (light_cap * 0.58 + soft_cap + counter)) * open_eye * (1.0 - rim);
}
