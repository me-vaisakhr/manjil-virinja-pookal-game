shader_type spatial;
render_mode unshaded,cull_disabled,skip_vertex_transform,depth_draw_never;

uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float light=1.;
varying float drop_kind;
varying float opacity;
varying float age_ratio;
varying float variation;

void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 vec3 side=MODEL_MATRIX[0].xyz;
 vec3 travel=MODEL_MATRIX[2].xyz;
 float spread=INSTANCE_CUSTOM.x*6.;
 float lift=max(.01,INSTANCE_CUSTOM.y*6.);
 variation=INSTANCE_CUSTOM.z;
 float age=INSTANCE_CUSTOM.w*1.4;
 float volume=smoothstep(.2,3.4,lift);
 drop_kind=VERTEX.y;
 if(drop_kind<.5){
  // The leading edge is short. The trailing side stretches into a thin
  // ragged crest with lower, slower water next to the contact patch.
  float u=UV.x;
  float v=UV.y;
  float tooth=fract(UV2.x+variation);
  float bulge=4.*u*(1.-u);
  float up=lift*(.28+.58*bulge)*(.76+.32*tooth);
  float arc=max(0.,age*(up-4.905*age));
  age_ratio=age/(.204*up);
  float width=(.036+age*spread*(.7+.16*UV2.y))*mix(.25,1.,bulge);
  float run=(u-.69)*(.1+.85*age*spread);
  vec3 p=root+side*(.04+width*(.34+.46*v+.2*v*v))+travel*run*(.46+.54*v);
  p.y+=v*arc;
  opacity=smoothstep(0.,.09,age_ratio)*(1.-smoothstep(.29,.84,age_ratio))
   *smoothstep(.0,.36,bulge)*(.52+.48*volume);
  VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz;
 }else{
  // Independent ballistic droplets emerge at different times along the
  // lip. Project their velocity into the camera plane for motion streaks.
  float rand0=fract(UV2.x+variation);
  float rand1=fract(UV2.y+variation*.61);
  float t=max(0.,age-COLOR.r*lift*.014);
  float up=lift*(.31+.75*rand0);
  float width=spread*(.33+.78*rand1);
  vec3 planar=side*width+travel*(COLOR.g-.69)*spread*.85;
  vec3 p=root+side*.048+planar*t;
  p.y+=t*(up-4.905*t);
  age_ratio=t/(up*.204);
  opacity=smoothstep(0.,.081,age_ratio)*(1.-smoothstep(.85,1.,age_ratio));
  opacity*=smoothstep(.1,.88,lift)*step(COLOR.b,.29+.71*volume);
  vec2 velocity=(mat3(VIEW_MATRIX)*(planar+vec3(0.,up-9.81*t,0.))).xy;
  float speed=length(velocity);
  vec2 axis=speed>.01?velocity/speed:vec2(0.,1.);
  float radius=(.005+.013*COLOR.r)*(.54+.46*volume);
  VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz;
  VERTEX.xy+=(vec2(-axis.y,axis.x)*UV.x*radius+axis*UV.y*(radius+speed*.006))*min(1.,opacity*8.);
 }
}

void fragment(){
 if(drop_kind<.5){
  vec2 st=vec2(1.65*UV.x+.62*variation,.4*UV.y-.29*age_ratio);
  float torn=texture(grain,st).r;
  float mist=texture(grain,st*vec2(2.7,2.3)).r;
  float rim=smoothstep(.68,.96,UV.y+.18*(torn-.5));
  float lace=smoothstep(.25,.67,.6*torn+.4*mist+.13*rim-.29*age_ratio);
  float white=clamp(.2+.5*torn+.28*mist+.24*rim,0.,1.);
  ALBEDO=mix(vec3(.28,.39,.44),vec3(.95,1.,1.),white)*light;
  ALPHA=opacity*lace*(.41+.46*rim+.13*mist)*smoothstep(0.,.16,UV.y);
 }else{
  ALBEDO=mix(vec3(.57,.72,.78),vec3(1.),UV2.y)*light;
  ALPHA=opacity*(1.-smoothstep(.21,1.,dot(UV,UV)))*(.51+.38*UV2.x);
 }
}
