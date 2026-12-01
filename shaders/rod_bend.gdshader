shader_type spatial;

uniform float rod_length = 4.5;
uniform vec2 bend_offset = vec2(0.0, 0.0);
uniform vec4 rod_color : source_color = vec4(0.10, 0.12, 0.11, 1.0);

void vertex() {
	float along_rod = clamp(
		(VERTEX.y + rod_length * 0.5) / rod_length,
		0.0,
		1.0
	);

	float curve = along_rod * along_rod;

	VERTEX.x += bend_offset.x * curve;
	VERTEX.z += bend_offset.y * curve;
}

void fragment() {
	ALBEDO = rod_color.rgb;
	ROUGHNESS = 0.38;
	METALLIC = 0.05;
}