shader_type spatial;

uniform sampler2D surface_noise : repeat_enable, filter_linear_mipmap;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 ground = world_position.xz;
	float patches = texture(surface_noise, ground * 0.06).r;
	float grit = texture(surface_noise, ground * 1.8).r;
	float grass_cover = smoothstep(0.05, 0.55, world_position.y + (patches - 0.5) * 0.4);
	vec3 soil = mix(vec3(0.25, 0.23, 0.17), vec3(0.46, 0.41, 0.32), smoothstep(-0.15, 0.27, world_position.y));
	vec3 grass = mix(vec3(0.22, 0.28, 0.14), vec3(0.43, 0.46, 0.24), patches);
	vec3 land = mix(soil, grass, grass_cover);
	vec3 rock_coord = world_position * vec3(0.15, 0.64, 0.15);
	vec3 weights = abs(normalize(world_normal));
	weights /= weights.x + weights.y + weights.z;
	float strata = texture(surface_noise, rock_coord.zy).r * weights.x
		+ texture(surface_noise, rock_coord.xz).r * weights.y
		+ texture(surface_noise, rock_coord.xy).r * weights.z;
	vec3 rock = mix(vec3(0.21, 0.23, 0.23), vec3(0.59, 0.56, 0.49), strata);
	float cliff = (1.0 - smoothstep(0.56, 0.89, weights.y)) * smoothstep(1.0, 3.2, world_position.y);
	cliff = max(cliff, smoothstep(18.0, 35.0, world_position.y) * 0.7);
	float marsh_pool = step(0.01, world_position.x - 26.0)
		* (1.0 - smoothstep(-0.045, 0.03, world_position.y));
	ALBEDO = mix(mix(land, rock, cliff) * mix(0.79, 1.16, grit), vec3(0.16, 0.24, 0.19), marsh_pool);
	ROUGHNESS = mix(0.96, 0.26, marsh_pool);
}
