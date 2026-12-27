shader_type spatial;
render_mode unshaded,cull_disabled,skip_vertex_transform,depth_draw_never;
uniform float light=1.;
varying float visibility;

void vertex(){
 float bead=floor(VERTEX.z*100.+.5);
 vec3 origin=MODEL_MATRIX[3].xyz;
 vec3 pos=origin;
 float t=INSTANCE_CUSTOM.x*.31-.084;
 float seed=INSTANCE_CUSTOM.y;
 float power=INSTANCE_CUSTOM.z;
 float radius;
 vec3 velocity;
 if(bead<.5){
  velocity=vec3(-2.35,-14.-4.*power,.48);
  pos+=velocity*min(0.,t);
  radius=.004;
  visibility=.37*smoothstep(-.084,-.058,t)*(1.-smoothstep(-.006,0.,t));
 }else{
  float angle=seed*6.283185+bead*2.39996;
  float size=fract(bead*.374+seed);
  float up=.33+.61*size;
  velocity=vec3(cos(angle),0.,sin(angle))*(.29+.36*power);
  pos+=velocity*max(0.,t);
  pos.y+=max(0.,t*(up-4.905*t));
  velocity.y=up-9.81*t;
  radius=.004+.004*size;
  visibility=(.49+.26*size)*smoothstep(-.001,.008,t)*(1.-smoothstep(.122,.204,t/up));
 }
 vec2 projected=(mat3(VIEW_MATRIX)*velocity).xy;
 float speed=length(projected);
 vec2 axis=speed>.001?projected/speed:vec2(0.,1.);
 VERTEX=(VIEW_MATRIX*vec4(pos,1.)).xyz;
 float width=max(radius,-1.5*VERTEX.z/(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1].y));
 visibility*=INSTANCE_CUSTOM.a*radius/width;
 VERTEX.xy+=axis*UV.y*(width+speed*.005)+vec2(-axis.y,axis.x)*UV.x*width;
}

void fragment(){
 ALBEDO=vec3(.81,.91,1.)*light;
 ALPHA=visibility*(1.-smoothstep(.27,1.,dot(UV,UV)));
}
