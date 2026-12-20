shader_type spatial;
render_mode cull_disabled;

// Bicycle-local metres from the centre of the pelvis. The two ends of
// the sheet overlap at the front, with the bordered end on the outside.
uniform mat3 belt;
uniform vec3 knee_l;
uniform vec3 knee_r;
uniform vec3 dye : source_color;
uniform vec3 braid : source_color;
uniform float waist = 1.;
uniform int border = 0;
uniform bool checks = false;
uniform bool tucked = true;
varying float shade;

float wrap_angle(float u,float t) {
 float corner=tucked ? .075+.38*t-.054*sin(3.14*t) : 0.;
 return corner-(1.-u)*(6.2831853+(tucked ? .74 : 0.));
}

vec3 drape(float u, float t) {
 float fall=smoothstep(0.,1.,t);
 float a=wrap_angle(u,t);
 float x=sin(a), z=cos(a);
 float front=max(0.,z);
 float side=smoothstep(-.64,.64,x);
 vec3 knee=mix(knee_l,knee_r,side);
 float middle=1.-smoothstep(.062,.76,abs(x));
 float edge=tucked ? smoothstep(.85,.995,u) : 0.;
 float pinch=t-.145-.28*abs(sin(a-.06));
 float tuck=exp(-174.*pinch*pinch)*front;
 float roll=exp(-195.*(t-.088)*(t-.088));
 float pleat=sin(12.*a+1.1*t)+.55*sin(19.*a-2.*t);
 float ripple=(.003+.004*fall)*pleat;
 float knot=tucked ? exp(-29.*(a-.082)*(a-.082)-112.*(t-.122)*(t-.122)) : 0.;
 float depth=ripple+.014*edge+.017*tuck+.012*roll+.027*knot;
 vec3 band=belt*vec3(.202*waist*x,.120,-.182*waist*z);
 // The hem rests on the upper outside of each knee. Keep an unbroken
 // curved span over the top tube, which is 17.4 cm below the hip.
 vec3 hem=knee+vec3(.091*x,.046,-.091*z);
 hem.y+=.010*sin(3.*a-.5)-.011*abs(x*z);
 hem.y=mix(hem.y,-.149+.004*sin(a*3.),middle*front);
 hem.z+=.009*middle*front;
 // Behind the legs gather the returning edge up to the seat.
 float rear=max(-z,0.);
 float back=(1.-smoothstep(.045,.92,abs(x)))*rear;
 hem.y-=rear*.056;
 hem.x+=.022*rear*x;
 hem.z+=.039*rear;
 hem=mix(hem,vec3(.32*x,-.048,.136),back);
 // Round the transition from the tilted waist over both thighs.
 float bow=4.*t*(1.-t);
 vec3 p=mix(band,hem,t);
 p.x+=bow*(.026+.023*rear)*x;
 p.z-=bow*(.041*front+.048*z);
 p.y+=bow*(.017*front-.046*rear);
 p+=vec3(x,.23*front,-z)*depth;
 p.y-=edge*(.012*fall+.006*sin(4.*a));
 // At the top of the stroke the thigh can push through the back
 // quarter. Round the fold over its full taper, even when steering.
 vec3 pivot=belt*vec3((x<0. ? -.104 : .104),0.,0.);
 vec3 axis=(x<0. ? knee_l : knee_r)-pivot;
 float f=clamp(dot(p-pivot,axis)/max(.001,dot(axis,axis)),0.,1.);
 vec3 radial=p-pivot-f*axis;
 float radius=length(radial);
 float clearance=.105-.029*f;
 p+=radial*max(0.,clearance/max(radius,.001)-1.);
 return p;
}

void vertex() {
 float u=1.-UV.x;
 float t=UV.y;
 vec3 pos=drape(u,t);
 vec3 across=drape(u+.001,t)-pos;
 vec3 down=drape(u,t+.003)-pos;
 VERTEX=pos;
 NORMAL=normalize(cross(across,down));
 // Cast a narrow crease under the free edge of the outer fold.
 float shadow=1.-smoothstep(.001,.014,abs(u-.114));
 float along=wrap_angle(u,t);
 float grain=cos(12.*along+1.1*t)+.42*sin(19.*along-2.*t);
 float pinch=t-.145-.28*abs(sin(along-.06));
 float pleats=.044*grain-.115*exp(-200.*(pinch-.076)*(pinch-.076));
 shade=.89+pleats-(tucked ? .29*shadow : 0.)-.04*smoothstep(.85,1.,t);
}

float stripe(float d,float lo,float hi) {
 float w=max(.0003,.55*fwidth(d));
 return smoothstep(lo-w,lo+w,d)-smoothstep(hi-w,hi+w,d);
}

void fragment() {
 float v=1.-UV.y;
 float h=UV.x;
 float gold=0.;
 if (border!=3) {
  gold=stripe(v,.018,border==2 ? .117 : .061);
  if (border==0) gold+=stripe(v,.097,.117);
  if (tucked) {
   float kara=stripe(h,.004,border==2 ? .028 : .016);
   if (border==0) kara+=stripe(h,.023,.028);
   gold=max(gold,kara);
  }
 }
 vec3 cloth=dye;
 if (checks) {
  vec2 loom=vec2(12.,3.)*UV;
  vec2 grid=abs(fract(loom)-.5);
  vec2 lines=(1.-smoothstep(vec2(.025),vec2(.085),grid))*(1.-smoothstep(vec2(.05),vec2(.5),fwidth(loom)));
  cloth=mix(cloth,braid,.46*max(lines.x,lines.y));
 }
 ALBEDO=mix(cloth,braid,clamp(gold,0.,1.))*shade;
 ROUGHNESS=.9-.35*gold;
 METALLIC=.09*gold;
}
