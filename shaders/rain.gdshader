shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "common.gdshaderinc"
uniform vec3 origin;
varying float a;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz; vec3 cam = CAMERA_POSITION_WORLD; float r = hash21(MODEL_MATRIX[3].xz - origin.xz + 3.);
	vec3 o = c - origin; c.y = cam.y - 6. + mod(o.y + 7. - TIME * (11. + r * 4.), 14.);
	vec3 dir = normalize(vec3(.10 * g_wind, -1., .05 * g_wind)); vec3 side = normalize(cross(dir, c - cam));
	vec3 p = c + side * VERTEX.x * (1. + distance(c, cam) * .12) - dir * VERTEX.y; VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz; a = (.42 + .35 * r) * smoothstep(1.6, 4.0, distance(c, cam));
}
void fragment() { ALBEDO = vec3(.90, .96, 1.) * mix(1., .62, g_night); ALPHA = a * (1. - abs(UV.y * 2. - 1.)); }
