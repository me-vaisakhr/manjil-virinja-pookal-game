shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D plume : filter_linear_mipmap, repeat_disable;
varying flat float family;
varying float age;
varying float seed;
void vertex(){
 family=round(INSTANCE_CUSTOM.r*8.);
 age=INSTANCE_CUSTOM.g;
 seed=INSTANCE_CUSTOM.b;
}
void fragment(){
 vec2 p=UV-.5;
 float r=length(p)*2.;
 float soft=1.-smoothstep(.05,.98,r);
 float a=soft*soft;
 vec3 col=COLOR.rgb;
 if(family==1. || family==5.){
  // Each puff carries its own rotation/age, so repeated overlapping
  // silhouettes roll into each other instead of flashing as identical discs.
  float angle=seed*6.283+age*.8;
  vec2 q=vec2(p.x*cos(angle)-p.y*sin(angle),p.x*sin(angle)+p.y*cos(angle))+.5;
  float curl=texture(plume,q).a;
  float inner=texture(plume,vec2(1.-q.x,q.y*.87+.06)).a;
  a=clamp(curl*.78+inner*.22,0.,1.)*(1.-smoothstep(.63,.99,r));
  col*=.80+.31*inner;
 }else if(family==2.){
  float y=1.-UV.y;
  float curl=texture(plume,vec2(UV.x*.84+.08,UV.y)).a;
  a=pow(soft,.72)*smoothstep(.04,.28,curl)*(1.-smoothstep(.76,1.,y));
  col=mix(vec3(.95,.19,.018),vec3(1.,.94,.48),clamp(curl*1.5-age*.5,0.,1.));
 }
 ALBEDO=col;
 ALPHA=a*COLOR.a;
}
