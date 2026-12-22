shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
// Point lumineux toujours face à la caméra : lucioles, repères, étincelles
instance uniform vec4 col : source_color = vec4(1., .95, .6, 1.);
instance uniform float size = 1.;
void vertex() { POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(0., 0., 0., 1.) + vec4(VERTEX.xy * size, 0., 0.)); }
void fragment() { float d = length(UV - .5) * 2.; ALBEDO = col.rgb * (smoothstep(.22, .12, d) * 1.6 + pow(max(0., 1. - d), 2.6) * .8) * col.a; }
