shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

// A shared tile moves with the skin. Mip filtering removes hairs at distance.
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap;
uniform float feather = 0.0;
uniform float gloss = 0.0;
uniform float daylight = 1.0;
uniform float overcast = 0.0;
uniform float wetness = 0.0;
varying vec3 local;
varying float up;

void vertex(){
 local=VERTEX;
 up=clamp((MODEL_NORMAL_MATRIX * NORMAL).y,-1.,1.);
}

void fragment(){
 vec3 coat=COLOR.rgb;
 // Oblique grain follows the back, with finer fibres on the cheek and flank.
 vec2 plane=vec2(local.z+local.x*.41,local.y+local.x*.46+local.z*.26);
 float strand=texture(fibres,plane*vec2(1.37,7.9)).r-.5;
 float fleck=texture(fibres,vec2(plane.x+plane.y*.15,plane.y)*vec2(.48,1.65)).r-.5;
 float facing=clamp(dot(NORMAL,VIEW),0.,1.);
 float rim=(1.-facing)*(1.-facing);
 float down=1.-smoothstep(-.94,.25,up);
 float sky=smoothstep(-.22,.94,up);
 float natural=1.-gloss;
 float grain=(strand*.48+fleck*.21)*natural*(1.-feather*.64);
 // A pigeon's green neck shifts to violet at grazing incidence.
 float iridescence=feather*smoothstep(.06,.2,coat.g-coat.r)*(1.-smoothstep(.08,.24,abs(coat.b-coat.g)));
 coat=mix(coat,vec3(.29,.16,.40),iridescence*rim);
 float lightness=dot(coat,vec3(.22,.69,.09));
 float sun=daylight*(1.-overcast*.74);
 float cream=smoothstep(.48,.98,lightness);
 vec3 pigment=mix(vec3(lightness),coat,1.08);
 // Tame sunlit highlights, retain the original animal's colours under cloud.
 pigment*=1.-sun*(.17+.19*sky+.095*cream);
 pigment*=1.-wetness*.19;
 ALBEDO=clamp(pigment*(1.+grain),vec3(.008),vec3(1.));
 ROUGHNESS=mix(.84-.13*feather-.31*wetness,.21,gloss);
 SPECULAR=mix(.19+.13*feather,.63,gloss);
 AO=1.-.42*down*natural;
 // Two broad diffuse lobes stand in for sky and laterite bounce. Scale
 // both by incident light, so tucked feet and moonlit coats stay dark.
 vec3 bounce=mix(vec3(.145,.064,.029),vec3(.039,.066,.091),smoothstep(-.62,.55,up));
 vec3 fill=bounce*coat*(.56+.44*facing);
 vec3 edge=mix(vec3(.94,.68,.42),vec3(.62,.76,1.),overcast)*rim*(.026+.085*sun);
 EMISSION=(fill+edge*natural)*daylight*(1.-.36*overcast)*(.98-.4*down);
}
