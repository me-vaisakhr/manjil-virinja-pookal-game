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
// Signed, in bicycle space. The elevated thigh gathers the upper
// sheet and the lower thigh draws those same folds taut.
uniform float lift = 0.;
varying float shade;
const float overlap=.97;
const float perimeter=6.2831853+overlap;

float ridge(float distance_to_fold,float width) {
 float r=distance_to_fold/width;
 return exp(-r*r);
}

float wrap_angle(float u,float t) {
 if (!tucked) return (u-1.)*6.2831853;
 // About 5 cm off centre at the waist. The turn of the cloth moves
 // across the lap with the knees, while its tucked end stays fixed.
 float corner=.24-.105*t+.062*sin(3.14159*t)+.105*lift*t;
 return corner-(1.-u)*perimeter;
}

vec3 drape(float u, float t, out float tone) {
 float fall=smoothstep(0.,1.,t);
 float a=wrap_angle(u,t);
 float x=sin(a), z=cos(a);
 float front=max(0.,z);
 float rear=max(-z,0.);
 float side=smoothstep(-.64,.64,x);
 vec3 knee=mix(knee_l,knee_r,side);
 float middle=1.-smoothstep(.062,.76,abs(x));
 float edge=tucked ? smoothstep(.85,.995,u) : 0.;
 float pleat=sin(12.*a+1.1*t)+.55*sin(19.*a-2.*t);
 float knot=0.;
 float depth;
 if (tucked) {
  // The doubled upper edge turns out, then back in under the tuck.
  // Use sin/cos around the sheet so the same ridges meet underneath.
  float tie=x-.145;
  float span=sqrt(tie*tie+.004);
  float slack=.5+.5*x*lift;
  float roll_t=t-.075-.015*sin(3.*a)-.03*front*span;
  float belt_roll=ridge(roll_t,.061);
  float pinch_in=ridge(roll_t-.084,.043);
  knot=front*ridge(tie,.20)*ridge(t-.118,.114);
  float fan=t-.152-span*(.385+.089*x+.074*slack);
  float upper=ridge(fan,.076);
  float crease=ridge(fan-.087,.052);
  float lower=ridge(fan-.181-.059*tie,.074);
  float gather=front*(.67+.33*slack);
  float vertical=sin(14.*a+1.05*t+slack)+.45*sin(22.*a-2.*t);
  float hang=(.38+.62*fall)*(.48+.52*abs(x));
  // Turn the free edge over the inner layer, right down to the hem.
  float return_fold=ridge(1.-u-.014,.014);
  depth=.003*pleat+.011*hang*vertical
       +.018*belt_roll-.003*pinch_in+.035*knot
       +gather*(.025*upper-.006*crease+.012*lower)
       +.013*edge+.012*return_fold-.014*ridge(t,.046);
  tone=.92+.047*vertical*hang+.044*belt_roll-.19*pinch_in
      +gather*(.069*upper-.27*crease-.135*ridge(fan-.259-.059*tie,.063))
      +.044*return_fold-.115*ridge(u-.961,.012);
 } else {
  float pinch=t-.145-.28*abs(sin(a-.06));
  float tuck=exp(-174.*pinch*pinch)*front;
  float roll=exp(-195.*(t-.088)*(t-.088));
  depth=(.003+.004*fall)*pleat+.017*tuck+.012*roll;
  tone=.89+.044*cos(12.*a+1.1*t)+.018*sin(19.*a-2.*t)-.115*ridge(pinch-.076,.071);
 }
 vec3 band=belt*vec3(.202*waist*x,.120,-.182*waist*z);
 // The hem rests on the upper outside of each knee. Keep an unbroken
 // curved span over the top tube, which is 17.4 cm below the hip.
 vec3 hem=knee+vec3(.091*x,.046,-.091*z);
 hem.y+=.010*sin(3.*a-.5)-.011*abs(x*z);
 hem.y=mix(hem.y,-.149+.004*sin(a*3.),middle*front);
 hem.z+=.009*middle*front;
 if (tucked) {
  // Relax the hem down the outer thigh, clear of the crossbar.
  hem.y-=.021*abs(x)*(.83-.17*x*lift)+.021*edge;
  hem.y+=.016*rear*x*x;
  hem.z-=.011*front*edge;
 }
 // Behind the legs gather the returning edge up to the seat.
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
 if (tucked) {
  p.y+=.021*knot+.007*ridge(t,.08)-.006*edge*sin(4.*a);
  p.y+=.017*bow*x*lift*front;
 }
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
 float ignored;
 float tone;
 vec3 pos=drape(u,t,tone);
 shade=tone;
 vec3 across=drape(u+.001,t,ignored)-pos;
 vec3 down=drape(u,t+.003,ignored)-pos;
 // Keep depth-only and lit passes coincident on GLES drivers that
 // reorder fold arithmetic. Snap to 0.031 mm after deriving normals.
 VERTEX=round(pos*32768.)/32768.;
 NORMAL=normalize(cross(across,down));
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
 // Diffuse occlusion under the outer lap and turned hem. Match
 // the actual size of the overlap and keep it antialiased in motion.
 float light=shade-.04*smoothstep(.85,1.,UV.y);
 if (tucked) {
  float shadow=1.-smoothstep(.002,.025,abs(1.-h-overlap/perimeter-.006));
  light+=.14*stripe(h,.002,.006)-.10*stripe(h,.009,.0105)-.37*shadow;
  light+=.108*stripe(UV.y,.043,.056)-.16*stripe(UV.y,.062,.070);
  light+=.114*stripe(v,.004,.014)-.142*stripe(v,.019,.025);
 }
 ALBEDO=mix(cloth,braid,clamp(gold,0.,1.))*light;
 ROUGHNESS=.9-.35*gold;
 METALLIC=.09*gold;
}
