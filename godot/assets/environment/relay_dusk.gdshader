shader_type sky;

void sky() {
	vec3 direction = EYEDIR;
	float rise = pow(clamp(direction.y * 1.55, 0.0, 1.0), 0.7);
	vec3 horizon = vec3(0.37, 0.39, 0.48);
	vec3 overhead = vec3(0.047, 0.062, 0.13);
	vec3 dusk = mix(horizon, overhead, rise);
	vec3 lamp_direction = normalize(vec3(-0.53, 0.22, -0.82));
	float separation = max(dot(direction, lamp_direction), 0.0);
	float glow = pow(separation, 19.0) * 0.36;
	float sun = smoothstep(0.9988, 0.99955, separation) * 0.4;
	float haze = exp(-abs(direction.y - 0.055) * 9.0) * 0.17;
	COLOR = dusk + vec3(0.92, 0.54, 0.33) * (glow + sun + haze);
}
