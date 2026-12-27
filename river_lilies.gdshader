shader_type spatial;
render_mode cull_disabled;
#include "river_waves.gdshaderinc"

void vertex(){
 vec3 offset=vec3(0.);
 vec2 slope=vec2(0.);
 swell(VERTEX.xz,offset,slope);
 VERTEX+=offset;
 NORMAL=normalize(NORMAL+vec3(slope.x,0.,slope.y));
}
void fragment(){
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 vec2 p=UV;
 float r=length(p);
 float angle=atan(p.y,p.x+.00001);
 float veins=1.-smoothstep(.0,.092,abs(sin(8.*angle+.33*sin(7.*r)))*r);
 // Flower petal UVs are zero. Leaf veins taper towards the notched rim.
 float tint=veins*smoothstep(.02,.33,r)*(1.-smoothstep(.69,.98,r));
 ALBEDO=COLOR.rgb*(.82+.16*r)+vec3(.065,.088,.018)*tint;
 SPECULAR=.19;
 ROUGHNESS=.44;
}
