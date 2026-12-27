// The original meshes have vertex colours but no UVs or tangents. Keep
// the material in its local rest frame, even when a panel dents or opens.
#include "res://vehicle_light.gdshaderinc"
uniform sampler2D grain : source_color,filter_linear_mipmap,repeat_enable,hint_default_white;
uniform sampler2D grain_rough : filter_linear_mipmap,repeat_enable,hint_default_white;
uniform float rough=.64;
uniform float metal=0.;
// coat strength, top roughness, directionality, flake density
uniform vec4 layers=vec4(0.);
uniform float scale_m=1.;
#ifdef CRASHED
uniform bool lens;
uniform vec2 lamps;
uniform vec4 socket;
varying float bent;
#endif
varying vec3 paint_at;
varying vec3 weights;
varying vec3 fibre;
varying vec2 top;
varying float brush;

void vertex(){
 paint_at=VERTEX;
 weights=pow(abs(NORMAL),vec3(3.4));
 weights/=max(.001,weights.x+weights.y+weights.z);
 vec3 axis=abs(NORMAL.z)<.8 ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
 fibre=mat3(MODELVIEW_MATRIX)*axis;
#ifdef CRASHED
 body=VERTEX+pivot;
 VERTEX=fold(body)-pivot;
 bent=smoothstep(.002,.056,length(VERTEX-paint_at));
#endif
 if(!OUTPUT_IS_SRGB) COLOR.rgb=mix(pow((COLOR.rgb+.055)/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(.04045)));
}

float enamel_seed(vec3 p){
 vec3 q=fract(floor(p)*vec3(.1031,.103,.0973));
 q+=dot(q,q.yxz+33.33);
 return fract((q.x+q.y)*q.z);
}
float schlick_edge(float c){
 float e=1.-clamp(c,0.,1.);
 return e*e*e*e*e;
}

void fragment(){
 vec3 origin=paint_at*scale_m;
 vec3 base=texture(grain,origin.zy).rgb*weights.x+texture(grain,origin.xz).rgb*weights.y+texture(grain,origin.xy).rgb*weights.z;
 vec2 oblique=origin.xy+origin.z*vec2(.928,-.637);
 float variance=texture(grain_rough,oblique).r-.68;
 vec3 tint=COLOR.rgb*base;
 float near_view=1.-smoothstep(7.,18.,length(VERTEX));
 float bend=0.;
 vec3 n=NORMAL;
#ifdef CRASHED
 bend=bent;
 vec3 sheet=cross(dFdx(VERTEX),dFdy(VERTEX));
 sheet*=inversesqrt(max(1.e-18,dot(sheet,sheet)));
 n=normalize(mix(n,dot(sheet,n)<0. ? -sheet : sheet,.74*bent));
#endif
 float nv=clamp(dot(n,VIEW),0.,1.);
 float wet=finish_wet*near_view;
 float coat=layers.x*(1.-bend*.68);
 float polish=clamp(layers.y+.22*variance-.066*wet+.11*bend,.125,.58);
 float micro=clamp(rough+.49*variance+.19*bend,.14,.94);
 float grain_glow=0.;
 float shine=0.;
 brush=0.;
 float metallic=metal;
 if(metal>.5){
  // The baked alloy batch includes dark axle steel, chrome trim and
  // silvered lamp inserts. Keep the recesses dark on both types of rim.
  float value=dot(COLOR.rgb,vec3(.26,.61,.13));
  shine=smoothstep(.32,.65,value);
  micro+=.29*(1.-shine);
  brush=layers.z*mix(.45,1.,shine);
  tint=mix(tint,min(vec3(1.),tint*1.13),shine);
  if(finish_detail>0){
   float lines=texture(grain_rough,oblique*vec2(.25,5.4)).r-.63;
   micro+=lines*.31;
  }
 }else if(coat>0.){
  // Flakes live underneath the transparent film. Integrate them away
  // as their projected size drops below one pixel to prevent shimmer.
  float coverage=1.-smoothstep(.46,1.74,length(fwidth(paint_at))*217.);
  if(finish_detail>0 && coverage>.001){
   float fleck=enamel_seed(paint_at*217.);
   float dot_mask=smoothstep(.82,.99,fleck)*coverage*layers.w;
   grain_glow=dot_mask*(.026+.064*(1.-nv));
   micro-=.105*dot_mask;
  }
  coat=mix(coat,.92,wet*.43);
  tint*=1.-wet*.084;
 }
 micro=clamp(micro-.07*wet,.14,.97);
 top=vec2(coat,polish);
 vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
 vec3 world_position=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 radiance=vehicle_reflection(world_position,ray,metal>.5 ? micro : polish);
 // Fine dust is dry powder; wet laterite is darker and thicker.
 vec2 grime=vec2(0.);
 if(!showroom && max(road_grime.x,road_grime.y)>.008){
  grime=body_grime(paint_at);
  vec3 dust_colour=vec3(.52,.36,.23);
  vec3 clay_colour=mix(vec3(.47,.253,.115),vec3(.245,.115,.048),road_grime.z);
  if(!OUTPUT_IS_SRGB){dust_colour=pow(dust_colour,vec3(2.2));clay_colour=pow(clay_colour,vec3(2.2));}
  tint=mix(tint,dust_colour,grime.x*.72);
  tint=mix(tint,clay_colour,grime.y*.93);
  float covered=max(grime.x*.66,grime.y*.92);
  coat*=1.-covered*.92;
  radiance*=1.-covered*.86;
  micro=mix(micro,.88,covered*.87);
  metallic*=1.-covered;
  top=vec2(coat,polish);
 }
 float edge=schlick_edge(nv);
 vec3 glint=vec3(0.);
 if(metal>.5){
  float plating=mix(.22,.96,shine)*(1.-.33*bend);
  glint=radiance*mix(tint,vec3(1.),.31+edge*.5)*plating*(1.-.55*micro);
 }else if(coat>0.){
  float fresnel=.052+.948*edge;
  glint=radiance*(fresnel+.068)*coat*(1.-.58*polish)+grain_glow*finish_day;
  tint*=1.-.46*coat*fresnel;
 }
#ifdef CRASHED
 float broken=body.x>0. ? lamps.x : lamps.y;
 if(lens && body.z>0.)tint=mix(tint,vec3(.025),broken*.96);
 if(broken>.5 && socket.w>0. && body.z>socket.z){
  vec2 q=(vec2(abs(body.x),body.y)-socket.xy)/socket.w;
  float radius=length(q);
  if(radius<1.){
   float teeth=abs(fract(atan(q.y,q.x+.0001)*1.91+.28)-.5);
   float shards=smoothstep(.9,.99,radius+teeth*(.75+.5*q.x));
   tint=mix(vec3(.038,.034,.031),vec3(.36,.38,.39),shards);
   glint=vec3(0.);
   metallic=.12;
   micro=.72-shards*.47;
   top.x=0.;
  }
 }
#endif
 NORMAL=n;
 ALBEDO=tint;
 METALLIC=metallic;
 ROUGHNESS=micro;
 SPECULAR=.31;
 EMISSION=glint;
}

// Trowbridge-Reitz distribution, stretched along the brushing direction.
// The low preset uses an isotropic lobe and folds the topcoat into it.
float distribution(float nh,float ht,float r,float stretch){
 float a=r*r;
 float ax=a*(1.+stretch);
 float ay=a/(1.+stretch);
 float u=ht*ht;
 float v=max(0.,1.-nh*nh-u);
 float d=u/(ax*ax)+v/(ay*ay)+nh*nh;
 return 1./max(.00001,PI*ax*ay*d*d);
}
float visibility(float nv,float nl,float r){
 float k=.5*r*r;
 return .25*nl/((nv*(1.-k)+k)*(nl*(1.-k)+k));
}
void light(){
 float nl=max(0.,dot(NORMAL,LIGHT));
 if(nl>0.){
  float nv=max(.015,dot(NORMAL,VIEW));
  vec3 h=normalize(VIEW+LIGHT);
  float nh=clamp(dot(NORMAL,h),0.,1.);
  float f=schlick_edge(dot(VIEW,h));
  vec3 energy=ATTENUATION*LIGHT_COLOR/PI;
  float trans=1.-top.x*(.04+.96*f);
  DIFFUSE_LIGHT+=energy*ALBEDO*nl*(1.-METALLIC)*trans;
  float ht=0.;
  float stretch=0.;
  float r=ROUGHNESS;
  if(finish_detail==0)r=mix(r,top.y,top.x*.74);
  else if(brush>0.){
   vec3 t=fibre-NORMAL*dot(fibre,NORMAL);
   ht=dot(t,h)*inversesqrt(max(.0001,dot(t,t)));
   stretch=brush;
  }
  float base=distribution(nh,ht,r,stretch)*visibility(nv,nl,r);
  vec3 spec=mix(mix(vec3(.034),ALBEDO,METALLIC),vec3(1.),f)*base*trans;
  if(finish_detail>0 && top.x>.001){
   float layer=distribution(nh,0.,top.y,0.)*visibility(nv,nl,top.y);
   spec+=vec3(1.-trans)*layer;
  }
  SPECULAR_LIGHT+=energy*min(vec3(2.),spec)*SPECULAR_AMOUNT;
 }
}
