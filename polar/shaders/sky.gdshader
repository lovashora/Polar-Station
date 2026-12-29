shader_type canvas_item;
// Полярная ночь: звёзды, сияние, сугробы, снег и переплёт окна.
uniform vec2 size_px = vec2(432.0, 342.0);
uniform float mullions = 1.0;
uniform float hills = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float asp = size_px.x / size_px.y;
	vec2 uv = UV;
	vec3 col = mix(vec3(0.03, 0.05, 0.13), vec3(0.13, 0.25, 0.40), uv.y);
	vec2 st = floor(uv * size_px / 3.0);
	col += step(0.996, hash(st)) * (0.4 + 0.4 * sin(TIME * 2.0 + hash(st + 1.0) * 20.0)) * (1.0 - uv.y);
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float y = 0.16 + 0.11 * k + 0.22 * noise(vec2(uv.x * asp * 1.7 + TIME * 0.04 * (k + 1.0), k * 7.0));
		float d = uv.y - y;
		float band = d < 0.0 ? exp(d * 11.0) : exp(-d * 60.0);
		float rays = noise(vec2(uv.x * asp * 34.0 + k * 13.0, TIME * 0.35));
		col += mix(vec3(0.12, 0.85, 0.5), vec3(0.35, 0.4, 0.9), k / 2.0) * band * (0.25 + 0.75 * rays) * 0.3;
	}
	if (hills > 0.5) {
		float h = 0.76 - 0.07 * sin(uv.x * 3.2 + 0.6) - 0.02 * noise(vec2(uv.x * 9.0, 1.0));
		if (uv.y > h) col = mix(vec3(0.66, 0.77, 0.87), vec3(0.36, 0.50, 0.70), (uv.y - h) * 3.5);
	}
	for (int l = 0; l < 3; l++) {
		float k = float(l);
		vec2 g = uv * vec2(asp, 1.0) * (7.0 + 6.0 * k);
		g += vec2(TIME * 0.35 + sin(TIME * 0.6 + k) * 0.4, -TIME * (0.7 + 0.25 * k));
		vec2 id = floor(g);
		vec2 off = (vec2(hash(id), hash(id + 7.3)) - 0.5) * 0.7;
		float r = 0.05 + 0.04 * hash(id + 2.0);
		col += smoothstep(r, 0.0, length(fract(g) - 0.5 - off)) * step(0.55, hash(id + 3.1)) * 0.75;
	}
	if (mullions > 0.5) {
		vec2 e = min(uv, 1.0 - uv) * size_px;
		float frost = smoothstep(95.0, 0.0, length(e)) + smoothstep(22.0, 0.0, e.y) * 0.3;
		col = mix(col, vec3(0.86, 0.93, 0.98), clamp(frost * (0.65 + 0.3 * noise(uv * size_px / 22.0)), 0.0, 0.8));
		float bar = max(step(abs(uv.x - 0.5) * size_px.x, size_px.x * 0.022), step(abs(uv.y - 0.34) * size_px.y, size_px.y * 0.018));
		col = mix(col, vec3(0.90, 0.87, 0.76), bar);
	}
	COLOR = vec4(col, 1.0);
}
