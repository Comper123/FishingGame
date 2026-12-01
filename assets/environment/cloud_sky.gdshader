shader_type sky;

uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;
uniform vec4 zenith : source_color = vec4(0.29, 0.50, 0.71, 1.0);
uniform vec4 horizon : source_color = vec4(0.70, 0.79, 0.83, 1.0);
uniform vec4 cloud_light : source_color = vec4(0.95, 0.95, 0.91, 1.0);
uniform vec4 cloud_shadow : source_color = vec4(0.57, 0.64, 0.70, 1.0);
uniform float cloud_threshold = 0.49;
uniform vec2 cloud_offset = vec2(0.17, 0.37);

void sky() {
	float elevation = max(EYEDIR.y, 0.0);
	vec3 sky_color = mix(horizon.rgb, zenith.rgb, pow(elevation, 0.55));
	vec2 cloud_plane = EYEDIR.xz / (elevation + 0.18) * 0.24 + cloud_offset;
	float body = texture(cloud_noise, cloud_plane).r;
	float detail = texture(cloud_noise, cloud_plane * 2.8 + vec2(0.32, 0.14)).r;
	float cloud = body * 0.8 + detail * 0.2;
	float opacity = smoothstep(cloud_threshold, cloud_threshold + 0.12, cloud);
	opacity *= smoothstep(0.02, 0.21, elevation);
	vec3 lit_cloud = mix(cloud_shadow.rgb, cloud_light.rgb, smoothstep(0.42, 0.67, cloud));
	COLOR = mix(sky_color, lit_cloud, opacity * 0.93);
}
