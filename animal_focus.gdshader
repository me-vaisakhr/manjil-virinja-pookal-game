shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, blend_mix;

// Director only. Keep everything up to the subject's rear contour sharp.
// Draw before glass, mist and rain so the opaque colour copy cannot erase them.
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform float sharp_until = 2.;

void vertex() {
 POSITION = vec4(VERTEX.xy, 1., 1.);
}

// Projection depth in metres, including Godot's reverse Z. Compatibility
// uses [-1,1] clip depth. The other renderers use [0,1].
float metres(vec2 uv, mat4 inv_proj) {
 float z = textureLod(depths, uv, 0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 z = 2. * z - 1.;
#endif
 vec4 p = inv_proj * vec4(uv * 2. - 1., z, 1.);
 return -p.z / max(p.w, 0.000001);
}

void fragment() {
 float depth = metres(SCREEN_UV, INV_PROJECTION_MATRIX);
 float coc = max(0., 1. - sharp_until / max(.01, depth));
 vec2 pixels = vec2(min(10., VIEWPORT_SIZE.y * .012)) / VIEWPORT_SIZE;
 vec3 sum = textureLod(scene, SCREEN_UV, 0.).rgb;
 float weight = 1.;
 if (coc > .04) {
  // A sunflower disk gives nearly uniform coverage at every blur radius.
  // Reject nearer taps so a white wing cannot bloom into a dark background.
  vec2 ray = vec2(1.,0.);
  for (int i=0; i<24; i++) {
   float r = sqrt((float(i)+.5)/24.);
   vec2 uv = SCREEN_UV + pixels * (coc*r) * ray;
   float tap = metres(uv, INV_PROJECTION_MATRIX);
   float w = smoothstep(.01,.13,1. - sharp_until / max(tap,.01));
   sum += textureLod(scene, uv, 0.).rgb * w;
   weight += w;
   ray = mat2(vec2(-.737369,.675490), vec2(-.675490,-.737369)) * ray;
  }
 }
 ALBEDO = sum / weight;
 ALPHA = 1.;
}
