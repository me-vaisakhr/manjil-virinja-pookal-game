shader_type spatial;
render_mode cull_disabled;
#include "river_light.gdshaderinc"
varying vec3 w;
varying float across;
void vertex(){
 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 // Unpack the two leaf edges before interpolation. Zero marks rigid
 // stones and stems. Reuse the existing colour channel without a UV set.
 float row=floor(COLOR.a*10.+.5);
 float right=step(5.5,row);
 across=right*2.-1.;
 float tip=max(0.,(row-1.-5.*right)*.25);
 float a=sin(w.x*1.73+w.z*1.107-clock_s*1.92);
 float b=sin(w.x*2.81-w.z*1.83-clock_s*1.41);
 vec2 d=vec2(.052*b,.061*a+.024*b)*tip*tip;
 VERTEX.xz+=d;
 w.xz+=d;
 if(row<.5){
  // Darker deposits around the submerged foot of each stone.
  COLOR.rgb*=mix(vec3(.46,.40,.34),vec3(.88,.72,.52),smoothstep(-.15,.88,NORMAL.y));
 }else{
  NORMAL=normalize(NORMAL+.28*across*vec3(-NORMAL.z,0.,NORMAL.x));
 }
}
void fragment(){
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 float focus=caustic(w);
 float depth=smoothstep(.42,2.25,-w.y);
 vec3 tint=COLOR.rgb*mix(vec3(1.),vec3(.42,.73,.8),depth);
 // A narrow midrib and secondary veins fade as blades get smaller.
 float edge=abs(across);
 float veins=(1.-smoothstep(.04,.35,fwidth(across)))*
  (.22*(1.-smoothstep(.015,.13,edge))+.057*(1.-smoothstep(.01,.083,abs(edge-.49))));
 ALBEDO=tint*(.73+1.25*focus+veins);
 SPECULAR=.12;
 ROUGHNESS=.84;
}
