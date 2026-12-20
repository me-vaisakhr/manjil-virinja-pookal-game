shader_type spatial;
render_mode cull_disabled;
#include "river_light.gdshaderinc"
varying vec3 w;
void vertex(){
 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 // Per-vertex bend weight. The bases and the river stones stay fixed.
 float sway=COLOR.a*COLOR.a;
 float a=sin(w.x*1.73+w.z*1.107-clock_s*1.92);
 float b=sin(w.x*2.81-w.z*1.83-clock_s*1.41);
 vec2 d=vec2(.052*b,.061*a+.024*b)*sway;
 VERTEX.xz+=d;
 w.xz+=d;
}
void fragment(){
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 float glow=caustic(w);
 ALBEDO=COLOR.rgb*(.88+.39*glow);
 EMISSION=COLOR.rgb*(.12*beam+.36*glow);
 ROUGHNESS=.76;
}
