shader_type canvas_item;

// Deep navy radial backdrop with a hint of warm lamplight and paper grain.
uniform vec3 color_center : source_color = vec3(0.043, 0.100, 0.168);
uniform vec3 color_edge : source_color = vec3(0.014, 0.029, 0.055);
uniform vec3 warm : source_color = vec3(0.58, 0.36, 0.17);
uniform float warmth = 0.10;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 p = (UV - vec2(0.42, 0.42)) * vec2(1.0, 1.16);
	float r = length(p);
	vec3 col = mix(color_center, color_edge, smoothstep(0.0, 0.82, r));
	float glow = exp(-r * 3.6) * warmth;
	col += warm * glow;
	float grain = (hash(UV * vec2(1700.0, 1200.0) + fract(TIME * 0.7) * 35.0) - 0.5) * 0.016;
	col += grain;
	COLOR = vec4(col, 1.0);
}
