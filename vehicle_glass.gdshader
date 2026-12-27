shader_type spatial;
render_mode cull_disabled, depth_draw_never, unshaded;
#include "res://vehicle_light.gdshaderinc"
#include "res://reflection_trace.gdshaderinc"

// Some rear screens and the Jeep side panes were baked inside out.
// Orient these by their position in the body. Moving door panes sit
// close to local X=0 and keep their normals as the hinge turns.
varying vec3 outside;
varying vec3 glass_local;
void vertex() {
 glass_local=VERTEX;
 bool reverse_z=VERTEX.z<-.6 && NORMAL.z>.5;
 bool reverse_x=VERTEX.x*NORMAL.x<-.32 && abs(NORMAL.x)>.72;
 outside=MODEL_NORMAL_MATRIX*((reverse_z||reverse_x) ? -NORMAL : NORMAL);
 if(!OUTPUT_IS_SRGB) COLOR.rgb=mix(pow((COLOR.rgb+.055)/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(.04045)));
}

void fragment() {
 vec3 n=normalize(outside);
 vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
 float cosine=dot(n,eye);
 float facing=clamp(abs(cosine),0.,1.);
 float grazing=1.-facing;
 float edge=grazing*grazing;

 // Two air/glass interfaces. Keep a clear view from inside where the
 // dim cabin contributes much less light than the exterior sky.
 float f=.043+.957*edge*edge*grazing;
 float reflection=min(.78,2.*f/(1.+f)+.083*edge);
 float exterior=smoothstep(-.15,.15,cosine);
 reflection*=mix(.13,1.,exterior);
 vec3 ray=reflect(-eye,n);
 vec3 world_position=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 image=vehicle_reflection(world_position,ray,.073+.053*finish_wet);
 // Only nearby exterior windows on High trace the live opaque scene.
 // Transmission and cracks remain independent of the reflected colour.
 vec3 direction=mat3(VIEW_MATRIX)*ray;
 float range_fade=1.-smoothstep(9.,16.,length(VERTEX));
 if(finish_detail==2 && !showroom && cosine>.04 && direction.z<-.055 && range_fade>0.){
  vec2 lens=vec2(PROJECTION_MATRIX[0].x,PROJECTION_MATRIX[1].y);
  vec4 hit=trace_reflection(VERTEX,direction,SCREEN_UV,lens,INV_PROJECTION_MATRIX,2,true);
  image=mix(image,hit.rgb,hit.a*range_fade*exterior*.86);
 }
 vec3 tint=COLOR.rgb*vec3(.64,.73,.72)*(.11+.89*finish_day);
 // Longer optical path through the green glass towards the edges.
 float path=inversesqrt(.567+.433*facing*facing);
 float loss=mix(.042,.105,exterior)*path*(1.-reflection);
 float alpha=reflection+loss;
 ALBEDO=(image*reflection+tint*loss)/alpha;
 if(!showroom && max(road_grime.x,road_grime.y)>.008){
  vec2 grime=body_grime(glass_local);
  float stain=(grime.x*.15+grime.y*.24)*exterior;
  ALBEDO=mix(ALBEDO,vec3(.36,.245,.14),stain);
  alpha=min(.92,alpha+stain*.55);
 }
 ALPHA=alpha;
}
