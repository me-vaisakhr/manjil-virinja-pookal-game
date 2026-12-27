// A rest-frame material mask driven by real contact history. Lazily assigned material data
// avoids duplicate materials on the fleet, damaged panels and streamed LODs.
uniform vec4 road_grime=vec4(0.);
uniform vec4 grime_frame=vec4(0.,0.,0.,-.49);
float grime_hash(vec3 p){
 p=fract(p*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float grime_noise(vec3 p){
 vec3 i=floor(p);
 vec3 f=fract(p);
 f=f*f*(3.-2.*f);
 float a=mix(grime_hash(i),grime_hash(i+vec3(1.,0.,0.)),f.x);
 float b=mix(grime_hash(i+vec3(0.,1.,0.)),grime_hash(i+vec3(1.,1.,0.)),f.x);
 float c=mix(grime_hash(i+vec3(0.,0.,1.)),grime_hash(i+vec3(1.,0.,1.)),f.x);
 float d=mix(grime_hash(i+vec3(0.,1.,1.)),grime_hash(i+vec3(1.,1.,1.)),f.x);
 return mix(mix(a,b,f.y),mix(c,d,f.y),f.z);
}
// The finest droplets fade at distance to prevent aliasing on mobile.
vec2 body_grime(vec3 local){
 vec3 p=local+grime_frame.xyz;
 float h=max(0.,p.y-grime_frame.w);
 float coarse=grime_noise(p*vec3(4.5,7.5,4.5));
 float fine=grime_noise(p*vec3(35.,42.,35.));
 fine=mix(fine,.5,smoothstep(.012,.043,length(fwidth(p))));
 float low=1.-smoothstep(.18,1.40,h+coarse*.32);
 float streak=grime_noise(p*vec3(27.,1.5,27.));
 float reach=.70+road_grime.w*.8;
 float spray=1.-smoothstep(reach*.39,reach,h+(coarse-.5)*.63);
 float mud=road_grime.y*spray*smoothstep(.34,.78,coarse*.51+fine*.32+streak*.28);
 float dust=road_grime.x*low*(.32+.68*smoothstep(.23,.74,coarse*.62+fine*.38));
 return clamp(vec2(dust,mud)*vec2(1.47,1.75),vec2(0.),vec2(1.));
}
