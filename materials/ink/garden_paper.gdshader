shader_type spatial;
render_mode unshaded;

#include "res://materials/ink/paper.gdshaderinc"

uniform vec4 pulp : source_color = vec4(0.946, 0.876, 0.744, 1.0);
uniform vec4 ivory : source_color = vec4(0.995, 0.956, 0.856, 1.0);
uniform vec4 peach : source_color = vec4(0.932, 0.678, 0.414, 1.0);
uniform vec4 ochre : source_color = vec4(0.757, 0.586, 0.362, 1.0);
uniform vec4 clay : source_color = vec4(0.671, 0.457, 0.366, 1.0);
uniform vec4 distant : source_color = vec4(0.710, 0.595, 0.541, 1.0);
uniform vec4 sage : source_color = vec4(0.624, 0.633, 0.427, 1.0);
uniform vec4 reed : source_color = vec4(0.482, 0.478, 0.291, 1.0);
uniform vec4 shade : source_color = vec4(0.415, 0.335, 0.268, 1.0);

varying vec3 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// A small broken, pressure-tapered stroke for distant birds.
float wing(vec2 p, vec2 origin, float scale, float tilt) {
	p = (p - origin) / scale;
	float y = p.y + tilt * p.x;
	float curve = -0.19 * sin(min(abs(p.x), 1.0) * 2.2) + abs(p.x) * 0.041;
	float edge = 1.0 - smoothstep(0.52, 0.99, abs(p.x));
	return (1.0 - smoothstep(0.020 * edge, 0.107 * edge + 0.008, abs(y - curve))) * edge;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float portrait = 1.0 - smoothstep(0.97, 1.40, aspect);
	vec2 p = uv * vec2(aspect, 1.0);
	float paper_texture = paper_tooth(FRAGCOORD.xy);
	float wash = wash_bloom(vec3(p * 5.3, 9.1));
	float dry = wool_noise(vec3(p * vec2(37.0, 84.0), 6.5));
	float margin = wool_gauss((uv - vec2(0.39, 0.33)) / vec2(0.64, 0.74));
	vec3 paper = mix(pulp.rgb, ivory.rgb, 0.18 + 0.74 * margin + wash * 0.08);
	float sun_x = mix(0.797, 0.765, portrait);
	vec2 sun_uv = p - vec2(sun_x * aspect, mix(0.269, 0.249, portrait));
	float halo = wool_gauss(sun_uv / vec2(0.224, 0.168)) * (0.19 + wash * 0.20);
	paper = mix(paper, peach.rgb, halo);
	float sun_wobble = (wool_noise(vec3(sun_uv * 91.0, 15.0)) - 0.5) * 0.0057;
	float ring = length(sun_uv) - 0.109 + sun_wobble;
	float sun = pigment_bank(ring, 0.005, 0.38) * (0.77 - 0.34 * smoothstep(-0.08, 0.124, sun_uv.y));
	float brush = wool_noise(vec3(sun_uv * vec2(13.0, 60.0), 6.0));
	paper = mix(paper, mix(peach.rgb, ochre.rgb, 0.11 + 0.18 * brush), sun * (0.84 + 0.21 * brush));

	// The landscape is arranged like a wash on the page; the foot shadows and plants are spatial.
	float right = smoothstep(0.34 - portrait * 0.16, 0.75 - portrait * 0.15, uv.x);
	float top_far = 0.566 - 0.160 * wool_gauss(vec2((uv.x - 0.905) / 0.107, 0.0));
	top_far -= 0.092 * wool_gauss(vec2((uv.x - 0.743) / 0.14, 0.0)) + 0.029 * sin(9.2 * uv.x + 2.08);
	float far_rim = top_far - uv.y + (wash - 0.5) * 0.038 + (dry - 0.5) * 0.008;
	float far_hills = pigment_bank(far_rim, 0.024, 0.27) * (1.0 - smoothstep(0.51, 0.74, uv.y));
	paper = mix(paper, mix(distant.rgb, clay.rgb, 0.11 + 0.23 * wash), far_hills * (0.15 + 0.27 * right) * (0.77 + 0.42 * wash));
	float mid_height = 0.663 - 0.097 * wool_gauss(vec2((uv.x - 0.879) / 0.161, 0.0)) - 0.067 * wool_gauss(vec2((uv.x - 1.08) / 0.09, 0.0));
	float mid_rim = mid_height - uv.y + (wash - 0.5) * 0.069 + (dry - 0.5) * 0.013;
	float middle = pigment_bank(mid_rim, 0.017, 0.32) * (1.0 - smoothstep(0.625, 0.79, uv.y));
	paper = mix(paper, mix(sage.rgb, distant.rgb, wash * 0.43), middle * 0.54 * right * (0.72 + wash * 0.52));
	float left_mist = wool_gauss((uv - vec2(0.053, 0.667)) / vec2(0.24, 0.061 + wash * 0.035));
	paper = mix(paper, ochre.rgb, left_mist * (0.12 + dry * 0.06));

	float birds = wing(p, vec2(aspect * (sun_x + 0.103), 0.352), 0.011, -0.125);
	birds += wing(p, vec2(aspect * (sun_x + 0.149), 0.323), 0.0074, 0.20);
	birds += wing(p, vec2(aspect * (sun_x + 0.126), 0.371), 0.0063, -0.10);
	paper = mix(paper, mix(reed.rgb, clay.rgb, 0.58), birds * 0.69);

	vec2 q = ground.xz;
	float soil_wash = wash_bloom(vec3(q * 2.19, 17.1));
	float ground_fade = smoothstep(0.59, 0.99, uv.y) * (0.07 + 0.12 * right) * (0.73 + 0.49 * wash);
	paper = mix(paper, ochre.rgb, ground_fade);
	float brush_ground = length((q - vec2(0.05, -0.29)) / vec2(2.39, 1.27)) - 0.96 + (soil_wash - 0.5) * 0.32;
	float clay_pool = pigment_bank(brush_ground, 0.35, 0.24) * (0.25 + 0.32 * soil_wash);
	paper = mix(paper, mix(ochre.rgb, clay.rgb, 0.27 + 0.19 * soil_wash), clay_pool * 0.59);
	float open_path = wool_gauss(vec2((q.x + 0.48 + q.y * 0.19 + 0.32 * sin(q.y * 1.44)) / 1.14, (q.y - 0.80) / 2.30));
	paper = mix(paper, ivory.rgb, open_path * (0.17 + wash * 0.17));
	float near_grain = wool_noise(vec3(q * vec2(22.0, 12.0), 7.6));
	float sediment = (smoothstep(0.64, 0.89, near_grain) * 0.18 + (soil_wash - 0.5) * 0.10) * clay_pool;
	paper = mix(paper, ochre.rgb, max(0.0, sediment));

	float fore = wool_gauss((vec2(abs(q.x), q.y) - vec2(0.44, 0.75)) / vec2(0.233, 0.239));
	float seat = wool_gauss((q - vec2(0.06, -0.66)) / vec2(0.89, 0.68));
	float long_shadow = wool_gauss((q - vec2(0.61, -0.80)) / vec2(1.26, 0.81));
	float hind = wool_gauss((vec2(abs(q.x), q.y) - vec2(0.67, -0.27)) / vec2(0.272, 0.429));
	float contact = min(0.79, 0.43 * fore + 0.19 * hind + 0.21 * seat + 0.22 * long_shadow);
	paper = mix(paper, shade.rgb, contact * (0.89 + 0.21 * soil_wash));
	ALBEDO = paper * (0.981 + paper_texture * 0.78 + 0.038 * wash);
}
