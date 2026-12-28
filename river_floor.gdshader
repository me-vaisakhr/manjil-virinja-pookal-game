shader_type spatial;
render_mode cull_disabled;
#include "res://river_light.gdshaderinc"
#include "res://ground_noise.gdshaderinc"
#include "res://ground_detail.gdshaderinc"
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float sediment=texture(silt,w.xz*.62).r;
 float soil=texture(silt,w.xz*.117).r;
 float y=w.y+.098*(soil-.5)+.06*(sediment-.5);
 float cloud=grain(w.xz*.5);
 // Match the dry bank exactly. Underwater, reuse its filtered pebble
 // material without tracing a second parallax ray through the water.
 float metres=length(VERTEX);
 float amount=.42*relief_range(metres)*smoothstep(-.17,0.,w.y);
 vec2 tile=gravel_uv(w.xz,cloud);
 vec2 dx=dFdx(tile);
 vec2 dy=dFdy(tile);
 vec3 hit=stone_hit(tile,relief_slope(VIEW,NORMAL,mat3(INV_VIEW_MATRIX)),amount,dx,dy);
 vec4 chips=textureGrad(gravel,hit.xy,dx,dy);
 vec3 clay=river_sand(w.y,cloud,chips)*hit.z;
 float close0=1.-smoothstep(5.,21.,metres);
 float submerged=smoothstep(.18,.4,-y);
 float deep=smoothstep(.49,2.29,-y);
 // Slow cross-stream ridges in deposited sand, broken up by pockets
 // of smooth gravel. They stay anchored while the projected light moves.
 float phase=w.z*22.+w.x*3.1+soil*9.+cloud*5.+sediment*.68;
 float ridges=(1.-smoothstep(.48,2.8,fwidth(phase)))*smoothstep(.18,.72,soil);
 float stones=(1.-smoothstep(.58,.90,chips.a))*smoothstep(.16,.59,sediment);
 vec3 sand=mix(vec3(.119,.102,.068),vec3(.475,.353,.202),smoothstep(.23,.76,soil+.26*(sediment-.5)));
 sand*=.84+.3*sediment+.125*ridges*sin(phase);
 vec3 quartz=mix(vec3(.044,.054,.043),vec3(.489,.391,.28),smoothstep(.24,.75,chips.b));
 sand=mix(sand,quartz,stones*.87)*(.46+1.08*chips.b);
 // Selective light loss on the way down. The surface shader handles
 // the return path for above-water views and the dive camera adds mist.
 sand*=mix(vec3(1.),vec3(.37,.72,.77),deep);
 vec3 bed=mix(clay,sand,submerged);
 float focus=caustic(w);
 ALBEDO=bed*(1.+focus*vec3(1.35,1.65,1.47));
 ROUGHNESS=mix(.59,.57+.42*chips.a,smoothstep(-.24,.0,w.y));
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 vec2 gradient=(chips.rg*2.-1.)*mix(.65+.54*amount,.34+.51*stones,submerged);
 gradient.y+=.116*submerged*ridges*cos(phase);
 NORMAL=relief_normal(NORMAL,mat3(VIEW_MATRIX),gradient*close0);
 SPECULAR=mix(.14,.044,smoothstep(-.235,0.,w.y));
}
