shader_type sky;

// Analytic dusk: no textures, samples, time dependency, or volumetric passes.
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 roof = vec3(0.021, 0.042, 0.096);
	vec3 blue = vec3(0.082, 0.156, 0.26);
	vec3 horizon = vec3(0.44, 0.265, 0.229);
	vec3 base = mix(horizon, blue, smoothstep(0.008, 0.25, h));
	base = mix(base, roof, smoothstep(0.2, 0.8, h));
	vec3 sun_direction = normalize(vec3(-0.48, 0.14, -0.91));
	float facing = max(dot(d, sun_direction), 0.0);
	float halo = pow(facing, 13.0) * (1.0 - smoothstep(0.08, 0.48, h));
	float disc = smoothstep(0.99855, 0.99930, facing) * 0.46;
	// Broad, static haze bands subtly break up the horizon above the skyline.
	float strata = sin(81.0 * h + 4.7 * d.x) + 0.5 * sin(28.0 * h - 6.0 * d.z);
	float clouds = smoothstep(0.45, 1.45, strata) * smoothstep(0.07, 0.16, h) * (1.0 - smoothstep(0.19, 0.34, h));
	COLOR = base + vec3(0.45, 0.18, 0.052) * (halo * 0.36 + disc) + vec3(0.095, 0.057, 0.062) * clouds;
}
