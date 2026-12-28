shader_type spatial;
render_mode cull_disabled;
#include "res://ground_noise.gdshaderinc"
#include "res://ground_detail.gdshaderinc"
varying vec3 world;
varying vec3 base_n;
#include "res://wet_road.gdshaderinc"
uniform float road_film=0.;
uniform sampler2D road_wear : filter_linear_mipmap, repeat_enable;
uniform sampler2D thatch : filter_linear_mipmap, repeat_enable;

void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 base_n=normalize(mat3(MODEL_MATRIX)*NORMAL);
}

uniform sampler2D paths : filter_linear,repeat_disable;
uniform float deck_y;
uniform float channel_x;
uniform float deck_half;
void fragment(){
 vec2 uv=world.xz;
 float x=uv.x;float z=uv.y;
 vec4 section=texture(routes,vec2((z+1024.25)/2048.,.5));
 vec2 spine=vec2(section.r,texture(routes,vec2((x+1024.25)/2048.,.5)).g);
 vec2 village=abs(uv-spine);
 float ns=min(village.x,distance_to_roads(x,z,1./6.));
 float ew=min(village.y,distance_to_roads(z,x,5./6.));
 float d=min(ns,ew)-1.7*(1.-smoothstep(5.5,11.,max(ns,ew)))*smoothstep(58.,97.,length(uv));
 // Swept areas for coaches and goods lorries turning off the highway.
 vec2 bay=abs(vec2(x+6.,abs(z)-60.5))-vec2(8.1,11.1);
 vec2 bayEW=abs(vec2(abs(x-10.5)-66.2,z+5.))-vec2(11.7,8.1);
 float turning=min(length(max(bay,vec2(0.))),length(max(bayEW,vec2(0.))));
 float center=d;
 d=min(d,turning);
 float distance0=length(VERTEX);
 float near0=1.-smoothstep(5.,21.,distance0);
 float cloud=grain(uv*.5);
 float dirt=grain(uv*4.4);
 float wear=texture(hollows,uv/67.).r;
 vec2 diagonal=vec2(x*.8+z*.6,z*.8-x*.6);
 float patchiness=texture(hollows,diagonal/143.+vec2(.37,.19)).r;
 // Anchor the survey, broad paint masks, wet film and road markings to
 // world space. Only the local grains and cuts move along the view ray.
 float hollow=.68*wear+.32*patchiness+.043*(dirt-.5);
 float pool0=standing_depth(hollow);
 float range0=relief_range(distance0)*(1.-pool0);
 vec2 sight=relief_slope(VIEW,NORMAL,mat3(INV_VIEW_MATRIX));
 float loose=smoothstep(2.62,3.83,d);
 float shore=max(section.b-x,x-section.a);
 float height_scale=mix(.39,mix(.42,1.,smoothstep(0.,1.34,shore)),loose);
 // Leave kerbs and the expansion joint where the collision mesh puts them.
 float end_gap=deck_half-abs(x-channel_x);
 bool deck=end_gap>=-.64 && ew<3.86 && world.y>deck_y-.15;
 if(deck){range0*=smoothstep(.0,.18,abs(end_gap-.20))*(1.-smoothstep(2.94,3.2,ew));}
 vec2 tile=gravel_uv(uv,cloud);
 vec2 dx=dFdx(tile);
 vec2 dy=dFdy(tile);
 vec3 gravel_hit=stone_hit(tile,sight,range0*height_scale,dx,dy);
 vec4 chips=textureGrad(gravel,gravel_hit.xy,dx,dy);
 vec2 shift=(gravel_hit.xy-tile)*1.29;
 vec2 offset=vec2(.8*shift.x+.6*shift.y,.8*shift.y-.6*shift.x);
 vec2 fine_uv=diagonal/.79+vec2(.42,.81);
 vec4 fine=textureGrad(gravel,fine_uv+offset/.79,dFdx(fine_uv)*.847,dFdy(fine_uv)*.847);
 vec2 slopes=chips.rg*2.-1.;
 vec2 q=fine.rg*2.-1.;
 // Undo the fine layer rotation before combining its slopes.
 vec2 fine_slopes=vec2(.8*q.x-.6*q.y,.6*q.x+.8*q.y);
 float fibre=texture(thatch,uv/1.35).r;
 float detail=mix(chips.b,fine.b,.37);
 float grit=detail*.74+dirt*.26;
 float verge=d+.24*(dirt-.5)+.47*(cloud-.5)+.39*(detail-.5);
 float path=abs(z-(12.+.58*sin(x*.62)))+max(0.,max(3.-x,x-21.));
 path=min(path,abs(z-(23.+.48*sin(x*.45)))+max(0.,max(-8.-x,x-20.)));
 path=min(path,abs(z-(5.+.33*sin(x)))+max(0.,max(-7.-x,x)));
 path=min(path,abs(z-1.)+max(0.,max(2.-x,x-20.)));
 path=min(path,abs(x-(43.+.72*sin(z*.5)))+max(0.,max(-23.-z,z+11.)));
 path=min(path,abs(z+36.)+max(0.,max(-8.-x,x)));
 path=min(path,abs(z+4.)+max(0.,max(2.-x,x-11.)));
 // Compacted tracks, graded shoulders, worn paths and tufts growing
 // back through the margins. Keep the gate paths from the village plan.
 float track=texture(paths,uv/2048.0+vec2(.5)).r;
 float fringe=.48*(cloud-.5)+.71*(dirt-.5)+1.4*(fibre-.5);
 float grass=smoothstep(3.98,5.29,verge+fringe)*smoothstep(.44,1.39,path+fringe);
 grass*=1.-smoothstep(.19,.84,track-.33*fringe);
 verge=min(verge,min(length(vec2(max(0.,888.-abs(x)),max(0.,ew-8.))),length(vec2(max(0.,948.-abs(z)),max(0.,ns-8.)))));
 float asphalt=1.-smoothstep(3.30,3.49,verge);
 float moisture=smoothstep(.29,.72,patchiness*.52+wear*.28+cloud*.2);
 vec3 meadow=mix(vec3(.216,.233,.073),vec3(.063,.126,.048),moisture);
 meadow*=.36+.15*cloud+.27*dirt+.86*fibre;
 meadow+=vec3(.212,.135,.046)*smoothstep(.72,.92,fibre);
 // Iron-rich earth, pale compacted dust, rusty nodules and lighter chips.
 float dust=smoothstep(.22,.77,.43*wear+.25*cloud+.32*dirt-.08*moisture);
 float stone=(1.-smoothstep(.61,.91,chips.a))*smoothstep(.16,.54,wear+.19*(dirt-.5));
 vec3 soil=mix(vec3(.273,.122,.077),vec3(.477,.274,.155),dust);
 soil*=.44+.84*detail+.23*dirt;
 vec3 quartz=mix(vec3(.126,.072,.045),vec3(.616,.446,.3),smoothstep(.27,.79,chips.b));
 soil=mix(soil,quartz,stone*(.22+.37*dirt));
 soil+=vec3(.15,.109,.051)*smoothstep(.78,.92,fibre)*grass;
 vec3 ground=mix(soil,meadow,grass);
 ground=mix(ground,vec3(.255,.193,.074)*(.26+1.46*fibre),grass*(1.-grass)*1.82);
 // The two extra lanes in the route table follow both riverbanks.
 float sand=(1.-smoothstep(.06,1.34,shore+fringe*smoothstep(0.,.7,shore)))*(1.-smoothstep(.16,.57,world.y));
 ground=mix(ground,river_sand(world.y,cloud,chips),sand);
 grass*=1.-sand;

 // A patched and sun-bleached surface with fines at the shoulder. The
 // slowly warped fracture field breaks up over newer repairs.
 float repair=smoothstep(.577,.642,.76*wear+.24*cloud+.088*(dirt-.5));
 vec2 fault=vec2(.946*x-.325*z,.325*x+.946*z)+vec2(wear,patchiness)*1.26;
 // The road tile is a cut below grade. Start at the intact surface
 // and trace only the pixels on a fracture, in the rotated tile frame.
 vec2 fault_uv=fault/8.;
 vec2 fx=dFdx(fault_uv);
 vec2 fy=dFdy(fault_uv);
 vec4 cut=textureGrad(road_wear,fault_uv,fx,fy);
 float exposed=near0*(1.-.87*repair);
 float erosion=range0*exposed*asphalt;
 if(erosion*cut.g>.002){
  vec2 span=vec2(.946*sight.x-.325*sight.y,.325*sight.x+.946*sight.y)*(.024/8.)*erosion;
  vec2 wall=fault_uv-span*cut.g*min(.48,.00145/max(.0001,length(span)));
  if(SURFACE_QUALITY==2){wall=first_hit(road_wear,fault_uv,span,fx,fy,true,cut.g,11);}
  cut=textureGrad(road_wear,wall,fx,fy);
 }
 float crack=(1.-cut.r)*exposed;
 vec2 tilt=cut.ba*2.-vec2(254./255.);
 vec2 bevel=vec2(.946*tilt.x+.325*tilt.y,-.325*tilt.x+.946*tilt.y)*erosion;
 vec3 road=mix(vec3(.121,.122,.119),vec3(.223,.207,.183),.42*cloud+.58*patchiness);
 road*=1.-.173*repair;
 road*=.49+.74*fine.b+.28*chips.b;
 road+=vec3(.046,.039,.027)*stone*smoothstep(.38,.80,fine.b);
 road*=1.-(.34+.31*dirt)*crack;
 // Chips catch the light on exposed lips, while dust dulls the bottom.
 float lip=length(bevel)*(1.-cut.g*.82);
 road*=1.-.26*cut.g*erosion;
 road+=vec3(.14,.122,.093)*lip*(.28+1.45*fine.b);
 float shoulder=smoothstep(2.43,3.55,verge+.35*(dirt-.5));
 road=mix(road,soil,shoulder*(.22+.27*stone+.26*cloud));
 // Faded roadside aggregate, tyre tracks and a broken centre line outside Kadavu.
 float tracks=1.-smoothstep(.09,.53,abs(abs(center-1.63+.076*(cloud-.5))-.78));
 road*=1.-tracks*(.105+.085*wear);
 float way=ns<ew?z:x;
 float stripe=(1.-smoothstep(.045,.09,center))*step(.6,fract(way/7.3))*smoothstep(115.,148.,length(uv));
 road=mix(road,vec3(.72,.62,.43),stripe*(.32+.38*grit));
 // The bridge has a sealed centre, concrete margins and two steel
 // expansion joints. The riverbed below it uses a separate material.
 float margin=0.;
 if(deck){
  asphalt=1.;
  grass=0.;
  margin=smoothstep(3.19,3.235,ew+.035*(dirt-.5));
  vec3 kerb=vec3(.32,.305,.263)*(.75+.33*dirt+.16*cloud);
  kerb*=1.-.26*smoothstep(3.4,3.72,ew);
  road=mix(road,kerb,margin);
  float joint=abs(end_gap-.20);
  road*=1.-.39*(1.-smoothstep(.011,.038,joint));
  road+=vec3(.060)*(1.-smoothstep(.015,.027,abs(joint-.06)));
 }
 float bare=1.-.85*grass*(1.-asphalt);
 vec3 base=mix(ground,road,asphalt)*mix(1.,gravel_hit.z,bare);
 // Porous ground, exposed ridges and cracks lose their wet film at
 // different rates. Retain dark, irregular margins around shrinking pools.
 float low=smoothstep(.24,.74,hollow+.098*(cloud-.5));
 float porosity=mix(.88,.58,asphalt)+.16*(grit-.5);
 float retention=clamp(.46*low+.33*tracks*asphalt+.42*crack+.18*(1.-porosity),0.,1.);
 float film_water=max(road_film,standing_water*(.29+.72*retention));
 float wet=smoothstep(.14,.86,film_water+.36*(retention-.46)+.11*(grit-.5));
 wet=max(wet*smoothstep(0.,.09,film_water),.37*storm);
 float puddle=pool0*(1.-grass)*(1.-margin)*smoothstep(.955,.998,base_n.y);
 float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
 vec3 rings=vec3(0.);
 if(puddle>.012 && distance0<18.)rings=water_rings(uv,distance0);
 float film=puddle*(1.-.17*min(1.,rings.z));
 float distant=smoothstep(8.,40.,distance0);
 float sheen=asphalt*(1.-margin);
 float aggregate=.51+.17*(grit-.5)+.09*(cloud-.5);
 vec3 damp=base*(1.-mix(.24,.47,asphalt)*wet)+vec3(.018,.023,.028)*sheen*wet*(.45+fres);
 vec3 sky=mix(vec3(.053,.069,.076),vec3(.28,.33,.384),fres);
 float reflectance=(.23+.28*fres)*(1.-.72*distant);
 ALBEDO=mix(damp,sky,film*reflectance)+vec3(.185,.214,.225)*rings.z*puddle;
 float dry=mix(.57+.42*chips.a,.49+.46*fine.a-.064*tracks+.075*crack,sheen);
 dry=mix(dry,.96,grass*(1.-asphalt));
 ROUGHNESS=mix(mix(dry,mix(.79,aggregate,sheen),wet),.225+.13*storm+.19*distant,film);
 vec2 micro=mix(.65*slopes+.41*fine_slopes,.25*slopes+.45*fine_slopes,asphalt);
 micro+=range0*height_scale*bare*slopes*.54+bevel*.93;
 micro*=near0*(1.-film)*(1.-.52*margin);
 micro+=rings.xy*.126*film;
 NORMAL=relief_normal(NORMAL,mat3(VIEW_MATRIX),micro);
 SPECULAR=mix(.044+.074*sheen+wet*(.025+.045*sheen),.245-.07*distant,film);
}
