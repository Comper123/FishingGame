shader_type spatial;

uniform sampler2D surface_noise : repeat_enable, filter_linear_mipmap;
uniform vec4 grass_dark : source_color = vec4(0.20, 0.27, 0.12, 1.0);
uniform vec4 grass_light : source_color = vec4(0.42, 0.46, 0.24, 1.0);
uniform vec4 dry_soil : source_color = vec4(0.44, 0.37, 0.27, 1.0);
uniform vec4 wet_soil : source_color = vec4(0.25, 0.23, 0.18, 1.0);
uniform float water_level = 0.06;

varying vec3 ground_position;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 ground = ground_position.xz;
	float patches = texture(surface_noise, ground * 0.045).r;
	float clumps = texture(surface_noise, ground * 0.42 + vec2(0.28, 0.11)).r;
	float grains = texture(surface_noise, ground * 2.4).r;
	float height = ground_position.y - water_level + (patches - 0.5) * 0.17;

	vec3 grass = mix(grass_dark.rgb, grass_light.rgb, smoothstep(0.28, 0.72, patches * 0.55 + clumps * 0.45));
	vec3 soil = mix(wet_soil.rgb, dry_soil.rgb, smoothstep(-0.2, 0.13, height));
	float cover = smoothstep(0.025, 0.21, height + (clumps - 0.5) * 0.16);
	float bare_patches = smoothstep(0.29, 0.47, patches + clumps * 0.12);
	ALBEDO = mix(soil, grass, cover * bare_patches) * mix(0.70, 1.24, grains);
	ROUGHNESS = mix(0.76, 0.97, smoothstep(-0.15, 0.15, height));
}
