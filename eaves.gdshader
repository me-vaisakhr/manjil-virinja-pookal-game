shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;
uniform float flow=0.;
uniform float clock=0.;
uniform float light=1.;
varying float part;
varying float wet;
varying float phase;
varying vec2 seed;
varying float drop_time;

// Release uneven rivulets from the low pans. A passing bead reaches the
// ground after sqrt(2h/g). The landing and rebound use that same delay.
float supply(float q,float t,float r){
 float spool=.5+.5*sin(t*(4.+3.9*r)+61.*r);
 float trickle=flow*(.71+.29*spool)+.27*spool;
 return smoothstep(.07,.25,flow)*smoothstep(q*.84,q*.84+.23,trickle);
}
void vertex(){
 vec4 k=INSTANCE_CUSTOM;
 seed=k.xy;
 vec3 origin=MODEL_MATRIX[3].xyz;
 vec3 outwards=MODEL_MATRIX[2].xyz;
 vec3 lateral=MODEL_MATRIX[0].xyz;
 part=VERTEX.z;
 float height=length(MODEL_MATRIX[1].xyz);
 drop_time=sqrt(height/4.905);
 float t=part<-.5?UV.y:1.;
 float launch=clock-t*drop_time;
 float fade=1.-smoothstep(10.,18.,length(CAMERA_POSITION_WORLD-origin));
 float density=supply(k.g,launch,k.r);
 wet=density*fade;
 vec3 pos=origin;
 pos.y-=t*t*height;
 pos+=outwards*t*(.055+.105*k.b);
 float pulse=launch*(5.+6.*k.a)+k.r*23.;
 phase=pulse;
 float size=.004+.013*k.b*k.b;
 if(part<-.5){
  float flicker=sin(pulse*3.6+k.b*18.)+.5*sin(pulse*7.7);
  pos+=lateral*(.007*t*flicker);
  VERTEX=(VIEW_MATRIX*vec4(pos,1.)).xyz;
  // A bead stretches and narrows as it gains speed.
  float width=(size*(1.4-.76*t)*(.81+.18*flicker)+.0028)*(.54+.8*density);
  vec2 edge=(mat3(VIEW_MATRIX)*lateral).xy;
  vec2 side=normalize(vec2(1.,edge.y*edge.x));
  VERTEX.xy+=side*width*UV.x;
 }else if(part<.5){
  float edge=.103+.091*k.b;
  pos+=(lateral*UV.x+outwards*(UV.y*2.-1.))*edge;
  VERTEX=(VIEW_MATRIX*vec4(pos,1.)).xyz;
 }else{
  float angle=part*2.39996+k.a*49.;
  float a=fract(clock*(3.1+k.a)+part*.718+k.r*4.);
  float up=.64+.95*fract(k.r*10.+part*.591);
  float age=a*up/4.905;
  float radial=.38+.55*fract(k.a*6.+part*.416);
  vec3 v=(cos(angle)*lateral+sin(angle)*outwards)*radial;
  pos+=v*age;
  pos.y+=age*(up-4.905*age);
  wet=supply(k.g,launch-age,k.r)*fade*(1.-smoothstep(.58,1.,a));
  v.y=up-9.81*age;
  vec2 velocity=(mat3(VIEW_MATRIX)*v).xy;
  vec2 axis=velocity/max(.0001,length(velocity));
  VERTEX=(VIEW_MATRIX*vec4(pos,1.)).xyz;
  VERTEX.xy+=vec2(axis.y,-axis.x)*UV.x*.008+axis*(UV.y-.5)*.031;
 }
}

void fragment(){
 vec3 pale=vec3(.82,.93,1.);
 float alpha=wet;
 if(part<-.5){
  // The narrow film near the lip breaks into individual drops.
  float bead=1.-smoothstep(.07,.35,abs(fract(phase)-.5));
  float glint=.5+.5*sin(phase*16.+seed.y*27.);
  float link=(.14+.86*flow*seed.x)*(1.-smoothstep(.05,.93,UV.y));
  float strand=mix(bead,1.,link);
  alpha*=strand*(1.-smoothstep(.3,1.,abs(UV.x)))*(.36+.48*glint);
  ALBEDO=mix(vec3(.48,.67,.78),pale,glint)*light;
 }else{
  float radius=length(vec2(UV.x,UV.y*2.-1.));
  if(part<.5){
   float t=fract(phase*.63);
   float rim=(1.-smoothstep(.015,.082,abs(t-radius)))*(1.-t);
   float foam=(1.-smoothstep(.03,.55,radius))*(.48+.36*cos(phase*6.283));
   alpha*=rim*.29+foam*.54;
  }else alpha*=.74*(1.-smoothstep(.3,1.,radius));
  ALBEDO=pale*light;
 }
 ALPHA=alpha;
}
