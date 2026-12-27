// World-anchored, offline 360-degree reflections of the actual village.
// Sky pixels carry zero alpha and are replaced by the live atmosphere.
uniform sampler2D road_probes : source_color, filter_linear_mipmap, repeat_disable;
uniform bool probes_ready=false;
uniform vec4 stop_a=vec4(0.,0.,0.,-1.);
uniform vec4 stop_b=vec4(0.,0.,0.,-1.);
uniform vec4 stop_c=vec4(0.,0.,0.,-1.);
uniform vec4 stop_d=vec4(0.,0.,0.,-1.);
uniform vec4 stop_range=vec4(12.);
vec4 probe_sample(vec3 p, vec3 r, vec4 site, float radius, float rough){
 vec3 offset=p-site.xyz;
 float distance_xz=length(offset.xz);
 float weight=pow(max(0.,1.-distance_xz/(radius*2.2)),2.)/(1.+distance_xz*distance_xz*.055);
 if(site.w<0. || weight<.0001)return vec4(0.);
 // Approximate parallax against the local scene's radius (sphere proxy).
 float b=dot(offset,r);
 float travel=-b+sqrt(max(.01,b*b+radius*radius-dot(offset,offset)));
 vec3 direction=normalize(mix(r,offset+r*max(.1,travel),.78));
 vec2 polar=vec2(fract(atan(direction.x,-direction.z)/TAU+.5),asin(clamp(direction.y,-1.,1.))/PI+.5);
 vec2 tile=vec2(mod(site.w,8.),floor(site.w/8.));
 vec2 uv=(tile*vec2(256.,128.)+vec2(4.)+polar*vec2(248.,120.))/vec2(2048.,1024.);
 vec4 tex=textureLod(road_probes,uv,clamp(rough*4.,0.,2.));
 return vec4(tex.rgb*tex.a,tex.a)*weight;
}
vec3 village_reflection(vec3 p,vec3 ray,float rough,int detail,vec3 fallback,float illumination){
 if(!probes_ready || detail==0)return fallback;
 vec4 a=probe_sample(p,ray,stop_a,stop_range.x,rough);
 vec4 b=probe_sample(p,ray,stop_b,stop_range.y,rough);
 vec4 c=detail==2 ? probe_sample(p,ray,stop_c,stop_range.z,rough):vec4(0.);
 vec4 d=detail==2 ? probe_sample(p,ray,stop_d,stop_range.w,rough):vec4(0.);
 vec4 sum=a+b+c+d;
 // Fade out far from surveyed roads; keep live sky in uncovered directions.
 float strength=smoothstep(.003,.15,sum.a);
 vec3 scene=sum.rgb/max(.0001,sum.a)*illumination;
 return mix(fallback,scene,strength);
}
