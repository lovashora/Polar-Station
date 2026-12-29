shader_type canvas_item;
// Падающий снег в пять планов с порывами ветра и позёмкой у земли.
uniform float storm = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * vec2(1920.0, 1080.0);
	float gust = sin(TIME * 0.31) * 0.6 + sin(TIME * 0.83) * 0.4;
	float a = 0.0;
	for (int l = 0; l < 5; l++) {
		float k = float(l) / 4.0;
		float cell = mix(38.0, 210.0, k * k);
		float speed = mix(32.0, 190.0, k) * (1.0 + storm * 1.6);
		vec2 q = px;
		q.x += TIME * (speed * (0.35 + storm * 2.6)) + gust * mix(20.0, 90.0, k);
		q.y -= TIME * speed;
		vec2 id = floor(q / cell);
		vec2 off = vec2(hash(id + float(l)), hash(id + float(l) + 7.3));
		off.x += sin(TIME * (0.7 + off.y) + off.x * 6.28) * 0.12;
		vec2 d = fract(q / cell) - (0.2 + off * 0.6);
		float r = mix(1.5, 8.5, k) * (0.6 + hash(id + 3.1) * 0.6);
		float soft = mix(1.0, 6.0, k * k);
		a += smoothstep(r + soft, r - soft * 0.5, length(d * cell)) * step(0.55 - storm * 0.5, hash(id + 1.7)) * mix(0.75, 0.45, k);
	}
	float ground = smoothstep(0.68, 0.98, UV.y);
	float drift = noise(vec2(px.x / 260.0 + TIME * (1.1 + storm * 3.0), px.y / 17.0)) * noise(vec2(px.x / 90.0 + TIME * 2.3, px.y / 34.0));
	a += smoothstep(0.32, 0.75, drift) * ground * (0.45 + storm * 0.3);
	a += storm * 0.3 * noise(vec2(px.x / 420.0 + TIME * 1.9, px.y / 120.0));
	COLOR = vec4(0.94, 0.97, 1.0, clamp(a, 0.0, 0.92));
}
