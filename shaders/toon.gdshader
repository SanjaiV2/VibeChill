shader_type spatial;
render_mode specular_disabled;
#include "common.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.);
uniform float rim = .25;
void fragment() {
	ALBEDO = COLOR.rgb * tint.rgb;
	ROUGHNESS = .5;
	SPECULAR = 0.;
	float f = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
	vec3 up = (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz;
	EMISSION = ALBEDO * g_sun_col.rgb * smoothstep(.35, .5, f) * rim * (.5 + .5 * dot(NORMAL, up)) + COLOR.rgb * mix(g_horizon.rgb, vec3(.6), .5) * .17 * (1. - g_night * .75);
}
#include "toon_light.gdshaderinc"
