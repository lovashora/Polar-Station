shader_type canvas_item;
// Станция без света: мышь работает фонариком.
uniform vec2 mouse = vec2(960.0, 540.0);

void fragment() {
	float flick = 1.0 + 0.025 * sin(TIME * 23.0) * sin(TIME * 7.0);
	float light = smoothstep(450.0 * flick, 110.0, distance(UV * vec2(1920.0, 1080.0), mouse));
	COLOR = vec4(mix(vec3(0.01, 0.025, 0.07), vec3(1.0, 0.78, 0.42), light * 0.35), mix(0.91, 0.07, light));
}
