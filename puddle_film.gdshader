shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;
#include "ground_noise.gdshaderinc"
#include "wet_road.gdshaderinc"
#include "river_optics.gdshaderinc"
uniform sampler2D gravel : filter_linear_mipmap,repeat_enable;
uniform float day_light=1.;
varying vec3 location;
varying vec3 slope;

void vertex(){
 location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 slope=normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment(){
 float dist=length(VERTEX);
 if(standing_water<.02 || dist>28. || slope.y<.955 || location.y<-.12){discard;}
 vec2 uv=location.xz;
 vec2 central=vec2(texture(routes,vec2((uv.y+1024.25)/2048.,.5)).r,
                   texture(routes,vec2((uv.x+1024.25)/2048.,.5)).g);
 vec2 offset=abs(uv-central);
 float road=min(offset.x,offset.y);
 if(road>3.5){
  road=min(distance_to_roads(uv.x,uv.y,1./6.),distance_to_roads(uv.y,uv.x,5./6.));
 }
 if(road>3.5){discard;}
 vec2 diagonal=vec2(.8*uv.x+.6*uv.y,.8*uv.y-.6*uv.x);
 float low=.68*texture(hollows,uv/67.).r+.32*texture(hollows,diagonal/143.+vec2(.37,.19)).r;
 float puddle=standing_depth(low+.043*(grain(uv*4.4)-.5))*(1.-smoothstep(3.08,3.48,road));
 puddle*=smoothstep(.955,.998,slope.y)*(1.-smoothstep(14.,28.,dist));
 if(puddle<.02){discard;}

 // Flatten the normals in the deepest parts, retain exposed stone at
 // their edges and break up the reflected image under falling drops.
 vec3 ring=water_rings(uv,dist);
 vec2 stone=textureLod(gravel,uv/1.29,clamp(log2(max(1.,dist*.65)),.0,5.)).rg-.5;
 vec2 tilt=ring.xy*.158+stone*(.029+.026*storm+.1*(1.-puddle));
 vec3 n=normalize(vec3(tilt.x,1.,tilt.y)+vec3(slope.x,0.,slope.z)*.26);
 vec3 gaze=normalize(location-CAMERA_POSITION_WORLD);
 vec3 ray=reflect(gaze,n);
 vec2 lens=vec2(PROJECTION_MATRIX[0].x,PROJECTION_MATRIX[1].y);
 vec4 sample0=shoreline(VERTEX,mat3(VIEW_MATRIX)*ray,SCREEN_UV,lens,INV_PROJECTION_MATRIX);
 vec3 sky=river_sky(ray)*(.28+.62*day_light);
 float fres=pow(1.-clamp(-dot(n,gaze),0.,1.),3.);
 float density=smoothstep(.05,.92,puddle);
 vec3 environment_image=village_reflection(location,ray,.14+.24*storm,water_detail,sky,.12+.88*day_light);
 ALBEDO=mix(environment_image,sample0.rgb,sample0.a)+vec3(.27,.31,.34)*ring.z;
 ALPHA=(.15+.72*fres)*density*(1.-.11*storm);
}
