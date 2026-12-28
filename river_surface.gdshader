shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
#include "res://river_optics.gdshaderinc"
#include "res://river_contacts.gdshaderinc"
#include "res://river_waves.gdshaderinc"
#include "res://river_response.gdshaderinc"
 uniform float rain=0.;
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
 uniform sampler2D currents : repeat_enable, filter_linear_mipmap;
 uniform sampler2D facets : repeat_enable, filter_linear_mipmap;
 varying vec2 gradient;
 varying vec3 channel;
 void vertex(){
  w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  vec3 delta=vec3(0.);
  vec2 slope=vec2(0.);
  // Vertex attributes follow the banks and meet across adjacent strips.
  channel=vec3(vec2((COLOR.r*255.-128.)/63.,1.)*COLOR.g,COLOR.b*2.)*(1.-pond);
  if(pond<.5){
   swell(w.xz,delta,slope);
  }
  gradient=slope;
  vec2 patch_uv=(w.xz+delta.xz-reactive_rect.xy)*reactive_rect.z;
  if(in_patch(patch_uv)){
   float free_water=1.-max(keel(w.xz,hull_a),keel(w.xz,hull_b));
   delta.y+=patch_height(patch_uv)*free_water*smoothstep(.02,.23,channel.z);
  }
  VERTEX+=delta;
  w+=delta;
 }
 float hash(vec2 p){
  vec3 q=fract(p.xyx*vec3(.1031,.1071,.0973));
  q+=dot(q,q.yzx+19.19);
  return fract((q.x+q.y)*q.z);
 }
 void fragment(){
  float t=clock_s;
  vec2 uv=w.xz;
  vec3 gaze=normalize(w-CAMERA_POSITION_WORLD);
  float distance_m=length(VERTEX);
  vec2 lens=vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]);
  // Fade each parcel out before resetting it. The flow map carries both
  // lateral bend velocity and the slower water at a sheltered bank.
  float phase=fract(river_run*.25);
  float other=fract(phase+.5);
  vec2 base=uv+vec2(-.032,-.06)*t;
  vec2 a=texture(facets,(base-channel.xy*((phase-.5)*4.))*.139).rg;
  vec2 b=texture(facets,(base-channel.xy*((other-.5)*4.))*.139).rg;
  vec2 waves=mix(a,b,abs(phase*2.-1.))-.5;
  vec2 breeze=vec2(0.);
  if(SURFACE_QUALITY>0){
   // Map the second set into an oblique wind frame and rotate back.
   mat2 axis=mat2(vec2(.8,.6),vec2(-.6,.8));
   breeze=(texture(facets,(axis*uv)*.289+vec2(.02,-.046)*t+waves*.037).rg-.5)*axis;
  }
  float shade=texture(currents,uv*.061+waves*.05).r;
  float shore=smoothstep(.01,.82,channel.z);
  float roughness=mix(.58,1.,shore)*(1.+rain*.85)*(.7+.59*shade);
  vec2 slope=gradient+(.147*waves+.082*breeze)*roughness;
  vec2 broken=uv+vec2(breeze.x,waves.y)*.16;
  float splash=0.;
  float foam=0.;
  if(pond>.5){
   splash=.86*(oar_ring(uv,step_a,t)+oar_ring(uv,step_b,t)+oar_ring(uv,step_c,t)+oar_ring(uv,step_d,t));
   slope+=ring_tilt(uv-step_a.xy,oar_ring(uv,step_a,t))+ring_tilt(uv-step_b.xy,oar_ring(uv,step_b,t))
         +ring_tilt(uv-step_c.xy,oar_ring(uv,step_c,t))+ring_tilt(uv-step_d.xy,oar_ring(uv,step_d,t));
  }else if(distance_m<59.){
   vec2 patch_uv=(uv-reactive_rect.xy)*reactive_rect.z;
   if(in_patch(patch_uv))slope+=ripple_slope(patch_uv)*smoothstep(.01,.16,channel.z);
   float chop0=waves.x+waves.y*.55+breeze.y*.57;
   if(trail_a_count>1)foam+=trail(broken,false,trail_a_count,chop0,slope);
   if(trail_b_count>1)foam+=trail(broken,true,trail_b_count,chop0,slope);
   if(wake>.01)foam+=pressure(broken,hull_a,wake,slope);
   if(ferry_power>.01)foam+=pressure(broken,hull_b,ferry_power,slope);
   if(froth_count>0)foam+=bubbles(broken,chop0,slope);
   if(foam>.001){
    vec2 flow_uv=uv-channel.xy*mod(river_run,256.)*.42;
    vec2 grain=textureLod(facets,flow_uv*.91+waves*.088,0.).rg-.5;
    float spume=clamp(.46+chop0*.59+grain.x+grain.y,.0,1.);
    slope+=grain*(.26*foam);
    foam=(.16+.88*smoothstep(.18,.8,spume))*foam;
    foam*=smoothstep(.0,.09,channel.z)*(1.-smoothstep(36.,58.,distance_m));
   }
  }
  float drops=0.;
  if(rain>.001){
   vec2 grid=uv*2.6;
   float k=fract(t*1.94+hash(floor(grid)));
   vec2 jitter=vec2(hash(floor(grid)+4.7),hash(floor(grid)+9.8))-.5;
   vec2 centre=fract(grid)-vec2(.5)-jitter*.35;
   float ring=length(centre)-.31*k;
   drops=(1.-smoothstep(.0,.055,abs(ring)))*(1.-k)*rain*(1.-smoothstep(6.,22.,distance_m));
   slope+=ring_tilt(centre,2.*drops*clamp(ring*47.,-1.,1.));
  }
  vec3 normal_w=normalize(vec3(slope.x,1.,slope.y));
  vec3 reflected=reflect(gaze,normal_w);
  float angle=clamp(abs(dot(normal_w,gaze)),.0,1.);
  vec3 sky=river_sky(reflected);
  vec3 sun=normalize(sun_dir);
  float glint=clamp(dot(reflected,sun),0.,1.);
  float lunar=clamp(dot(reflected,moon_dir),0.,1.);
  // Project a refracted path through the scene. Bound its reach at the
  // waterline, on the screen borders and over near foreground geometry.
  float z0=-VERTEX.z;
  float depth=max(.0,eye_depth(SCREEN_UV,INV_PROJECTION_MATRIX)-z0);
  vec3 transmitted=refract(gaze,normal_w,.7502);
  vec3 ray=mat3(VIEW_MATRIX)*transmitted;
  float capped=min(depth,min(channel.z+.12,1.9));
  float travel=capped/max(.42,-ray.z);
  vec3 bottom=VERTEX+ray*travel;
  vec2 target=.5+.5*lens*bottom.xy/max(.1,-bottom.z);
  vec2 warped=mix(SCREEN_UV,target,.48*inside_view(target)*smoothstep(.018,.38,channel.z));
  float path=eye_depth(warped,INV_PROJECTION_MATRIX)-z0;
  if(path<=.018 || gaze.y>0.){warped=SCREEN_UV;}else{depth=path;}
  vec3 scene=texture(scene_tex,warped).rgb;
  float pool=smoothstep(.14,1.94,channel.z+waves.x*.07+shade*.1);
  vec3 scatter=mix(vec3(.225,.336,.231),vec3(.068,.226,.19),pool);
  scatter=mix(scatter,vec3(.194,.232,.163),rain*.63);
  scatter*=light*(.86+.23*shade);
  // Beer-Lambert absorption over the camera path. Warm colours disappear
  // first. Use the surveyed floor as a cap at grazing view angles.
  float metres=min(depth*distance_m/max(.05,z0),(channel.z+.1)/max(.21,-gaze.y));
  vec3 trans=exp(-vec3(1.28,.9,1.03)*metres*(1.+.67*rain));
  vec3 water=scene*trans+scatter*(1.-trans);
  if(pond>.5){
   vec3 silt=mix(vec3(.083,.071,.029),vec3(.173,.145,.061),shade);
   water=mix(scene,light*silt,.57);
   water=mix(water,sky,.065+.39*pow(1.-angle,3.));
  }else if(gaze.y>0.){
   // Snell window when looking up from below the waterline.
   float window=smoothstep(.628,.702,angle);
   water=mix(vec3(.033,.157,.139)*light+.11*sky,mix(scene,sky,.23),window);
   float slant=pow(max(0.,dot(gaze,sun)),5.);
   float rays=texture(currents,uv*vec2(.32,.21)+waves*.08-t*.014).r;
   float beam=smoothstep(.025,.49,sun.y)*(1.-mist_cover*.91);
   water+=vec3(.54,.78,.67)*light*(.043+.23*slant*beam)*rays;
   water+=vec3(.1,.17,.12)*beam*(.39+waves.y)*smoothstep(.0,.58,angle);
   water=mix(water,vec3(.183,.398,.371)*light,1.-exp(-.113*distance_m));
  }else{
   vec4 hit=shoreline(VERTEX,mat3(VIEW_MATRIX)*reflected,SCREEN_UV,lens,INV_PROJECTION_MATRIX);
   float cover=hit.a*smoothstep(-.034,.044,reflected.y);
   vec3 environment_image=village_reflection(w,reflected,.16+rain*.25,SURFACE_QUALITY,sky,.12+.88*light);
   vec3 mirror=mix(environment_image,hit.rgb,cover);
   // Screen-space searches can miss the underside of a horizontal deck.
   // Use the same five deck footprints as the collision geometry to close
   // that gap and block the direct sun where the ray passes under a span.
   float underside=bridge_mask(w,reflected);
   float shelter=bridge_mask(w,sun);
   mirror=mix(mirror,vec3(.194,.188,.174)*light,underside);
   water*=1.-shelter*.39;
   // Water's normal-incidence reflectivity is 2%. Compensate for the
   // display-referred colour buffer in the compatibility renderer.
   float fresnel=.0204+.9796*pow(1.-angle,5.);
   float weight=mix(fresnel,sqrt(fresnel),.84)*smoothstep(.0,.137,depth);
   water=mix(water,mirror,weight);
   float direct=(1.-max(cover,shelter))*(1.-mist_cover*.97)*smoothstep(-.04,.14,sun.y);
   float sparkle=.48*pow(glint,67.)+1.36*pow(glint,1260.);
   water+=mix(vec3(1.,.951,.83),vec3(1.,.54,.19),sky_tint.a)*direct*sparkle;
   water+=vec3(.56,.71,.87)*(1.-max(cover,underside))*pow(lunar,450.)*.37*(1.-mist_cover);
   float contact=max(keel(uv,hull_a),keel(uv,hull_b));
   water=mix(water,vec3(.065,.093,.081)*light,contact*.68);
  }
  float white=clamp(foam+drops*.21+splash*.65,0.,.79);
  water=mix(water,vec3(.81,.956,.906)*light,white);
  float fog=smoothstep(26.,128.,distance_m)*(1.+mist_cover*.26);
  ALBEDO=mix(water,sky_tint.rgb,gaze.y>0. ? .0 : min(.92,fog*.76));
  ALPHA=1.;
 }
