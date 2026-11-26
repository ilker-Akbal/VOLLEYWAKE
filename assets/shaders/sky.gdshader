shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 uv = UV;
	float halo = exp(-5.0 * length((uv - vec2(0.53, 0.46)) * vec2(1.05, 0.88)));
	float horizon = exp(-9.0 * abs(uv.y - 0.51 - 0.11 * uv.x));
	vec3 sky = mix(vec3(0.025, 0.052, 0.086), vec3(0.052, 0.155, 0.196), halo);
	sky += vec3(0.004, 0.010, 0.013) * horizon;
	float grain = fract(sin(dot(mod(FRAGCOORD.xy, 127.0), vec2(19.47, 41.31))) * 4375.3);
	COLOR = vec4(sky + (grain - 0.5) * 0.013, 1.0);
}
