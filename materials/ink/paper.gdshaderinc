#include "res://materials/textile.gdshaderinc"

// Fine, irregular cellulose grain over broad pigment blooms.
float paper_tooth(vec2 pixels) {
	float fibre = wool_noise(vec3(pixels * vec2(0.24, 0.74), 11.9));
	float grain = wool_hash(vec3(floor(pixels), 8.02));
	return (fibre - 0.5) * 0.052 + (grain - 0.5) * 0.047;
}

float wash_bloom(vec3 p) {
	return 0.60 * wool_noise(p) + 0.26 * wool_noise(p * 2.73 + 5.9) + 0.14 * wool_noise(p * 9.43);
}

float pigment_bank(float d, float feather, float pooling) {
	return (1.0 - smoothstep(-feather, feather, d)) * (1.0 + pooling * exp(-abs(d) / feather));
}
