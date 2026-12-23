shader_type spatial;
render_mode cull_disabled;
#include "res://crumple.gdshaderinc"
uniform sampler2D grain:source_color,filter_linear_mipmap,repeat_enable,hint_default_white;
uniform float rough;
uniform float metal;
uniform bool lens;
uniform vec2 lamps;
uniform vec4 socket;
varying vec3 weights;
varying float bent;
void vertex() {
 body = VERTEX+pivot;
 weights = pow(abs(NORMAL),vec3(3.4));
 weights /= max(0.001, weights.x+weights.y+weights.z);
 VERTEX = fold(body)-pivot;
 bent = smoothstep(0.002,0.056,length(VERTEX+pivot-body));
 if (!OUTPUT_IS_SRGB) COLOR.rgb = mix(pow((COLOR.rgb+vec3(0.055))/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(0.04045)));
}
void fragment() {
 vec3 p = body * 0.92;
 vec3 base = texture(grain,p.zy).rgb*weights.x + texture(grain,p.xz).rgb*weights.y + texture(grain,p.xy).rgb*weights.z;
 float broken = body.x>0.0 ? lamps.x : lamps.y;
 float dead = lens && body.z>0.0 ? broken : 0.0;
 ALBEDO = mix(COLOR.rgb*base,vec3(0.025),dead*0.96);
 ROUGHNESS = min(1.0, rough+bent*0.1);
 METALLIC = metal;
 // Darken the fluted metal inserts with the glass. A few triangular
 // remnants catch light around the broken edge inside the chrome bezel.
 if (broken>0.5 && socket.w>0.0 && body.z>socket.z) {
  vec2 q=(vec2(abs(body.x),body.y)-socket.xy)/socket.w;
  float radius=length(q);
  if (radius<1.0) {
   float teeth=abs(fract(atan(q.y,q.x+0.0001)*1.91+0.28)-0.5);
   float shards=smoothstep(0.9,0.99,radius+teeth*(0.75+0.5*q.x));
   ALBEDO=mix(vec3(0.038,0.034,0.031),vec3(0.36,0.38,0.39),shards);
   METALLIC=0.12;
   ROUGHNESS=0.72-shards*0.47;
  }
 }
 // Reconstruct the normal of a bent panel without flattening undamaged paint.
 vec3 sheet = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 if(dot(sheet,NORMAL)<0.0) sheet = -sheet;
 NORMAL = normalize(mix(NORMAL,sheet,0.74*bent));
}
