uniform sampler2D scene_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

// For a perspective camera the homogeneous Z and W depend on depth alone.
float eye_depth(vec2 screen, mat4 inv){
 float z=textureLod(depth_tex,screen,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 z=z*2.-1.;
#endif
 return -(inv[2].z*z+inv[3].z)/(inv[2].w*z+inv[3].w);
}
float inside_view(vec2 p){
 vec2 edge=min(p,vec2(1.)-p);
 return smoothstep(.001,.045,min(edge.x,edge.y));
}

// A short perspective-correct search along the reflected ray. In screen
// space each step in u moves linearly in reciprocal camera depth. Reject
// foreground silhouettes and soften exits towards the analytic sky.
vec4 trace_reflection(vec3 p, vec3 ray, vec2 screen, vec2 lens, mat4 inv, int detail, bool glass){
 float origin=-p.z;
 float forward=-ray.z;
 if(forward<.055 || origin>70. || detail==0){return vec4(0.);}
 vec2 line=.5*lens*(ray.xy/forward-p.xy/origin);
 float reach=glass ? 14. : 56.;
 float span=reach*forward/(origin+reach*forward);
 float last=0.;
 float high=0.;
 float hit=0.;
 // Detect the first crossing. Lighter graphics use a shorter search.
 int count=glass ? 6 : (detail==2 ? 8 : 4);
 for(int i=1;i<=8;i++){
  if(i>count){break;}
  float u=float(i)*span/float(count);
  vec2 sample_uv=screen+line*u;
  if(inside_view(sample_uv)==0.){break;}
  float obstacle=eye_depth(sample_uv,inv);
  if(obstacle*(1.-u)<origin){
   high=u;
   hit=obstacle;
   break;
  }
  last=u;
 }
 if(high==0. || hit<origin-.04){return vec4(0.);}
 // Reproject at the measured depth. Bracket steep geometry such as
 // bridge piers instead of allowing an edge to pull in the far bank.
 if(detail==2){
  for(int i=0;i<2;i++){
   float u=(last+high)*.5;
   float obstacle=eye_depth(screen+line*u,inv);
   if(obstacle*(1.-u)<origin){
    high=u;hit=obstacle;
   }else{last=u;}
  }
 }
 // Keep the final sample on geometry when the hit is a thin silhouette.
 float u=mix(clamp(1.-origin/max(.01,hit),last,high),high,.55);
 vec2 at=screen+line*u;
 float visible=inside_view(at)*smoothstep(.055,.34,forward)*(1.-smoothstep(38.,70.,origin));
 float error=abs((1.-last)*hit-origin)/origin;
 float tolerance=detail==2 ? .23 : .52;
 visible*=1.-smoothstep(.02,tolerance,error);
 if(glass){
  // Window frames, riders behind the pane and intervening silhouettes
  // can occlude a ray without being its reflection. Check the final
  // sample at the projected hit, then blend out at both ends of the ray.
  float z=eye_depth(at,inv);
  float travelled=(z-origin)/forward;
  float mismatch=abs(z-origin/(1.-u));
  visible*=smoothstep(.45,1.1,travelled)*(1.-smoothstep(9.,14.,travelled));
  visible*=1.-smoothstep(.08,.23+.015*z,mismatch);
 }
 return vec4(textureLod(scene_tex,at,0.).rgb,visible);
}
