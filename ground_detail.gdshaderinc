// Linear texture data, in metres on the XZ plane. The same texture is
// shared by paths, the road, the paddy banks and the sloping shoreline.
uniform sampler2D gravel : filter_linear_mipmap, repeat_enable;

// Warp the stone clusters gently, so the same rock does not recur at
// regular intervals on a long straight section of road.
vec2 gravel_uv(vec2 p, float cloud){
 return p/1.29 + vec2(.32,-.26)*cloud;
}

vec3 relief_normal(vec3 n, mat3 world_to_view, vec2 gradient) {
 vec3 delta = world_to_view * vec3(gradient.x, 0., gradient.y);
 return normalize(n + delta - n * dot(n, delta));
}

// Coarser grains lie above the high-water mark. The tide stain continues
// across the survey boundary onto the mesh that slopes into the river.
vec3 river_sand(float y, float silt0, vec4 granules) {
 float level = y + .064 * (silt0 - .5) + .048 * (granules.b - .5);
 vec3 clay = mix(vec3(.073,.056,.041), vec3(.232,.146,.080), smoothstep(-.22,-.086,level));
 vec3 sand = mix(vec3(.321,.205,.119),vec3(.52,.394,.245),silt0);
 return mix(clay,sand,smoothstep(-.122,.04,level)) * (.55 + .90 * granules.b);
}

// 0 recovery, 1 single height offset, 2 parallax occlusion mapping.
// All profiles use the same material so graphics previews need no recompile.
uniform int relief_mode = 0;
#ifdef KADAVU_FIXED_DETAIL
#define SURFACE_QUALITY 0
#else
#define SURFACE_QUALITY relief_mode
#endif
uniform sampler2D gravel_depth : filter_linear_mipmap, repeat_enable;

float relief_range(float metres){
 if(SURFACE_QUALITY==0){return 0.;}
 return SURFACE_QUALITY==1 ? 1.-smoothstep(1.2,3.65,metres) : 1.-smoothstep(2.8,7.5,metres);
}

// View slope in metres of horizontal travel per metre of surface relief.
// Project onto the local slope. Limit lateral stretch at grazing incidence.
vec2 relief_slope(vec3 v, vec3 n, mat3 to_world){
 float facing=dot(v,n);
 vec3 tangent=to_world*(v-n*facing);
 return tangent.xz/max(.285,abs(facing));
}

// Walk from the highest possible point down to the first visible surface.
// The depth of a crack grows downwards, the height of gravel upwards.
// Use the original footprint throughout the search. Differentiating across
// divergent rays would blur occlusion edges and flicker during camera pans.
vec2 first_hit(sampler2D profile, vec2 top, vec2 span, vec2 dx, vec2 dy,
               bool crack, float initial_depth, int layers){
 float previous=initial_depth;
 float step_size=1./float(layers);
 for(int i=1;i<=14;i++){
  float layer=float(i)*step_size;
  vec2 rg=textureGrad(profile,top-span*layer,dx,dy).rg;
  float error=(crack ? rg.g : 1.-rg.r)-layer;
  if(error<=0.){
   // A midpoint sample on the steep cut walls avoids visible terraces.
   float interval=step_size;
   if(crack){
    interval*=.5;
    float midpoint=layer-interval;
    float mid_error=textureGrad(profile,top-span*midpoint,dx,dy).g-midpoint;
    if(mid_error>0.){previous=mid_error;}
    else{layer=midpoint;error=mid_error;}
   }
   float fraction=previous/max(previous-error,.00001);
   return top-span*(layer-interval*(1.-fraction));
  }
  if(i>=layers){break;}
  previous=error;
 }
 return top-span;
}

// Output the intersection in XY and local ambient visibility in Z.
// 11 height units per 512 source texels, with soil at 26% of the range.
vec3 stone_hit(vec2 base, vec2 slope, float amplitude, vec2 dx, vec2 dy){
 if(amplitude<=.001){return vec3(base,1.);}
 vec2 span=slope*(11./512.)*amplitude;
 vec2 hit;
 float light;
 if(SURFACE_QUALITY==1){
  vec2 data=textureGrad(gravel_depth,base,dx,dy).rg;
  // Bound the offset to about one texel on a grazing, untraced ray.
  hit=base+span*(data.r-.26)*min(.5,.006/max(.001,length(span)));
  light=data.g;
 }else{
  vec2 top=base+span*.74;
  float start=1.-textureGrad(gravel_depth,top,dx,dy).r;
  int layers=clamp(int(5.+length(span)*145.),5,14);
  hit=first_hit(gravel_depth,top,span,dx,dy,false,start,layers);
  light=textureGrad(gravel_depth,hit,dx,dy).g;
 }
 float cavity=clamp(1.+(light-.935)*1.72,.39,1.105);
 return vec3(hit,mix(1.,cavity,amplitude));
}
