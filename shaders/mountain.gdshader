shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
varying float h;
varying vec3 dir;
varying float ang;
void vertex() { h = UV.y; ang = UV.x; dir = normalize((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD); }
void fragment() {
	float layer = COLOR.r;
	vec3 haze = sky_gradient(normalize(vec3(dir.x, .02, dir.z)));
	vec3 body = mix(g_mid.rgb * .55 + g_zenith.rgb * .35, g_zenith.rgb * .62 + g_cloud_dark.rgb * .18, layer);
	float ridge = smoothstep(.45, .62, vnoise(vec2(ang * 260., h * 5. - ang * 90.)));
	body *= 1. - ridge * .07;
	ALBEDO = mix(haze, body, smoothstep(-.05, .95, h) * mix(.55, .80, layer));
}
