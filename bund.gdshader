shader_type spatial;
render_mode cull_disabled;
#include "res://ground_detail.gdshaderinc"
#include "res://ground_noise.gdshaderinc"
uniform sampler2D thatch : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
 vec2 p=world.xz;
 float blade=step(COLOR.r,COLOR.g)*smoothstep(.123,.14,world.y);
 float amount=relief_range(length(VERTEX))*(1.-blade)*smoothstep(.0,.085,world.y);
 vec2 tile=p/1.19;
 vec2 dx=dFdx(tile);
 vec2 dy=dFdy(tile);
 vec3 hit=stone_hit(tile,relief_slope(VIEW,NORMAL,mat3(INV_VIEW_MATRIX)),amount,dx,dy);
 vec4 g=textureGrad(gravel,hit.xy,dx,dy);
 float fibre=texture(thatch,p/1.35).r;
 float cover=grain(p*2.4);
 float crumb=grain(p*11.1);
 // Height and local cover give each ridge a drier, trampled crown.
 // Retain the green of the upright blades, without painting straight
 // stripes along the boundaries of the original turf triangles.
 float dry=smoothstep(.004,.159,world.y+.096*(g.b-.5)+.06*(cover-.5));
 float root=smoothstep(.70,1.,COLOR.g/max(.01,COLOR.r));
 float grass=smoothstep(.52,.88,.52*cover+.20*crumb+.53*(fibre-.38)+.11*root);
 vec3 mud=mix(vec3(.163,.088,.050),vec3(.346,.195,.106),dry);
 vec3 turf=mix(vec3(.071,.106,.032),vec3(.259,.257,.075),fibre);
 vec3 bank=mix(mud,turf,grass)*(.32+.71*g.b+.37*crumb+.27*fibre);
 ALBEDO=mix(bank*hit.z,COLOR.rgb*.73,blade);
 NORMAL=relief_normal(NORMAL,mat3(VIEW_MATRIX),(g.rg*2.-1.)*(.54+.52*amount)*(1.-blade));
 ROUGHNESS=mix(.62,.74+.22*g.a,dry);
 SPECULAR=.06;
}
