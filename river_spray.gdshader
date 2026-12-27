shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float light=1.;
varying float particle;
varying float amount;
varying float phase;
varying float seed;

void vertex(){
 vec3 origin=MODEL_MATRIX[3].xyz;
 vec2 radial=(mat3(MODEL_MATRIX)*vec3(VERTEX.x,0.,VERTEX.z)).xz;
 vec2 drift=(INSTANCE_CUSTOM.xy-.5)*16.;
 float age=INSTANCE_CUSTOM.w*1.1;
 float power=INSTANCE_CUSTOM.z;
 float scale=sqrt(power);
 particle=VERTEX.y;
 seed=UV2.x;
 vec3 pos=origin;
 // The lower-speed film fragments as the rim reaches its apex.
 // Delayed droplets carry the original horizontal impulse past the rim.
 if(particle<.5){
  float up=(1.48+2.05*UV2.x)*scale;
  float travel=max(.0,age*(up-4.905*age));
  phase=age/(up*.204);
  float extent=(.18+.05*UV2.y+(.54+.81*UV2.y)*age)*scale;
  float arc=(UV.y*UV.y-.39*UV.y)*travel;
  float fan=1.+.7*dot(radial,drift)/(1.+length(drift));
  pos.xz+=radial*(extent+arc*.54)+drift*age*.13;
  pos.y+=mix(-.025,travel*fan,UV.y);
  amount=smoothstep(.0,.09,phase)*(1.-smoothstep(.32,.82,phase))*fan;
  VERTEX=(VIEW_MATRIX*vec4(pos,1.)).xyz;
 }else{
  float t=max(0.,age-COLOR.r*.117*power);
  float up=(1.84+2.71*UV2.y)*scale;
  vec2 outflow=radial*(.76+1.99*UV2.x)*scale+drift*(.11+.14*COLOR.b);
  phase=t/(up*.204);
  pos.xz+=radial*(.11+.13*COLOR.r)*scale+t*outflow;
  pos.y+=t*(up-4.905*t);
  vec2 projected=(mat3(VIEW_MATRIX)*vec3(outflow.x,up-9.81*t,outflow.y)).xy;
  float speed=length(projected);
  vec2 axis=speed>.01?projected/speed:vec2(0.,1.);
  float r=(.005+.011*COLOR.b)*(.21+.79*scale);
  amount=smoothstep(.0,.075,phase)*(1.-smoothstep(.88,1.,phase));
  if(COLOR.g>.145+.855*scale)amount=0.;
  VERTEX=(VIEW_MATRIX*vec4(pos,1.)).xyz;
  VERTEX.xy+=(axis*UV.y*(r+speed*.005)+vec2(-axis.y,axis.x)*UV.x*r)*min(1.,amount*8.);
 }
 if(CAMERA_POSITION_WORLD.y<origin.y)amount=0.;
}

void fragment(){
 if(particle<.5){
  vec2 tile=vec2(UV.x*3.,UV.y*.24-phase*.15);
  float fleck=texture(grain,tile).r;
  float bubble=texture(grain,tile*vec2(2.,3.)).r;
  float edge=UV.y+.21*(fleck-.57);
  float rim=smoothstep(.75,.968,edge)+.27*(1.-smoothstep(.0,.33,UV.y));
  float lace=smoothstep(.28,.64,.59*fleck+.41*bubble+.22*rim-.49*phase+.05);
  lace*=1.-smoothstep(.94,1.019,edge);
  float white=clamp(fleck+rim*.38+.35*bubble-.28,0.,1.);
  ALBEDO=mix(vec3(.36,.65,.61),vec3(1.,1.,.97),white)*light;
  ALPHA=clamp(amount*lace*(.35+.47*rim+.28*fleck),0.,1.);
 }else{
  float falloff=1.-smoothstep(.36,1.,dot(UV,UV));
  ALBEDO=mix(vec3(.61,.86,.83),vec3(1.),seed)*light;
  ALPHA=amount*falloff*(.59+.41*seed);
 }
}
