shader_type spatial;

uniform sampler2D surface_noise : repeat_enable, filter_linear_mipmap;
uniform vec4 wood_color : source_color = vec4(0.47, 0.34, 0.23, 1.0);
uniform vec3 grain_axis = vec3(1.0, 0.0, 0.0);
uniform vec3 seam_axis = vec3(0.0, 0.0, 1.0);
uniform float board_width : hint_range(0.0, 1.0) = 0.0;
varying vec3 mesh_position;
varying vec3 mesh_normal;

void vertex() {
	mesh_position = VERTEX;
	mesh_normal = NORMAL;
}

void fragment() {
	float along = dot(mesh_position, grain_axis);
	vec3 across_axes = abs(cross(grain_axis, vec3(0.0, 1.0, 0.0)));
	float across = dot(mesh_position, across_axes) + mesh_position.y;
	vec3 normal = normalize(mesh_normal);
	float end_grain = abs(dot(normal, grain_axis));
	float grain = texture(surface_noise, vec2(along * 0.27 + mesh_position.y * end_grain,
		across * 5.0 + mesh_position.x * end_grain)).r;
	float weathering = texture(surface_noise, vec2(along * 0.44, across * 0.56)).r;
	float board = 1.0;
	if (board_width > 0.0) {
		float offset = dot(mesh_position, seam_axis) / board_width;
		float gap = min(fract(offset), 1.0 - fract(offset));
		float edge = max(fwidth(offset), 0.013);
		float seam = smoothstep(0.013 - edge, 0.033 + edge, gap);
		seam = mix(seam, 0.94, smoothstep(0.08, 0.5, edge));
		float variation = fract(sin(floor(offset) * 42.37) * 1538.29);
		board = mix(seam * mix(0.15, 1.0, seam) * mix(0.82, 1.12, variation),
			1.0, abs(dot(normal, seam_axis)));
	}
	ALBEDO = wood_color.rgb * mix(0.50, 1.38, grain) * mix(0.77, 1.15, weathering) * board;
	ROUGHNESS = 0.88;
}
