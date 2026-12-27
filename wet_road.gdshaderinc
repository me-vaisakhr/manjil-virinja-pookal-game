// The first two noise samples match Monsoon.pool, including the
// half-texel offset used by hardware bilinear filtering.
uniform sampler2D hollows : filter_linear,repeat_enable;
uniform sampler2D routes : filter_linear,repeat_disable;
uniform float standing_water=0.;
uniform float storm=0.;
uniform float clock_s=0.;
uniform vec3 step_a=vec3(0.,0.,-4.);
uniform vec3 step_b=vec3(0.,0.,-4.);
uniform vec3 step_c=vec3(0.,0.,-4.);
uniform vec3 step_d=vec3(0.,0.,-4.);

float distance_to_roads(float p,float s,float band){
 vec4 d=abs(vec4(p)-texture(routes,vec2((s+1024.25)/2048.,band)));
 return min(min(d.x,d.y),min(d.z,d.w));
}
float standing_depth(float low){
 return standing_water*smoothstep(.768-.30*standing_water,.93-.30*standing_water,low);
}

// Each cell gets a new centre, lifetime and strength per drop. Clip the
// last, faint arc before it can cross the edge into a neighbouring cell.
vec3 impact_ring(vec2 grid,float rate){
 vec2 index=floor(grid);
 float phase=clock_s*rate+hash21(index)*1.47;
 float t=fract(phase);
 vec2 seed=index+floor(phase)*vec2(7.,19.);
 vec2 r=fract(grid)-.5-.32*(vec2(hash21(seed),hash21(seed+6.89))-.5);
 float radius=length(r);
 float d=radius-.331*t;
 float energy=.42+.58*hash21(seed+17.14);
 float arc=(1.-smoothstep(.014,.054,abs(d)))*energy*(1.-t)*smoothstep(0.,.1,t);
 return vec3(r/max(radius,.01)*clamp(36.*d,-1.,1.)*arc,arc);
}
vec3 tyre_ring(vec2 uv,vec3 hit){
 float age=clock_s-hit.z;
 if(age<0. || age>.93)return vec3(0.);
 vec2 r=uv-hit.xy;
 float radius=length(r);
 float d=radius-age*1.08;
 float ring=(1.-smoothstep(.01,.087,abs(d)))*(1.-smoothstep(.02,.93,age));
 return vec3(r/max(radius,.03)*clamp(28.*d,-1.,1.)*ring,ring);
}
vec3 water_rings(vec2 p,float dist){
 vec3 splash=tyre_ring(p,step_a)+tyre_ring(p,step_b)+tyre_ring(p,step_c)+tyre_ring(p,step_d);
 if(storm>.001){
  splash+=storm*(impact_ring(p*2.24,1.9)+.64*impact_ring(mat2(vec2(.8,.6),vec2(-.6,.8))*p*3.12,2.41));
 }
 return splash*(1.-smoothstep(5.,18.,dist));
}
