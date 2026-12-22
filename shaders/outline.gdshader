shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
// Contour léger dessiné d'après la profondeur et le relief. L'herbe et le sol (rugosité 1) n'en ont pas.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec4 ink : source_color = vec4(.20, .12, .16, 1.);
uniform float strength = .62;
void vertex() { POSITION = vec4(VERTEX.xy, 1., 1.); }
float lin(vec2 uv, mat4 ip) { float d = textureLod(depth_tex, uv, 0.).r; vec4 v = ip * vec4(0., 0., d, 1.); return -v.z / v.w; }
void fragment() {
	vec2 px = max(1., VIEWPORT_SIZE.y / 1100.) / VIEWPORT_SIZE;
	float c = lin(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec4 nr = textureLod(nr_tex, SCREEN_UV, 0.);
	float soft = step(.93, nr.a);
	float a = lin(SCREEN_UV + vec2(px.x, 0.), INV_PROJECTION_MATRIX), b = lin(SCREEN_UV - vec2(px.x, 0.), INV_PROJECTION_MATRIX);
	float e = lin(SCREEN_UV + vec2(0., px.y), INV_PROJECTION_MATRIX), f = lin(SCREEN_UV - vec2(0., px.y), INV_PROJECTION_MATRIX);
	float lap = max((a + b - 2. * c), (e + f - 2. * c)) / c;
	vec3 n = nr.xyz;
	float nd = max(distance(textureLod(nr_tex, SCREEN_UV + vec2(px.x, 0.), 0.).xyz, n), distance(textureLod(nr_tex, SCREEN_UV + vec2(0., px.y), 0.).xyz, n));
	float line = max(smoothstep(.02, .06, lap), smoothstep(.28, .5, nd) * .7);
	ALBEDO = ink.rgb;
	ALPHA = line * (1. - soft) * strength * (1. - smoothstep(35., 110., c));
}
