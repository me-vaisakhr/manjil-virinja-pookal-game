shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, blend_mix;

// One opaque depth tap, no scene colour copy or extra viewport.
// The ray is integrated through a humid ground layer and a sunlit canopy field.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D canopy : filter_linear, repeat_disable;
uniform vec2 field_min;
uniform float field_size=100.;
uniform vec3 sun_dir=vec3(0.,1.,0.);
uniform vec4 air_color:source_color=vec4(.70,.82,.85,1.);
uniform vec4 beam_color:source_color=vec4(1.,.83,.55,1.);
uniform float humidity=.01;
uniform float scatter=.0;
uniform float ceiling=9.;
uniform float fog_height=3.6;

void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}

void fragment(){
 float depth=textureLod(depth_tex,SCREEN_UV,0.).r;
 vec3 ndc=vec3(SCREEN_UV*2.-1.,depth);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ndc.z=depth*2.-1.;
#endif
 vec4 v=INV_PROJECTION_MATRIX*vec4(ndc,1.);
 vec3 end=(INV_VIEW_MATRIX*vec4(v.xyz/max(v.w,.000001),1.)).xyz;
 vec3 eye=INV_VIEW_MATRIX[3].xyz;
 vec3 ray=normalize(end-eye);
 float len=min(length(end-eye),75.);
 // Transparent river draws before this pass. Cap the ray at the waterline
 // when opaque depth points to the submerged riverbed.
 if(end.y<-.225 && eye.y>-.225 && ray.y<-.001){
  len=min(len,(eye.y+.225)/(-ray.y));
 }
 // Stop at opaque surfaces; don't draw a veil on the first metre.
 float reach=max(0.,len-.65);
 float step_m=reach/12.;
 float mist=0.;
 float light=0.;
 float toward=max(dot(ray,sun_dir),0.);
 // Bounded forward Mie lobe, rather than a view-aligned sprite.
 float phase=.30+1.90*pow(toward,5.);
 vec2 slope=sun_dir.xz/max(sun_dir.y,.12);
 for(int i=0;i<12;i++){
  float t=.65+(float(i)+.5)*step_m;
  vec3 p=eye+ray*t;
  float ground=exp(-max(p.y-.35,0.)/fog_height);
  mist+=ground;
  if(scatter>.0001){
   vec2 uv=(p.xz-slope*p.y-field_min)/field_size;
   float edge=smoothstep(.0,.075,min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y)));
   vec2 field=texture(canopy,clamp(uv,vec2(0.),vec2(1.))).rg;
   float below=1.-smoothstep(ceiling*.57,ceiling,p.y);
   float vis=pow(max(0.,1.-field.r*below*.98*edge),2.);
   // Fade the upper edge; shafts should stay in the humid layer.
   light+=vis*ground*(.20+.80*field.g)*below*edge;
  }
 }
 float a=mist*step_m*humidity*.73;
 float b=light*step_m*scatter*phase;
 float total=a+b;
 // Keep the real sky legible and avoid doubling its analytic scattering.
 float sky=depth<.000003 ? .38 : 1.;
 ALBEDO=(air_color.rgb*a+beam_color.rgb*b)/max(total,.00001);
 ALPHA=min(.57,1.-exp(-total))*sky*smoothstep(.65,2.,len);
}
