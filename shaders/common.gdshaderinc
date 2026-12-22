// Bruits et couleurs partagés : le sol et l'herbe doivent avoir exactement la même teinte.
global uniform vec3 g_sun_dir;
global uniform vec4 g_sun_col : source_color;
global uniform vec4 g_zenith : source_color;
global uniform vec4 g_mid : source_color;
global uniform vec4 g_horizon : source_color;
global uniform vec4 g_cloud_lit : source_color;
global uniform vec4 g_cloud_dark : source_color;
global uniform float g_night;
global uniform float g_wet;
global uniform float g_rain;
global uniform float g_wind;
global uniform vec3 g_player;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
vec3 srgb(vec3 c) { return pow(c, vec3(2.2)); }

vec3 grass_tint(vec2 p) {
	float a = vnoise(p * .035), b = vnoise(p * .11 + 7.), c = vnoise(p * .55 + 3.);
	vec3 col = mix(srgb(vec3(.33, .55, .25)), srgb(vec3(.52, .69, .30)), smoothstep(.25, .75, a));
	col = mix(col, srgb(vec3(.68, .74, .36)), smoothstep(.55, .9, b) * .55);
	return col * (.9 + .2 * c);
}
// Dégradé du ciel, sans les nuages : sert aussi aux reflets de l'eau et du sol mouillé.
vec3 sky_gradient(vec3 d) {
	float h = max(d.y, 0.);
	vec3 col = mix(g_horizon.rgb, g_mid.rgb, smoothstep(0., .22, h));
	col = mix(col, g_zenith.rgb, smoothstep(.12, .75, h));
	float s = max(dot(normalize(vec3(d.x, d.y * 1.6, d.z)), normalize(vec3(g_sun_dir.x, max(g_sun_dir.y, 0.) * 1.6, g_sun_dir.z))), 0.);
	float day = smoothstep(-.12, .05, g_sun_dir.y);
	col += g_sun_col.rgb * (pow(s, 6.) * .10 + pow(s, 40.) * .28) * day * (1. - g_rain * .85);
	return col;
}
