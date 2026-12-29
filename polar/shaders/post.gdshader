shader_type canvas_item;
// Плёночное зерно и виньетка.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float v = smoothstep(0.5, 1.05, length((UV - 0.5) * vec2(1.2, 1.15))) * 0.5;
	float g = hash(floor(UV * vec2(960.0, 540.0)) + floor(TIME * 12.0) * 0.37) - 0.5;
	float ga = abs(g) * 0.075;
	float a = ga + v * (1.0 - ga);
	COLOR = vec4(vec3(step(0.0, g)) * ga / max(a, 0.001), a);
}
