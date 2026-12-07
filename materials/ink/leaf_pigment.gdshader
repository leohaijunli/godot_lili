shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://materials/ink/paper.gdshaderinc"

varying vec3 leaf_pos;

void vertex() {
	leaf_pos = VERTEX;
}

void fragment() {
	float tooth = paper_tooth(FRAGCOORD.xy);
	float pigment = wash_bloom(leaf_pos * 40.0 + 7.37);
	float edges = smoothstep(0.63, 1.0, abs(UV.x - 0.5) * 2.0);
	float spine = (1.0 - smoothstep(0.005, 0.055, abs(UV.x - 0.5))) * smoothstep(0.06, 0.20, UV.y) * (1.0 - smoothstep(0.55, 0.94, UV.y));
	ALBEDO = COLOR.rgb * (0.88 + 0.25 * pigment - 0.13 * edges + 0.12 * spine + tooth * 0.64);
}
