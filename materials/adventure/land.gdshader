shader_type spatial;
render_mode unshaded;

#include "res://materials/ink/paper.gdshaderinc"

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz;
	float pigment = wash_bloom(vec3(p * 0.48, 3.8));
	float fiber = wool_noise(vec3(p * vec2(5.6, 2.1), 25.3));
	float grain = paper_tooth(FRAGCOORD.xy);
	float path_center = 0.60 * sin(p.y * 0.24) - 0.37 * sin(p.y * 0.51);
	float path = 1.0 - smoothstep(0.76, 2.06, abs(p.x - path_center) + 0.65 * (pigment - 0.5));
	float round_ground = length((p - vec2(0.14, -11.99)) / vec2(4.67, 4.34)) + (pigment - 0.5) * 0.15;
	float clearing = 1.0 - smoothstep(0.74, 1.22, round_ground);
	float plant_bed = 0.29 + 0.38 * pigment + 0.16 * fiber;
	vec3 paper = vec3(0.951, 0.895, 0.759);
	vec3 grass = mix(vec3(0.661, 0.679, 0.466), vec3(0.830, 0.784, 0.550), plant_bed);
	vec3 soil = mix(vec3(0.812, 0.705, 0.537), vec3(0.911, 0.824, 0.642), pigment);
	vec3 land = mix(grass, soil, max(path * 0.85, clearing * 0.86));
	float edge_wash = smoothstep(5.8, 10.4, abs(p.x) + 1.3 * pigment) + smoothstep(8.2, 11.3, p.y) + (1.0 - smoothstep(-24.5, -19.7, p.y));
	land = mix(land, paper, clamp(edge_wash, 0.0, 0.89));
	float bank = abs(p.y + 3.12 + 0.29 * sin(p.x * 0.47)) - 2.17 - 0.26 * (pigment - 0.5);
	float wet = 1.0 - smoothstep(-0.12, 0.19, bank);
	float sand = exp(-abs(bank - 0.17) * 4.2);
	land = mix(land, vec3(0.843, 0.744, 0.539), sand * 0.55);
	float water_line = 0.5 + 0.5 * sin(p.y * 23.7 + 1.7 * sin(p.x * 1.51 - TIME * 0.64) + fiber * 1.3 - TIME * 0.85);
	float current = smoothstep(0.82, 0.99, water_line) * smoothstep(0.48, 0.76, wool_noise(vec3(p * vec2(1.15, 3.8) + vec2(TIME * 0.13, 0), 19.0)));
	float shallows = smoothstep(-1.25, -0.14, bank);
	vec3 water = mix(vec3(0.354, 0.524, 0.483), vec3(0.633, 0.707, 0.579), shallows * 0.44 + pigment * 0.42);
	water = mix(water, vec3(0.890, 0.891, 0.701), current * 0.36 + exp(-abs(bank + 0.22) * 13.8) * (0.13 + fiber * 0.25));
	water *= 1.0 - 0.17 * wool_gauss((p - vec2(0.17, -3.11)) / vec2(1.35, 2.57));
	ALBEDO = mix(land, water, wet) * (0.943 + pigment * 0.095 + 0.048 * fiber + grain * 0.81);
}
