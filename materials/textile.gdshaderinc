// World-scale 3D grain. Derivative filtering keeps wool from crawling during an orbit.
float wool_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float wool_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(wool_hash(cell), wool_hash(cell + vec3(1, 0, 0)), f.x),
			mix(wool_hash(cell + vec3(0, 1, 0)), wool_hash(cell + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(wool_hash(cell + vec3(0, 0, 1)), wool_hash(cell + vec3(1, 0, 1)), f.x),
			mix(wool_hash(cell + vec3(0, 1, 1)), wool_hash(cell + vec3(1, 1, 1)), f.x), f.y), f.z
	);
}

float filtered_wool(vec3 p) {
	float footprint = max(length(dFdx(p)), length(dFdy(p)));
	return mix(wool_noise(p), 0.5, smoothstep(0.44, 1.37, footprint));
}

vec3 wool_bump(vec3 normal, vec3 view_pos, float height, float strength) {
	vec3 dx = dFdx(view_pos);
	vec3 dy = dFdy(view_pos);
	vec3 u = cross(dy, normal);
	vec3 v = cross(normal, dx);
	float det = dot(dx, u);
	vec3 grad = dFdx(height) * u + dFdy(height) * v;
	return normalize(normal - sign(det) * strength * grad / max(abs(det), 0.0000004));
}

float wool_gauss(vec2 p) {
	return exp(-dot(p, p));
}

float wool_segment(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * h) - mix(ra, rb, h);
}
