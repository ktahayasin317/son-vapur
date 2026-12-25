shader_type canvas_item;

// Cinematic navy scrim for the title screen, intro slides and ending screens.
uniform vec3 tint : source_color = vec3(0.018, 0.038, 0.070);
uniform float left_alpha : hint_range(0.0, 1.0) = 0.94;
uniform float bottom_alpha : hint_range(0.0, 1.0) = 0.62;
uniform float top_alpha : hint_range(0.0, 1.0) = 0.30;
uniform float vignette_alpha : hint_range(0.0, 1.0) = 0.42;
uniform float left_reach : hint_range(0.0, 1.0) = 0.68;

void fragment() {
	float left = smoothstep(left_reach, 0.03, UV.x);
	float bottom = smoothstep(0.42, 1.0, UV.y);
	float top = smoothstep(0.22, 0.0, UV.y);
	float vig = smoothstep(0.38, 0.92, distance(UV, vec2(0.5, 0.5)));
	float a = left * left_alpha + bottom * bottom_alpha + top * top_alpha + vig * vignette_alpha;
	a = clamp(a, 0.0, 0.975);
	COLOR = vec4(tint, a);
}
