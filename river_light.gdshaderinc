// Project the same moving light through the leaves and onto the bed.
// The horizontal component of the refracted ray scales by n_air/n_water.
uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
uniform float clock_s=0.;
uniform float beam=1.;
uniform vec3 sun_dir=vec3(0.,1.,0.);
float caustic(vec3 p){
 float depth=max(0.,-.225-p.y);
 vec2 ray=.75*sun_dir.xz;
 vec2 q=p.xz+ray*(depth*inversesqrt(max(.43,1.-dot(ray,ray))));
 // Overlapping wave fronts fold the light into curved ridges. Use only
 // the strongest two at each point so cells join at three-way pinches.
 float a=texture(silt,q*vec2(.081,.103)+vec2(-.009,-.019)*clock_s).r;
 float b=texture(silt,q*vec2(.12,.089)+vec2(.007,-.012)*clock_s+vec2(.21,.61)+a*.046).r;
 float c=texture(silt,q*vec2(.086,.137)+vec2(.001,.011)*clock_s+vec2(.71,.25)+b*.042).r;
 float peak=max(max(a,b),c);
 float next=max(min(a,b),min(max(a,b),c));
 float gap=peak-next;
 // Resolve narrow highlights up close, softening them as the footprint
 // grows. Dampen the field at depth and where ripples meet the sand.
 float span=.037+min(.18,.6*fwidth(gap));
 float line=1.-smoothstep(0.,span,gap);
 float soft=1.-smoothstep(0.,span*2.7,gap);
 float focus=(.78*line+.31*soft)*(.037/span)*smoothstep(.38,.73,peak);
 return beam*focus*smoothstep(.02,.36,depth)*(1.-.65*smoothstep(.62,2.12,depth));
}
