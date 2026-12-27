shader_type canvas_item;
render_mode unshaded;
// One screen sample; no bloom pyramid, depth camera or temporal buffer.
// The scene is already tone mapped. Work in perceptual display colour.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float warmth = .4;
uniform float rain = 0.;
uniform float night = 0.;
uniform float strength = 1.;
void fragment() {
 vec3 src=texture(scene, SCREEN_UV).rgb;
 float l=dot(src,vec3(.2126,.7152,.0722));
 float mids=4.*l*(1.-l);
 float shadow=1.-smoothstep(.12,.64,l);
 float highlight=smoothstep(.38,.91,l);
 // Smooth toe and shoulder leave black and white points anchored.
 float curve=l + mix(.105,-.040,night)*(2.*l-1.)*mids;
 vec3 col=src + (curve-l);
 col=mix(vec3(curve),col,1.045-.12*rain-.09*night);
 col+=shadow*mids*vec3(-.027,.016,.032)*(1.-.40*night);
 col+=highlight*mids*vec3(.081,.024,-.057)*warmth*(1.-rain*.65);
 vec2 d=(SCREEN_UV-.5)*vec2(1.04,1.);
 float edge=smoothstep(.24,.72,length(d));
 col*=1.-edge*(.16-.115*night);
 COLOR=vec4(mix(src,clamp(col,0.,1.),strength),1.);
}
