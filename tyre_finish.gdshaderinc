// Both pressurised and collapsed tyres use the original wheel-space
// position. Tread, wet rubber and clay follow the wheel through a turn.
#include "res://vehicle_light.gdshaderinc"
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D grain_rough : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool axle=false;
uniform float radius=.34;
uniform float rubber_wear=0.;
varying vec3 rubber_local;
varying float flex;

float clay_seed(vec2 p) {
 vec3 s=fract(p.xyx*vec3(.1031,.103,.0973));
 s+=dot(s,s.yzx+33.33);
 return fract((s.x+s.y)*s.z);
}
float clay_grain(vec2 p) {
 vec2 i=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(clay_seed(i),clay_seed(i+vec2(1.,0.)),f.x),
            mix(clay_seed(i+vec2(0.,1.)),clay_seed(i+1.),f.x),f.y);
}

void fragment(){
 // Oblique planar sampling keeps the local texture continuous around
 // the shoulder. Spare tyres, rubber grips and trim skip all wheel masks.
 vec2 patch_uv=rubber_local.yz+rubber_local.x*vec2(.73,-.94);
 vec3 pores=texture(grain,patch_uv*2.5).rgb;
 float rough=texture(grain_rough,patch_uv*2.5).r;
 float dirt=0.;
 float cut=0.;
 float scuff=0.;
 float near_wheel=1.-smoothstep(6.,18.,length(VERTEX));
 float tread=0.;
 if(axle){
  float r=max(.01,radius);
  float radial=length(rubber_local.yz)/r;
  float bead=smoothstep(.56,.61,radial)*(1.-smoothstep(.61,.69,radial));
  float shoulder=smoothstep(.71,.96,radial);
  tread=smoothstep(.926,.99,radial);
  // Silt stays in the shoulder blocks and at the bead. Worn tread
  // faces and the original, lighter ivory band retain much less.
  float ivory=smoothstep(.23,.39,COLOR.r);
  vec2 mud_uv=rubber_local.yz+vec2(.52,.67)*rubber_local.x;
  float footprint=length(fwidth(mud_uv));
  float coarse=mix(clay_grain(mud_uv*16.),.5,smoothstep(.024,.075,footprint));
  float fleck=finish_detail>0 ? mix(clay_grain(patch_uv*61.),.5,smoothstep(.008,.022,footprint)) : .5;
  float silt=clamp((rough-.86)*3.3+(pores.g-.92)*2.,-.23,.23);
  float coat=.24*bead+.48*shoulder-.21*tread;
  float clumps=coarse*.55+fleck*.45+silt;
  dirt=clamp(1.12*rubber_wear,0.,1.)*(.11+.89*smoothstep(.54,.99,clumps+coat))*(1.-.93*ivory);
  if(finish_detail>0){
   // Sixty staggered tread blocks with a short angled cut. Fade the
   // repeating grooves before their screen footprint drops below a pixel.
   float x=abs(rubber_local.x)/r;
   float angle=atan(rubber_local.y,rubber_local.z);
   float blocks=angle*(60./6.2831853)+2.82*x+step(0.,rubber_local.x)*.45;
   float fade=1.-smoothstep(.11,.43,fwidth(blocks));
   float gap=abs(fract(blocks)-.5);
   cut=(1.-smoothstep(.052,.135,gap))*fade*tread*near_wheel;
   float rib=radial*44.;
   float ridges=1.-smoothstep(.05,.22,abs(fract(rib)-.5));
   scuff=ridges*(1.-smoothstep(.11,.48,fwidth(rib)))*near_wheel*(1.-tread)*(1.-ivory);
   dirt=clamp(dirt+.17*cut*rubber_wear,0.,1.);
  }
 }
 if(axle && !showroom){
  float deposits=max(road_grime.x*.78,road_grime.y);
  float radial=length(rubber_local.yz)/max(.01,radius);
  float shoulder=smoothstep(.61,.94,radial);
  float clump=clay_grain(patch_uv*27.);
  float mask=smoothstep(.2,.82,clump+.24*shoulder);
  dirt=clamp(dirt+deposits*mask*(.48+.68*shoulder),0.,1.);
 }
 float damp=clamp(max(finish_wet*(.83+.17*tread),road_grime.z*.8),0.,1.);
 vec3 rubber=COLOR.rgb*mix(vec3(1.),pores,.77)*(1.04+.18*scuff-.18*damp);
 vec3 clay=mix(vec3(.53,.337,.202),vec3(.32,.184,.109),damp);
 float caked=clamp((rough-.86)*4.85+.86,.49,1.22);
 vec3 base=mix(rubber,clay*caked,dirt*.94)*(1.-flex*.63)*(1.-cut*.48);
 if(!OUTPUT_IS_SRGB)base=mix(pow((base+vec3(.055))/1.055,vec3(2.4)),base/12.92,lessThan(base,vec3(.04045)));
 ALBEDO=base;
 ROUGHNESS=clamp(.82+.81*(rough-.86)+.07*dirt+.12*cut-.08*scuff-.48*damp,.28,.98);
 SPECULAR=.3+.18*damp;
 METALLIC=0.;
}
