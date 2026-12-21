shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
 uniform sampler2D scene_tex : hint_screen_texture, filter_linear, repeat_disable;
 uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
 uniform vec3 sun_dir=vec3(0.,1.,0.);
 uniform float light=1.;
 // Convert reverse-Z to metres. Keep foreground objects in front of the
 // water even when a wave would refract them into the river.
 float eye_depth(vec2 screen, mat4 inv) {
  float z=texture(depth_tex,screen).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
  vec3 ndc=vec3(screen,z)*2.-1.;
#else
  vec3 ndc=vec3(screen*2.-1.,z);
#endif
  vec4 v=inv*vec4(ndc,1.);
  return -v.z/v.w;
 }
 uniform float clock_s=0.;
 uniform float rain=0.;
 uniform vec2 skiff=vec2(23.55,12.);
 uniform vec2 direction=vec2(0.,-1.);
 uniform vec2 foot=vec2(0.);
 uniform float wake=0.;
 uniform float steps=0.;
 uniform float impact=10.;
 uniform vec2 hook_at=vec2(25.,10.3);
 uniform vec3 visitor_a=vec3(0.,0.,-4.);
 uniform vec3 visitor_b=vec3(0.,0.,-4.);
 uniform vec3 blade_in=vec3(0.,0.,-4.);
 uniform vec3 blade_out=vec3(0.,0.,-4.);
 float oar_ring(vec2 uv0,vec3 event0,float t){
  float age=t-event0.z;
  float arc=length(uv0-event0.xy);
  float d=arc-age*.78;
  float fade=(1.-smoothstep(.06,1.62,age))*smoothstep(0.,.08,age);
  return fade*(1.-smoothstep(.0,.062,abs(d))+.38*(1.-smoothstep(.0,.048,abs(d+.143))));
 }
 uniform float pond=0.;
 uniform float river_run=0.;
 uniform vec3 step_a=vec3(0.,0.,-4.);
 uniform vec3 step_b=vec3(0.,0.,-4.);
 uniform vec3 step_c=vec3(0.,0.,-4.);
 uniform vec3 step_d=vec3(0.,0.,-4.);
 varying vec3 w;
 varying float foam;
 uniform sampler2D currents : repeat_enable, filter_linear_mipmap;
 // Two overlapping parcels of water slide down the channel. Re-seed
 // each while invisible so the velocity gradient never stretches the map.
 vec2 drift(vec2 p,float travel,float t) {
  vec2 q=p-vec2(0.,travel);
  float broad=texture(currents,q*vec2(.074,.052)+vec2(.009,-.005)*t).r;
  float fine=texture(currents,q*vec2(.19,.38)+vec2(.007,-.034)*t+broad*.063).r;
  return vec2(broad,fine)-.5;
 }
 float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
 void vertex(){
  w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  float t=clock_s;
  vec2 a=w.xz-skiff;
  float along=-dot(a,direction);
  float side=abs(dot(a,vec2(-direction.y,direction.x)));
  float wave=sin(w.x*2.+w.z*.88-t*2.)*.034+sin(w.z*3.1-w.x*1.24-t*2.8)*.021;
  float v=side-.28*along-.26;
  foam=(1.-smoothstep(.06,.54,abs(v)))*smoothstep(-1.,2.,along)*(1.-smoothstep(3.,10.,along))*wake;
  float ring=length(w.xz-foot);
  float ripple=.025*sin(11.*ring-8.*t)*exp(-ring)*steps;
  VERTEX.y+=wave*mix(1.,.12,pond)+foam*.054+ripple;
  w.y+=VERTEX.y;
 }
 void fragment(){
  float t=clock_s;
  vec2 uv=w.xz;
  float r=length(uv-foot);
  float splash=steps*exp(-r*.96)*smoothstep(.52,.96,sin(r*14.-t*11.));
  float channel=max(1.,UV2.y-UV2.x);
  float bank=max(0.,min(w.x-UV2.x,UV2.y-w.x));
  float speed=smoothstep(.035,.365,bank/channel)*(1.-pond);
  vec2 stream=mix(vec2((uv.x-UV2.x)/channel*22.5,uv.y),uv,pond);
  float phase=fract(river_run/8.);
  float other=fract(phase+.5);
  vec2 waves=mix(drift(stream,(phase-.5)*8.*speed,t),
                 drift(stream,(other-.5)*8.*speed,t),abs(2.*phase-1.));
  float crosswind=texture(currents,uv*vec2(.33,.21)+vec2(-.033,.008)*t+waves*.07).r-.5;
  if(pond>.5){
   splash+=.86*(oar_ring(uv,step_a,t)+oar_ring(uv,step_b,t)+oar_ring(uv,step_c,t)+oar_ring(uv,step_d,t));
  }
  vec2 broken=uv+vec2(crosswind,waves.y)*.16;
  float eddy=oar_ring(broken,blade_in,t)+.74*oar_ring(broken,blade_out,t);
  float flecks=smoothstep(-.18,.29,waves.y+crosswind);
  splash+=flecks*(eddy*.43+.38*(oar_ring(broken,visitor_a,t)+oar_ring(broken,visitor_b,t)));

  float cast=length(uv-hook_at);
  splash+=smoothstep(.0,.42,impact)*(1.-smoothstep(1.,2.7,impact))*(1.-smoothstep(.01,.12,abs(cast-impact*1.18)));
  vec2 grid=uv*2.3;
  float k=fract(t*1.94+hash(floor(grid)));
  vec2 jitter=vec2(hash(floor(grid)+4.7),hash(floor(grid)+9.8))-.5;
  float ring=length(fract(grid)-vec2(.5)-jitter*.35)-.31*k;
  float drops=(1.-smoothstep(.0,.042,abs(ring)))*(1.-k)*rain;
  float agitation=drops+eddy*.64+splash*.52+foam;
  float chop=mix(1.+rain*.39,.46,pond);
  vec2 slope=vec2(.16*crosswind+.103*waves.x,.20*waves.y-.071*crosswind)*chop;
  slope+=vec2(.068,-.092)*agitation;
  slope+=.017*vec2(cos(2.*uv.x+uv.y*.88-2.*t),cos(3.1*uv.y-1.24*uv.x-2.8*t));
  vec3 normal_w=normalize(vec3(slope.x,1.,slope.y));
  vec3 gaze=normalize(w-CAMERA_POSITION_WORLD);
  vec3 reflected=reflect(gaze,normal_w);
  float angle=clamp(abs(dot(normal_w,gaze)),0.,1.);
  float fresnel=.052+.80*pow(1.-angle,3.);
  float shade=texture(currents,uv*.037+waves*.04).r;
  float shore=mix(uv.x-UV2.x,UV2.y-uv.x,step(0.,reflected.x));
  float canopy=texture(currents,vec2(uv.y*.061+reflected.z*.47,reflected.y*.45)+slope*.6).r;
  float edge=(1.-smoothstep(.5,3.+canopy*8.,shore))*(1.-pond);
  vec3 sky=mix(vec3(.43,.72,.87),vec3(.097,.295,.202),edge);
  float clouds=smoothstep(.49,.83,texture(currents,reflected.xz*.46+vec2(.234,.003*t)+slope*.128).r);
  sky=mix(sky,vec3(.938,.966,1.),clouds*.73*(1.-edge));
  sky=mix(sky,vec3(.446,.527,.557),rain*.72)*light;
  vec3 sun=normalize(sun_dir);
  float glint=clamp(dot(reflected,sun),0.,1.);
  float spec=(.34*pow(glint,32.)+1.25*pow(glint,840.))*(1.-rain)*smoothstep(.0,.16,sun.y);
  // The eye-space interval to opaque scenery is the length of the
  // underwater optical path, including rocks, leaves and fish.
  float depth=max(0.,eye_depth(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z);
  vec2 offset=(mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y)).xy;
  vec2 margin=min(SCREEN_UV,vec2(1.)-SCREEN_UV);
  vec2 lens=vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]);
  vec2 warped=SCREEN_UV+offset*lens*clamp(depth/max(1.,-VERTEX.z),0.,.66)*.217*smoothstep(.0,.035,min(margin.x,margin.y));
  float path=eye_depth(warped,INV_PROJECTION_MATRIX)+VERTEX.z;
  if(path<=.026){warped=SCREEN_UV;}else{depth=path;}
  vec3 scene=texture(scene_tex,warped).rgb;
  float pool=smoothstep(.65,6.4,bank+waves.x*.42+shade*.29);
  vec3 scatter=mix(vec3(.072,.47,.382),vec3(.018,.301,.362),pool);
  scatter*=light*(.81+.34*shade);
  vec3 trans=exp(-vec3(.76,.35,.31)*min(depth,22.)*(1.+.47*rain));
  vec3 water=scene*trans+scatter*(1.-trans);
  // A wider, softly broken reflection around the specular sun.
  float halo=pow(glint,6.)*(1.-rain)*smoothstep(.0,.27,sun.y);
  water=mix(water,sky,fresnel+clouds*.10+.155*halo);
  if(pond>.5){
   vec3 silt=mix(vec3(.083,.071,.029),vec3(.173,.145,.061),shade);
   water=mix(scene,light*silt,.57);
   water=mix(water,sky,.045+.39*fresnel);
  }else if(gaze.y>0.){
   // Snell window when looking up from below the waterline.
   float window=smoothstep(.626,.694,angle);
   water=mix(vec3(.022,.224,.227)*light+.23*sky,mix(scene,sky,.36),window);
   float slant=pow(max(0.,dot(gaze,sun)),5.);
   float rays=texture(currents,uv*vec2(.32,.21)+waves*.08-t*.014).r;
   water+=vec3(.44,.78,.71)*light*(.032+.23*slant)*rays;
   spec=0.;
  }
  water+=vec3(1.,.93,.77)*spec*(1.-edge*.65);
  float white=clamp(foam*(.31+.47*flecks)+drops*.62+splash*.74+eddy*.16,0.,.87);
  water=mix(water,vec3(.81,.956,.906)*light,white);
  float distance_fog=smoothstep(36.,138.,-VERTEX.z);
  ALBEDO=mix(water,light*vec3(.52,.641,.658),distance_fog*.72);
  ALPHA=1.;
 }
