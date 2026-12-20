shader_type spatial;
render_mode cull_disabled;
#include "river_light.gdshaderinc"
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float grain=texture(silt,w.xz*.62).r;
 float soil=texture(silt,w.xz*.117).r;
 float y=w.y+.098*(soil-.5)+.06*(grain-.5);
 vec3 clay=mix(vec3(.047,.039,.024),vec3(.155,.107,.059),smoothstep(-.223,-.071,y));
 clay=mix(clay,vec3(.076,.111,.035),smoothstep(-.101,.005,y));
 vec3 sand=mix(vec3(.068,.194,.124),vec3(.42,.445,.29),smoothstep(.25,.72,soil+.19*(grain-.5)));
 sand=mix(sand,vec3(.027,.148,.143),smoothstep(.63,2.24,-y)*.77);
 vec3 bed=mix(clay,sand,smoothstep(.22,.49,-y));
 float caustics=caustic(w);
 ALBEDO=bed*(.57+.48*soil+.44*grain)+caustics*vec3(.29,.37,.235);
 ROUGHNESS=.59+.35*smoothstep(-.24,.0,w.y);
 if(!FRONT_FACING){NORMAL=-NORMAL;}
}
