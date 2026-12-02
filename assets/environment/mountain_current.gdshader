shader_type spatial;
render_mode blend_mix, depth_prepass_alpha;

varying vec3 world_position;
varying float normalized_depth;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normalized_depth = COLOR.r;
}

void fragment() {
	float depth = clamp(normalized_depth, 0.0, 1.0);
	vec3 channel = mix(vec3(0.075, 0.21, 0.23), vec3(0.043, 0.15, 0.19), depth);
	float current = world_position.z - TIME * mix(0.67, 1.9, depth);
	float wake = sin(world_position.x * 2.8 + current * 4.7);
	float ripple = sin(world_position.x * 6.1 - current * 3.3);
	vec3 slope = vec3(wake * 0.037, 0.0, ripple * 0.029);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope, 0.0)).xyz);
	ALBEDO = channel + (wake + ripple) * 0.009;
	ROUGHNESS = mix(0.23, 0.14, depth);
	SPECULAR = 0.52;
	ALPHA = mix(0.80, 0.97, depth);
}
