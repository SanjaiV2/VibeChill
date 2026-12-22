shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap;
instance uniform vec4 region = vec4(0., 0., 1., 1.);
instance uniform float haze = 0.;
instance uniform float alpha = 1.;
varying vec3 vdir;
void vertex() { vdir = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD; }
void fragment() {
	vec4 t = texture(atlas, region.xy + UV * region.zw);
	vec3 d = normalize(vdir);
	vec3 right = normalize(cross(d, vec3(0., 1., 0.)));
	float side = dot(g_sun_dir, right);
	float front = dot(g_sun_dir, d);
	float l = mix(t.g, t.r, smoothstep(-.6, .6, side));
	l = mix(l, t.b * .8, smoothstep(.55, 1., front) * .5);
	// Trois tons de gouache, bords légèrement fondus
	float a1 = smoothstep(.16, .24, l), a2 = smoothstep(.42, .54, l);
	vec3 mid = mix(g_cloud_dark.rgb, g_cloud_lit.rgb, .5);
	vec3 col = mix(g_cloud_dark.rgb, mid, a1 * .75 + l * .25);
	col = mix(col, g_cloud_lit.rgb, a2);
	// Liseré doré quand le soleil est derrière
	float edge = (1. - smoothstep(.45, 1., t.a)) * smoothstep(.5, 1., front);
	col += g_sun_col.rgb * edge * .42 * (1. - g_night);
	col = mix(col, sky_gradient(d), haze + (1. - haze) * .75 * (1. - smoothstep(.0, .13, d.y)));
	ALBEDO = col;
	ALPHA = smoothstep(.06, .75, t.a) * alpha;
}
