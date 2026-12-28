// Reuse the opaque scene, its reverse-Z buffer and the sky's vapour tile.
// No reflection camera, extra scene pass or per-frame texture uploads.
#include "res://reflection_trace.gdshaderinc"
#include "res://reflection_field.gdshaderinc"
uniform sampler2D vapour : filter_linear_mipmap, repeat_enable;
uniform vec4 sky_tint : source_color = vec4(.77,.87,.93,0.);
uniform vec4 zenith : source_color = vec4(.08,.32,.58,1.);
uniform vec4 cloud_light : source_color = vec4(1.);
uniform vec4 cloud_shade : source_color = vec4(.5,.57,.65,1.);
uniform float mist_cover=0.;
uniform float drift=0.;
uniform vec3 sun_dir=vec3(0.,1.,0.);
uniform vec3 moon_dir=vec3(0.,-1.,0.);
uniform float light=1.;
uniform int water_detail=2;
#ifdef KADAVU_FIXED_DETAIL
#define SURFACE_QUALITY 0
#else
#define SURFACE_QUALITY water_detail
#endif

// XY = midspan, Z = underside elevation, W = deck half width across river.
uniform vec4 bridge;
uniform vec4 outer_spans;
uniform float half_road;
float bridge_mask(vec3 p, vec3 ray){
 float run=(bridge.z-p.y)/max(.01,ray.y);
 vec2 at=p.xz+ray.xz*run;
 vec4 gap=abs(vec4(at.y)-outer_spans);
 float z=min(abs(at.y-bridge.y),min(min(gap.x,gap.y),min(gap.z,gap.w)));
 float edge=max(z-half_road,abs(at.x-bridge.x)-bridge.w);
 float fade=1.-smoothstep(28.,62.,run);
 return (1.-smoothstep(-.19,.19,edge))*fade;
}

vec4 shoreline(vec3 p, vec3 ray, vec2 screen, vec2 lens, mat4 inv){
 return trace_reflection(p,ray,screen,lens,inv,SURFACE_QUALITY,false);
}

// Same sky cloud projection and drift used in atmosphere.gd.
// Used also for missing screen-space samples and compatibility mode.
vec3 river_sky(vec3 r){
 float h=max(.0,r.y);
 vec3 sky=mix(sky_tint.rgb,zenith.rgb,sqrt(h));
 if(SURFACE_QUALITY>0){
  vec2 uv=r.xz*(.154/(.078+h))-vec2(drift,.24*drift);
  float body=texture(vapour,uv).r;
  float tall=texture(vapour,uv*.41+vec2(.13+drift*.038,.8)).r;
  float shape=.31*tall+.69*body+mist_cover*.34;
  vec3 clouds=mix(cloud_light.rgb,cloud_shade.rgb,smoothstep(.49,.84,shape));
  sky=mix(sky,clouds,smoothstep(.49,.65,shape)*smoothstep(.0,.13,h));
 }
 return sky;
}
