#include "res://grime_mask.gdshaderinc"
// Low-frequency radiance for reflective finishes in the compatibility
// renderer. Use the actual sky colours, plus a broken tree line and earth.
// The direction is fixed to the world, never to the observer or the car.
uniform vec4 finish_sky : source_color = vec4(.77,.87,.93,0.);
uniform vec4 finish_zenith : source_color = vec4(.18,.37,.58,1.);
uniform float finish_day=1.;
uniform float finish_wet=0.;
uniform int finish_detail=2;
uniform bool showroom=false;

vec3 finish_env(vec3 ray, float roughness) {
 float blur=.012+roughness*roughness*.61;
 float y=ray.y;
 if(showroom){
  float strip=abs(y-.56+.15*ray.x-.17*ray.z);
  float card=1.-smoothstep(.095,.1+blur,strip);
  float base=smoothstep(-.13-blur,.04+blur,y);
  return mix(vec3(.34,.32,.29),vec3(.14,.16,.19),base)+
     vec3(.86,.9,.96)*card+vec3(.37)*smoothstep(.68-blur,.76+blur,y);
 }
 float ground=smoothstep(-.13-blur,-.04+blur,y);
 float crown=.048+.115*ray.x*ray.z;
 if(finish_detail>0){
  crown+=.078*sin(14.*ray.x+9.*ray.z)+.041*sin(31.*ray.z-27.*ray.x);
  if(finish_detail==2)crown+=.013*sin(133.*ray.x+103.*ray.z);
 }
 float band=smoothstep(crown-blur,crown+blur,y);
 vec3 sky=mix(finish_sky.rgb,finish_zenith.rgb,smoothstep(.04,.96,y));
 float lightness=.09+.91*finish_day;
 vec3 field=mix(vec3(.26,.22,.18)*(1.-.38*finish_wet),vec3(.048,.103,.089),ground);
 vec3 reflection=mix(field*lightness,sky*(.27+.73*finish_day),band);
 return mix(reflection,vec3(.32,.35,.37)*lightness,roughness*.47);
}

#include "res://reflection_field.gdshaderinc"
vec3 vehicle_reflection(vec3 position,vec3 ray,float roughness){
 vec3 fallback=finish_env(ray,roughness);
 if(showroom)return fallback;
 return village_reflection(position,ray,roughness,finish_detail,fallback,(.12+.88*finish_day)*(1.-.22*finish_wet));
}
