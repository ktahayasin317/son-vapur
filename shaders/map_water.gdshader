shader_type canvas_item;

// Animated glints on the teal water of the Bosphorus Atlas plan, plus a gentle
// cartographic grade. Land, labels and warm buildings are left intact.
uniform float glint_strength = 0.23;
uniform float vignette_strength = 0.20;
uniform float grain_strength = 0.022;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	vec4 c = texture(TEXTURE, uv);

	// Water in the plan is blue-teal and always has b clearly above r.
	float water = smoothstep(0.015, 0.095, c.b - c.r * 1.12);
	water *= smoothstep(0.0, 0.06, c.b - c.g * 0.55);
	water *= smoothstep(0.05, 0.16, c.b);

	vec2 guv = uv * vec2(120.0, 96.0);
	float n1 = noise(guv * 0.50 + vec2(TIME * 0.095, TIME * 0.032));
	float n2 = noise(guv * 1.30 - vec2(TIME * 0.150, TIME * 0.058));
	float glint = smoothstep(0.63, 0.92, n1 * 0.64 + n2 * 0.46) * water * glint_strength;
	c.rgb += vec3(0.60, 0.83, 0.97) * glint;

	// A few slow warm reflections from the shore lights.
	float warm_noise = noise(uv * vec2(42.0, 33.0) + vec2(TIME * 0.021, -TIME * 0.014));
	float warm = smoothstep(0.72, 0.95, warm_noise) * water * 0.045;
	c.rgb += vec3(0.96, 0.72, 0.42) * warm;

	// Soft darkening at the edges; the brass frame in the UI finishes it off.
	float vig = smoothstep(0.42, 0.86, distance(uv, vec2(0.5, 0.52)));
	c.rgb *= mix(1.0, 1.0 - vignette_strength, vig);

	float grain = (hash(uv * vec2(1800.0, 1600.0) + fract(TIME * 0.8) * 37.0) - 0.5) * grain_strength;
	c.rgb += vec3(grain);
	COLOR = c;
}
