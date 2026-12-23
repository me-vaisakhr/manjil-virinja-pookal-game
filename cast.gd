extends "res://land.gd"
var cast=[]
var walker=[]
const Fleet=preload("res://fleet.gd")
var bus_art
var bus:Node3D
var bicycle:Node3D
var cycle_stand
var canoe:Node3D
var fish_float:Node3D
var carry:Node3D
var wheels=[]
var steaming:GPUParticles3D
var pedals=[]
var platforms=[]
var fork
var bus_hubs=[]

func person(pos,_shirt:Color,_skirt:Color,_hair_style=0,_female=false,ang=0.0,spec=null):
 var p=preload("res://identity.gd").preset(cast.size()) if spec==null else spec.duplicate(true)
 var root=Node3D.new()
 add_child(root)
 root.position=pos
 root.rotation.y=ang
 root.scale=Vector3.ONE*(p.height/178.)
 var torso=Node3D.new()
 root.add_child(torso)
 var m={"root":root,"body":torso,"arms":[],"fore":[],"hands":[],"legs":[],"knees":[],"feet":[],"woman":p.female,"profile":p,"lap_mix":0.,"phase":rr(0,6)}
 b.anatomical=true
 preload("res://tailor.gd").build(self,m,p)
 m.head=Node3D.new()
 torso.add_child(m.head)
 m.head.position=UP*1.429
 preload("res://portrait.gd").build(self,m,p)
 preload("res://hair14.gd").build(self,m,p)
 var skirt=p.cloth
 var skin=p.skin
 var bottom=p.bottom
 var pants=bottom in [4,6,7,8]
 m.tunic=p.top==6 and pants
 m.has_wrap=not pants or m.tunic
 var folded=p.get("folded",bottom==0)
 var long_form=not pants and not folded and bottom!=9
 var wide=[1.,.92,1.05,1.11,.97][p.build]*(.96 if p.female else 1.)
 for j in [-1,1]:
  if bottom==6:
   # Salwar hangs loose along the thigh, with fullness at the knee.
   sew_leg([[0.,.094],[.069,.098],[.135,.097],[.236,.091],[.311,.083],[.355,.082]],skirt,.004)
   b.egg(Vector3.ZERO,Vector3(.094,.071,.096),skirt,18,10)
  elif bottom==7:
   sew_leg([[0.,.089],[.14,.086],[.271,.068],[.355,.066]],skirt,.001)
   b.egg(Vector3.ZERO,Vector3(.09,.071,.088),skirt,18,10)
  elif bottom==8:
   # Tailored school shorts, stitched turn-up, side seam and open knee.
   b.rod(Vector3(0,-.201,0),Vector3(0,-.355,0),.072,skin,.063,16)
   b.egg(Vector3.ZERO,Vector3(.098,.079,.098),skirt,18,10)
   sew_leg([[0.,.097],[.086,.098],[.171,.094],[.265,.093]],skirt,.001)
   b.rod(Vector3(0,-.241,0),Vector3(0,-.268,0),.095,skirt.darkened(.052),.094,24)
   b.rod(Vector3(0,-.259,0),Vector3(0,-.261,0),.0948,skirt.lightened(.09),.0948,24)
   b.rod(Vector3(j*.098,-.048,0),Vector3(j*.094,-.238,0),.0016,skirt.lightened(.09))
   b.rod(Vector3(j*.065,-.045,-.073),Vector3(j*.095,-.13,-.018),.003,skirt.darkened(.18))
  elif bottom==4:
   b.rod(Vector3.ZERO,Vector3(0,-.354,0),.098,skirt,.079,18)
   b.egg(Vector3.ZERO,Vector3(.097,.075,.097),skirt,18,10)
  else:
   b.rod(Vector3.ZERO,Vector3(0,-.301,0),.092,skirt,.067,18)
   b.rod(Vector3(0,-.30,0),Vector3(0,-.355,0),.066,skin if folded else skirt,.063,16)
  var leg=b.flush(torso,Vector3(j*.104,.79,0))
  m.legs.append(leg)
  if bottom==4:
   b.egg(Vector3.ZERO,Vector3(.079,.072,.078),skirt,16,9)
   b.rod(Vector3.ZERO,Vector3(0,-.295,0),.078,skirt,.064,18)
   b.rod(Vector3(0,-.255,0),Vector3(0,-.297,0),.069,skirt.darkened(.06),.067,18)
   b.rod(Vector3(0,-.294,0),Vector3(0,-.298,0),.067,skirt.lightened(.08),.067,18)
   b.rod(Vector3(0,-.032,-.077),Vector3(0,-.254,-.066),.002,skirt.lightened(.04))
   b.rod(Vector3(0,-.29,0),Vector3(0,-.348,0),.043,skin,.036,14)
  elif bottom==6:
   b.egg(Vector3.ZERO,Vector3(.084,.079,.082),skirt,18,10)
   sew_leg([[0.,.082],[.078,.088],[.158,.085],[.204,.08],[.229,.074],[.247,.081],[.269,.078],[.289,.054]],skirt,.006)
   b.rod(Vector3(0,-.284,0),Vector3(0,-.319,0),.058,skirt.darkened(.06),.052,24)
   b.rod(Vector3(0,-.307,0),Vector3(0,-.312,0),.0546,p.trim,.0543,24)
   b.rod(Vector3(0,-.315,0),Vector3(0,-.348,0),.042,skin,.036,14)
  elif bottom==7:
   # Close-cut leg with stacked horizontal gathers at the ankle.
   b.egg(Vector3.ZERO,Vector3(.067,.067,.069),skirt,18,10)
   var folds=[[0.,.066],[.088,.069],[.143,.066],[.203,.057]]
   for k in 10:
    folds.append([.21+k*.012,.053-k*.0012+.009*(k%2)])
   sew_leg(folds,skirt,.0019,.007)
   b.rod(Vector3(0,-.315,0),Vector3(0,-.348,0),.042,skin,.036,14)
  else:
   var knee_colour=skirt if long_form and not preload("res://identity.gd").can_tuck(p) else skin
   b.egg(Vector3.ZERO,Vector3(.064,.064,.065),knee_colour,14,8)
   # Continuous rings avoid cracks between slightly tilted calf sections.
   sew_leg([[0.,.064],[.056,.061],[.123,.066],[.166,.062],[.223,.05],[.303,.04],[.348,.036]],skin,0.)
   if p.get("child",false) and p.footwear==3 and bottom in [8,9]:
    b.rod(Vector3(0,-.177,.009),Vector3(0,-.346,0),.065,Color("ede6d8"),.043,18)
    b.rod(Vector3(0,-.175,.009),Vector3(0,-.207,.007),.066,Color("ede6d8").darkened(.045),.064,18)
    b.rod(Vector3(0,-.187,.009),Vector3(0,-.193,.008),.066,skirt,.066,18)
  b.egg(Vector3(0,-.336,0),Vector3(.043,.053,.042),skin,12,7)
  m.knees.append(b.flush(leg,Vector3(0,-.355,0)))
  cobble(p,j)
  m.feet.append(b.flush(m.knees.back(),Vector3(0,-.355,0)))
 if pants:
  b.egg(UP*.024,Vector3(.205*wide,.112,.137*wide),skirt,24,12)
  var mark=b.vertices.size()
  b.rod(UP*.012,UP*.121,.204*wide,skirt,.187*wide,24)
  for k in range(mark,b.vertices.size()):
   b.vertices[k].z*=.675+.25*clampf((b.vertices[k].y-.012)/.102,0.,1.)
  if bottom in [4,8] and not m.tunic:
   mark=b.vertices.size()
   b.rod(UP*.109,UP*.142,.19*wide,wood,.187*wide,24)
   for k in range(mark,b.vertices.size()):b.vertices[k].z*=.925
   b.box(Vector3(0,.125,-.175*wide),Vector3(.044,.031,.008),brass)
   b.box(Vector3(0,.125,-.181*wide),Vector3(.031,.019,.006),wood)
 else:
  b.egg(Vector3.ZERO,Vector3(.185*wide,.093,.114),skirt,18,10)
 m.hips=b.flush(torso,UP*.79)
 m.wrap=make_wrap(m.hips,p.shirt if m.tunic else skirt,long_form,p,wide)
 b.anatomical=false
 finish_clothes(m)
 cast.append(m)
 return m

func sew_leg(rows,dye,crease,waves=0.):
 # Fold highlights follow the longitudinal ridges. Rings are joined at
 # every station so the gathers follow the articulated shin.
 var prior=[]
 for row in rows:
  var ring=[]
  for j in 28:
   var a=TAU*j/28.
   var fold=sin(a*7.+row[0]*3.)+.32*cos(a*4.-row[0]*7.)
   var r=row[1]+crease*fold
   var fall=row[0]+waves*smoothstep(.16,.21,row[0])*sin(a*2.+15.*row[0])
   ring.append(Vector3(sin(a)*r,-fall,-cos(a)*r))
  if not prior.is_empty():
   for j in 28:
    var k=(j+1)%28
    var f=cos(TAU*(j+.5)*7./28.+row[0]*3.)
    var light=dye.darkened(maxf(0.,f)*crease*19.)
    b.face(prior[j],prior[k],ring[k],ring[j],light)
  prior=ring

func cobble(p,j,empty=false):
 var leather=Color("693f26") if p.footwear==1 else Color("38291f")
 var barefoot=p.footwear==2
 var shoe=p.footwear==3
 if not barefoot:
  b.egg(Vector3(0,-.035,-.051),Vector3(.074,.026,.136),dark,20,9)
  b.egg(Vector3(0,-.029,-.051),Vector3(.0745,.018,.1365),leather,20,9)
 if shoe:
  b.egg(Vector3(0,.001,-.054),Vector3(.071,.045,.128),leather,20,10)
  b.egg(Vector3(0,.021,-.004),Vector3(.065,.055,.077),leather,20,10)
  for k in 4:
   var h=Vector3(0,.043+.006*k,-.085+.011*k)
   b.rod(h-R*.029,h+R*.029,.0028,Color("a28160"))
  return
 if not empty:
  var low=-.022 if barefoot else 0.
  b.egg(Vector3(0,low,-.022),Vector3(.059,.052 if not barefoot else .039,.092),p.skin,18,10)
  b.egg(Vector3(0,low-.012,-.093),Vector3(.065,.027,.061),p.skin,16,8)
  for k in 5:
   var w=.016-.00135*k
   var toe=Vector3(j*(-.047+.026*k),low-.018,-.153+.002*k*k)
   b.egg(toe,Vector3(w,w,.026-.0018*k),p.skin,10,6)
   b.egg(toe+Vector3(0,w*.81,-.01),Vector3(.6*w,.002,.54*w),p.skin.lightened(.23),9,5)
 if barefoot:return
 if p.footwear==0:
  for side in [-1,1]:
   b.rod(Vector3(side*.065,-.018,-.045),Vector3(-.021*j,.038,-.104),.012,wood)
  b.rod(Vector3(-.021*j,.038,-.104),Vector3(-.03*j,-.023,-.136),.008,wood)
 else:
  for k in 3:
   var z0=-.114+.04*k
   for side in [-1,1]:
    var mid=Vector3(side*.047,.018+.01*k,z0)
    b.rod(Vector3(side*.067,-.021,z0),mid,.014,leather)
    b.rod(mid,Vector3(0,.032+.013*k,z0),.014,leather)
  b.egg(Vector3(.062*j,.024,-.03),Vector3(.005,.009,.015),brass)

func small_motion(m,dt,engaged=false,talking=false,free_idle=false):
 preload("res://nuance.gd").tick(self,m,dt,engaged,talking,free_idle)

# Each garment has the same small indexed lattice. Angle is the warp,
# V the station on the thigh or calf. Vertex motion also casts shadows.
var weave_shader:Shader
func make_wrap(hips,colour:Color,long_form:bool,profile,wide):
 if not weave_shader:
  weave_shader=Shader.new()
  weave_shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 dye : source_color;
uniform vec3 braid : source_color;
uniform vec3 kl;
uniform vec3 kr;
uniform vec3 al;
uniform vec3 ar;
uniform vec3 up_dir;
uniform float seated;
uniform bool ankle_length;
uniform float squat = 0.;
uniform float gait;
uniform float cut;
uniform bool checks;
uniform float loose;
uniform vec3 breeze;
varying vec2 loom;
varying float gold;
varying float shade;
void vertex() {
 float a=UV.x;
 float t=UV.y;
 float x=VERTEX.x;
 float z=VERTEX.z;
 float side=smoothstep(-.417,.417,x);
 vec3 hip=vec3(mix(-.104,.104,side),0.,0.);
 vec3 knee=mix(kl,kr,side);
 vec3 ankle=mix(al,ar,side);
 vec3 thigh=normalize(knee-hip);
 vec3 calf=normalize(ankle-knee);
 vec3 right=vec3(1.,0.,0.);
 vec3 depth=vec3(0.,0.,-1.);
 vec3 upper=normalize(cross(right,thigh));
 vec3 lower=normalize(cross(right,calf));
 vec3 bend=normalize(mix(upper,lower,smoothstep(.75,1.26,t)));
 loom=vec2(4.*a/3.14159265,7.*t);
 float h=max(t,0.);
 float rise=smoothstep(-.04,.54,t);
 float narrow=smoothstep(.52,1.1,t);
 float hem=smoothstep(1.1,1.74,t);
 float turn=smoothstep(.5,.99,1.-dot(upper,lower));
 vec3 axis=normalize(mix(depth,bend,rise));
 float pleat=sin(a*10.+h*.86)+.44*sin(a*16.-h*.64);
 float ripple=(.0025+.0054*rise)*pleat;
 // An eased waist, a fitted seat and a little slack outside each knee.
 float width=.194+.032*smoothstep(-.35,.05,t)+.011*rise+.008*hem-.023*seated*narrow;
 // During running the wrap gathers above the rising shin and spans
 // the front knee without dragging the opposite hem along with it.
 width+=gait*.012*rise;
 width*=mix(cut,max(.971,cut),rise);
 float radius=.19-.036*smoothstep(-.21,.27,t)-.028*narrow+.017*hem;
 radius*=mix(cut,1.,rise);
 radius+=gait*(.009*rise+.006*narrow);
 radius-=.031*seated*smoothstep(.1,.66,t);
 width+=UV2.x;
 radius+=UV2.y;
 float u=sign(x)*pow(abs(x),.76);
 float v=sign(z)*pow(abs(z),.65);
 vec3 center=t<1.? mix(hip,knee,h) : mix(knee,ankle,t-1.);
 center.x-=hip.x;
 // Round the top of a bent knee. Ease the back panel across the crease.
 float front=smoothstep(-.42,.42,z);
 float cap=turn*(1.-smoothstep(0.,.28,abs(t-1.)));
 if(t>.72&&t<1.28){
  vec3 under=mix(mix(hip,knee,.72),mix(knee,ankle,.28),(t-.72)/.56);
  center=mix(center,under-right*hip.x,(1.-front)*turn);
 }
 radius+=cap*(.072*front-.042);
 center+=vec3(0.,max(-t,0.)*.34,0.);
 vec3 p=center+right*u*(width+ripple)+axis*v*(radius+ripple);
 p+=lower*(front*turn*.021)*(1.-smoothstep(0.,.37,abs(t-1.)));
 // The front fold spans the inside of the bent hip instead of reversing
 // through the thighs. It eases out before the curved knee section.
 float raised=gait*smoothstep(-.87,-.39,thigh.y);
 float tuck=max(seated,raised)*smoothstep(.03,.79,z)*(1.-smoothstep(.32,.73,t));
 float arc=clamp((t+.368)/1.088,0.,1.);
 vec3 lap=p;
 lap.y=.125-.025*arc+.007*sin(3.14159*arc)+ripple+thigh.y*h*.355;
 lap.z=mix(-.187*v,thigh.z*.255+upper.z*.121*v,arc);
 p=mix(p,lap,tuck);
 // Back of the lap rests on the cushion. No extra flat lap geometry.
 float back=1.-front;
 float lay=seated*back*smoothstep(-.27,.11,t)*(1.-smoothstep(.64,1.02,t));
 p+=up_dir*max(0.,-.093-dot(p,up_dir))*lay;
 float tail=smoothstep(.82,1.23,t);
 // During a run each row follows the thighs or calves at its own height.
 // Let the front panel follow the leading leg while the side seams stay
 // over their own leg. Ease the switch as the two feet pass each other.
 // Gather around the upper calf as the heel rises. Following a high
 // kick all the way to the foot would pull the hem over the sandal.
 float air_l=smoothstep(-.58,-.32,al.y);
 float air_r=smoothstep(-.58,-.32,ar.y);
 vec3 row_l=mix(kl*min(1.,h),al,max(0.,h-1.)*(.91-.72*air_l));
 vec3 row_r=mix(kr*min(1.,h),ar,max(0.,h-1.)*(.91-.72*air_r));
 float transfer=gait*smoothstep(.04,.48,t);
 float panel=smoothstep(.02,.89,abs(z));
 float leg_front=smoothstep(-.19,.19,row_l.z-row_r.z);
 float pick=mix(side,mix(1.-leg_front,leg_front,front),panel);
 vec3 drape=mix(row_l,row_r,pick);
 float relax=smoothstep(.96,1.79,t);
 vec3 swing=mix(kl,kr,pick);
 float flare=mix(.125,.064,relax)+ripple+UV2.y;
 float cap0=smoothstep(-.25,-.02,swing.y);
 float straight=mix(min(row_l.y,row_r.y),drape.y,.82);
 p.z=mix(p.z,drape.z-v*flare,transfer*mix(.87,1.,relax));
 float level=straight-.012*cap0*v-.021*abs(u)*relax;
 p.y=mix(p.y,level,transfer*smoothstep(.48,1.45,t));
 p+=up_dir*tail*.006*sin(3.*a+.6);
 // The planted stride needs a little ease where the two shins
 // cross the centre seam. Keep the hem and side panels free.
 float spread=smoothstep(.17,.42,abs(row_l.z-row_r.z));
 float middle=1.-smoothstep(.19,.65,abs(x));
 float shin=smoothstep(.72,1.29,t)*(1.-smoothstep(1.62,1.94,t));
 p.z-=v*(.064*middle*spread*shin*(1.-seated)*(1.-squat)*(1.-gait));
 vec3 hem_ankle=mix(ankle,mix(al,ar,pick),transfer);
 // During a deep squat the shin folds back under the thigh. The front
 // panel goes over the kneecap, but the rear panel hangs from the seat
 // towards the heels. Routing both through the knee inverts the fabric.
 if (squat > 0.) {
  vec3 fwd=normalize(cross(up_dir,right));
  vec3 k=knee-right*hip.x;
  vec3 foot=ankle-right*hip.x;
  float belt=clamp((t+.368)/.55,0.,1.);
  float leg=clamp((t-.12)/.72,0.,1.);
  float shin=clamp(t-1.,0.,1.);
  float seat=smoothstep(.0,.91,t);
  vec3 rim=up_dir*(.068+.048*belt)+fwd*(.113+.018*belt);
  vec3 face=mix(rim,k+up_dir*.103+fwd*.020,leg);
  face=mix(face,k+fwd*.115,smoothstep(.80,1.,t));
  face=mix(face,foot+fwd*.121+up_dir*.028,shin);
  vec3 back_edge=mix(up_dir*.184-fwd*.039,up_dir*.008-fwd*.150,belt);
  back_edge=mix(back_edge,up_dir*(dot(k,up_dir)*.74-.109)-fwd*.100,seat);
  back_edge=mix(back_edge,foot-fwd*.092+up_dir*.040,shin);
  vec3 gathered=mix(back_edge,face,.5+.5*v);
  gathered+=right*(u*(width+.006*rise+ripple)+mix(k.x,foot.x,shin)*rise);
  gathered+=fwd*v*(ripple+UV2.y+.004*sin(22.*t+2.*a));
  gathered+=up_dir*(.006*pleat+.008*sin(14.*t+3.*a))*rise;
  p=mix(p,gathered,squat);
  axis=normalize(mix(axis,fwd+up_dir*(.82*front*(1.-smoothstep(.77,1.,t))),squat));
 }
 // The waistband stays pinned. The lower cloth catches the breeze,
 // with the windward face held against the shins. Seated fabric rests
 // on the lap rather than being lifted off the seat.
 float air=loose*smoothstep(.13,1.8,t)*(1.-seated*.86)*(1.-squat*.9);
 float catch0=dot(breeze,right*u+axis*v);
 float flap=air*(.64+.32*catch0+.14*sin(a*4.+3.*t));
 p+=breeze*(flap*.062);
 p+=up_dir*(flap*length(breeze)*.03);
 float floor_y=dot(hem_ankle,up_dir)+.016;
 p+=up_dir*max(0.,floor_y-dot(p,up_dir))*tail*(1.-gait*.66);
 // Constrain the cloth at the height of each shin. During a stride the
 // rear heel crosses the old interpolated panel, especially in a breeze.
 if(ankle_length && seated<.05 && squat<.03 && t>.35){
  float support=smoothstep(.35,.77,t);
  for(int leg=0;leg<2;leg++){
   vec3 k=leg==0?kl:kr;
   vec3 f=leg==0?al:ar;
   vec3 base=vec3(leg==0?-.104:.104,0.,0.);
   float along=clamp((p.y-k.y)/min(-.042,f.y-k.y),0.,1.);
   vec3 line=mix(k,f,along);
   if(p.y>k.y)line=mix(base,k,clamp(p.y/min(-.045,k.y),0.,1.));
   float ease=1.-smoothstep(.018,.082,abs(line.y-p.y));
   float reach=.105-.014*along+.02*smoothstep(.75,1.,along);
   float dx=abs(p.x-line.x);
   float lift0=support*ease*(1.-smoothstep(.92,1.45,dx/reach));
   float extra=reach*sqrt(max(.10,1.-.84*dx*dx/(reach*reach)));
   float side0=sign(v);
   p.z-=side0*max(0.,(p.z-line.z)*side0+extra+.019)*lift0;
   // Leave space on the outside seam for the forward knee.
   float seam0=smoothstep(.62,.94,abs(u))*support*ease;
   p.x+=sign(u)*max(0.,sign(u)*(line.x-p.x)+reach)*seam0;
  }
  // A continuous back panel bridges the two heels. A cloth row cannot
  // follow the inside of a bent knee and still cover the trailing calf.
  float back_span=smoothstep(.11,.58,-v)*smoothstep(.09,.45,-p.y);
  float seat=mix(.139,.114,smoothstep(.17,.47,-p.y));
  float heel_z=max(al.z,ar.z);
  // Release the trailing heel as it lifts. Fabric hangs from the calf
  // instead of stretching to the tip of the swinging foot.
  float ankle_delta=abs(al.y-ar.y);
  float gather=smoothstep(.04,.23,ankle_delta);
  float rear=mix(heel_z,max(kl.z,kr.z),.46*gather);
  float back_edge=seat+max(-.044,rear)*smoothstep(.045,.49,-p.y);
  p.z=mix(p.z,max(p.z,back_edge+.63*ripple),back_span);
  // A continuous ankle-height hem with a small local lift for the instep.
  float planted=min(al.y,ar.y);
  float local_lift=mix(al.y,ar.y,smoothstep(-.132,.132,p.x))-planted;
  float edge=smoothstep(1.53,1.95,t);
  float drape_end=planted+.061+.009*abs(u)+min(.085,local_lift*.52);
  p.y=mix(p.y,drape_end,edge);
  p.z=mix(p.z,min(p.z,back_edge+.018+ripple),edge*gather*back_span);
 }
 VERTEX=p;
 vec3 out_dir=normalize(right*x+axis*z);
 vec3 across=right*z-axis*x;
 NORMAL=normalize(out_dir-across*((.115+.198*rise)*cos(10.*a+h*.86)+(COLOR.b-.5)*1.73));
 gold=COLOR.r;
 shade=COLOR.g*(1.+.045*pleat-.075*pow(abs(sin(5.*a+.47*t)),6.));
}
void fragment(){
 vec3 cloth=dye*shade;
 if(checks){
  vec2 d=abs(fract(loom)-.5);
  vec2 fade=1.-smoothstep(vec2(.08),vec2(.47),fwidth(loom));
  vec2 line=(1.-smoothstep(vec2(.03),vec2(.09),d))*fade;
  vec2 alternating=step(vec2(1.),mod(loom,2.))*fade;
  cloth=mix(cloth*vec3(1.-.18*(alternating.x+alternating.y)),braid,.43*max(line.x,line.y));
 }
 ALBEDO=mix(cloth,braid,gold*.94);
 ROUGHNESS=.88-.36*gold;
 METALLIC=.12*gold;
}
"""
 var mat=ShaderMaterial.new()
 mat.shader=weave_shader
 mat.set_shader_parameter("dye",Vector3(colour.r,colour.g,colour.b))
 var border=profile.trim if profile.border!=3 else (profile.trim if profile.bottom==2 else colour)
 mat.set_shader_parameter("braid",Vector3(border.r,border.g,border.b))
 mat.set_shader_parameter("cut",float(wide))
 mat.set_shader_parameter("checks",profile.bottom==2)
 var cloth=ArrayMesh.new()
 var points=PackedVector3Array()
 var attrs=PackedVector2Array()
 var bands=PackedColorArray()
 var indices=PackedInt32Array()
 # Pleat offsets belong to the cut, so bake them once. A finer angular
 # layout at the front gives the sari its pressed fan, without increasing
 # the density on the plain rear of the cloth.
 var style=profile.bottom
 var tunic=profile.top==6 and style in [4,6,7,8]
 var folded=profile.get("folded",style==0)
 var school=style==9
 var sari=style==3
 var end=(1.954 if long_form else (1.202 if school else (1.081 if tunic else 1.014)))
 var loose=1. if school else (.61 if sari else (.5 if long_form else (.48 if tunic else .28)))
 mat.set_shader_parameter("loose",loose)
 mat.set_shader_parameter("ankle_length",long_form)
 mat.set_shader_parameter("breeze",Vector3.ZERO)
 var stations=[-.368,-.302,-.226,-.135,0.,.16,.32,.51,.72]
 if long_form:stations.append_array([.85,.937,1.,1.072,1.18,1.25,1.302,1.38,1.45,1.51,1.59,1.66,1.72,1.79])
 elif school:stations.append_array([.85,.937,1.02])
 elif tunic:stations.append(.858)
 stations.append_array([end-.125,end-.113,end-.106,end-.093,end-.084,end-.067,end-.054,end-.048,end-.02,end-.013,end])
 var angles=[]
 var segments=72 if school else 48
 for k in segments+1:angles.append(-PI+TAU*k/segments)
 if sari:
  for k in range(-22,23):angles.append(k*.017+.006)
 elif not school and not tunic:
  angles.append_array([.052,.078,.086,.107,.112,.15,.158,.179,.185,.214,.238])
 angles.sort()
 var divs=angles.size()-1
 var offsets=PackedVector2Array()
 for j in stations.size():
  var t=stations[j]
  var d=end-t
  var rise0=smoothstep(-.37,.85,t)
  var fan=smoothstep(-.42,end,t)
  for k in divs+1:
   var a=angles[k]
   var x=sin(a)
   var z=cos(a)
   var marking=[(d>.09 and d<.111) or (d>.014 and d<.055),d>.014 and d<.048,d>.014 and d<.109,false]
   var band=1. if marking[profile.border] else 0.
   var relief=0.
   var normal0=0.
   var light=1.
   var width0=0.
   var depth0=0.
   if sari:
    # Six stepped pleats, pressed together at the waistband and fanning
    # down the front. A deep shadow marks the return at the sewn edge.
    var zone=1.-smoothstep(.285,.399,absf(a))
    var tooth=fposmod(a+.31,.108)/.108
    var ridge=smoothstep(.0,.15,tooth)-smoothstep(.19,1.,tooth)
    var fullness=zone*(.5+.5*rise0)
    relief=fullness*(.009+.022*ridge)
    normal0=fullness*(.57 if tooth<.17 else -.24)
    light-=fullness*.25*(1.-ridge)
    width0=.046*fan*fan-.012*rise0*(1.-fan)
    depth0=.023*fan
    x*=1.-zone*(.38-.46*fan)
   elif school:
    # Box pleats and two narrow pinstripes around a flared hem.
    var phase=cos(a*18.)
    width0=.086*pow(fan,1.88)-.012*sin(PI*fan)
    depth0=.051*fan*fan
    relief=.013*phase*rise0
    normal0=-sin(a*18.)*.34*rise0
    light-=.1*(1.-phase)*rise0
   elif tunic:
    width0=.016*(1.-rise0)+.031*fan*fan
    depth0=.006+.035*fan
    var slit=smoothstep(.965,.999,absf(x))*smoothstep(.32,.82,t)
    light-=.31*slit
    relief=-.01*slit
   else:
    # Narrow vertical kara on the overlapping front edge. Folded fabric
    # gathers at the top, with the returned edge sweeping up to the knot.
    var edge=1.-smoothstep(.157,.184,a)
    var return0=smoothstep(-.052,.123,a)
    var flap=edge*return0
    relief=flap*.016
    normal0=.29*flap-.39*smoothstep(.15,.176,a)*(1.-smoothstep(.18,.211,a))
    light-=.24*smoothstep(.166,.184,a)*(1.-smoothstep(.184,.227,a))
    if profile.border!=3:
     var kara=(a>.111 and a<.158) or (profile.border==0 and a>.077 and a<.087)
     if profile.border==2:kara=a>.077 and a<.158
     if kara:band=maxf(band,.93)
    if folded:
     var tie=1.-smoothstep(.01,.26,absf(a-.044))
     var bunch=1.-smoothstep(.018,.22,absf(t+.217))
     relief+=tie*bunch*.024+.005*bunch
     light-=.17*tie*bunch
     x-=tie*.023*rise0
     var fold_line=absf(t+.19-.33*absf(x))
     var ridge=1.-smoothstep(.013,.128,fold_line)
     relief+=.012*ridge*maxf(0.,z)
     light-=.086*ridge*maxf(0.,z)
   points.append(Vector3(x,0.,z))
   attrs.append(Vector2(a,t))
   offsets.append(Vector2(width0+relief,depth0+relief))
   bands.append(Color(band,light,.5+normal0*.61,1.))
   if j and k:
    var i=points.size()-1
    var prev=i-divs-1
    indices.append_array(PackedInt32Array([prev-1,i-1,i,prev-1,i,prev]))
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=points
 arr[Mesh.ARRAY_TEX_UV]=attrs
 arr[Mesh.ARRAY_TEX_UV2]=offsets
 arr[Mesh.ARRAY_COLOR]=bands
 arr[Mesh.ARRAY_INDEX]=indices
 cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 cloth.surface_set_material(0,mat)
 var wrap=MeshInstance3D.new()
 wrap.mesh=cloth
 wrap.custom_aabb=AABB(Vector3(-.5,-1.,-.95),Vector3(1.,1.6,1.92))
 hips.add_child(wrap)
 return wrap

func finish_clothes(m,squat:float=0.):
 if not m.has_wrap or m.get("cycle_fold",false) or (m.get("ride_active",false) and m.folds[0].visible):
  m.wrap.visible=false
  return
 var wrap:MeshInstance3D=m.wrap
 wrap.visible=true
 wrap.scale=Vector3.ONE
 var mat:ShaderMaterial=wrap.mesh.surface_get_material(0)
 if squat>0. or m.get("wrap_gathered",false):
  mat.set_shader_parameter(&"squat",squat)
  m.wrap_gathered=squat>0.
 var hip:Vector3=m.hips.position
 # During an overarm throw the pelvis turns ahead of the ribcage.
 # Cloth vertices are children of the pelvis, unlike the two leg chains.
 var waist=m.hips.basis.transposed()
 for i in 2:
  var joint:Transform3D=m.legs[i].transform*m.knees[i].transform
  mat.set_shader_parameter(&"kl" if i==0 else &"kr",waist*(joint.origin-hip))
  mat.set_shader_parameter(&"al" if i==0 else &"ar",waist*(joint*m.feet[i].position-hip))
 mat.set_shader_parameter(&"breeze",m.get("breeze",Vector3.ZERO))
 mat.set_shader_parameter(&"gait",m.get("gait",0.))
 mat.set_shader_parameter(&"up_dir",waist*(m.body.basis.inverse()*UP))
 mat.set_shader_parameter(&"seated",clampf(m.lap_mix,0.,1.))

const Motion=preload("res://motion.gd")
func sample_clip(key,progress):
 var frames=Motion.clips[key]
 var at=clampf(progress,0.,1.)*(frames.size()-1)
 var k=floori(at)
 var row=[]
 for c in 12:row.append(lerpf(frames[k][c],frames[mini(k+1,frames.size()-1)][c],at-k))
 return row
func blend_clip(a,b0,t):
 for i in 12:a[i]=lerpf(a[i],b0[i],t)
 return a
func pose(model,dt,speed,mode=0):
 if model.get("cycle_fold",false) and mode!=1:
  preload("res://rider.gd").cycle_wrap(model,false)
 preload("res://nuance.gd").clear_pose(model)
 if model.get("throw_twist",false):
  model.hips.basis=Basis.IDENTITY
  model.throw_twist=false
 # A world-space IK write can round a child origin by a fraction of a
 # millimetre in the outlying districts. Start each frame from the bind
 # offsets so that error cannot accumulate after walking or boarding.
 for j in 2:
  model.legs[j].position=Vector3((2*j-1)*.104,.79,0)
  model.knees[j].position=Vector3.DOWN*.355
  model.feet[j].position=Vector3.DOWN*.355
  model.fore[j].position=Vector3.DOWN*.284
  model.hands[j].position=Vector3.DOWN*.23
 # Restore the walking rig on the first ordinary pose after a two-wheeler.
 if model.get("ride_active",false):
  model.ride_active=false
  model.head.basis=Basis.IDENTITY
  for i in 2:
   model.gripping[i].visible=false
   model.folds[i].visible=false
   model.hands[i].visible=true
   for limb in [model.arms[i],model.fore[i],model.legs[i],model.knees[i]]:
    limb.basis=Basis.IDENTITY
 model.lap_mix=1. if mode==2 else (.45 if mode==1 else 0.)
 var v=absf(speed)
 var run=smoothstep(1.65,3.58,v)
 var fast=smoothstep(4.,6.3,v)
 model.rest=fposmod(model.get("rest",model.phase*.09)+dt/2.5,1.)
 model.stride=move_toward(model.get("stride",0.),smoothstep(.07,.9,v),dt*6.)
 if mode==0 and (model.get("pedestrian",false) or (model.get("avatar",false) and get("mode")=="foot" and get("board").is_empty())):
  preload("res://stride.gd").gait(self,model,dt,v)
  return
 if mode!=0:model.stride=0.
 model.grounded=[null,null]
 model.gait=0.
 model.pace=0.
 model.head.rotation.z=0.
 model.phase+=dt*v/lerpf(1.18,lerpf(2.48,3.23,fast),run)
 var a=sample_clip("idle",model.rest)
 if mode==2:a=sample_clip("seat",model.rest)
 elif mode==0 and model.stride>0:
  var q=fposmod(model.phase,1.)
  var walk=sample_clip("walk",q)
  if run>0.:walk=blend_clip(walk,blend_clip(sample_clip("jog",q),sample_clip("run",q),fast),run)
  a=blend_clip(a,walk,model.stride)
 var tilt=a[0]*.51
 model.body.rotation=Vector3(tilt,a[1]*.47,a[2]*.29)
 model.wrap.visible=model.has_wrap and mode==0
 model.wrap.scale.z=1.+model.stride*(.17 if model.woman else .14)
 var drop=0.
 for i in 2:
  var k=4+i*4
  var hip=a[k]
  var knee=a[k+1]
  if mode==2:
   hip=1.565
   knee=-1.42
  model.feet[i].basis=Basis.IDENTITY
  model.hands[i].basis=Basis.IDENTITY
  model.arms[i].position.z=0.
  model.arms[i].position.y=1.286
  model.arms[i].position.x=(2*i-1)*(.185 if model.woman else .207)
  model.legs[i].rotation=Vector3(hip-tilt,0,0)
  model.knees[i].rotation=Vector3(knee,0,0)
  model.arms[i].rotation=Vector3(a[k+2]-tilt,0,(2*i-1)*.127)
  model.fore[i].rotation=Vector3(a[k+3],0,0)
  drop=maxf(drop,.355*cos(hip)+.39*cos(hip+knee)+.052+.07*absf(sin(hip+knee)))
 var height=clampf(drop,.69,.82)+maxf(0.,a[3]-.86)*run*.55
 if mode==1:height=1.021
 if mode==2:height=.101
 model.body.position=UP*height-model.body.basis*(UP*.79)

func reach_hand(m,i,grip,power_grip=false):
 var arm=m.arms[i]
 var fore=m.fore[i]
 m.hands[i].basis=Basis.IDENTITY
 if power_grip:
  # The collarbone carries the upper shoulder around the ribcage
  # as the top hand reaches across it during a power stroke.
  var crossbody=smoothstep(.036,.203,m.hips.to_local(grip).x)
  arm.position=Vector3(-.207+.038*crossbody,1.286+.021*crossbody,-.024-.062*crossbody)
 var v=grip-arm.global_position
 var f=v.normalized()
 var pole=m.root.global_basis*Vector3((2*i-1)*.7,-1.,.81)
 if power_grip:
  pole=m.body.global_basis*Vector3(-.6,-.62,-1.35)
 var n=(pole-f*pole.dot(f)).normalized()
 var size0=m.root.global_basis.get_scale().x
 var dist=clampf(v.length()/size0,.01,.5659)
 var along=(dist*dist+.284*.284-.282*.282)/(2.*dist)
 var elbow=arm.global_position+size0*(f*along+n*sqrt(maxf(0.,.284*.284-along*along)))
 arm.global_basis=Basis(Quaternion(Vector3.DOWN,(elbow-arm.global_position).normalized())).scaled(Vector3.ONE*size0)
 fore.global_basis=Basis(Quaternion(Vector3.DOWN,(grip-elbow).normalized())).scaled(Vector3.ONE*size0)

func people():
 var hero=person(Vector3(0,0,10),Color("276b71"),ivory,1)
 hero.avatar=true
 b.rod(Vector3(0,-.31,0),Vector3.ZERO,.117,Color("7c9893"))
 b.rod(Vector3(0,-.04,0),Vector3.ZERO,.122,brass)
 b.rod(Vector3(0,-.32,0),Vector3(0,-.27,0),.122,dark)
 carry=b.flush(hero.fore[1],Vector3(0,-.33,-.04))
 carry.visible=false
 person(Vector3(-6.34,.32,5),ivory,teal,0,false,-PI/2)
 person(Vector3(13,.005,11.49),Color("7a322c"),Color("df9146"),1,true,-.2)
 person(Vector3(18.49,.005,12.48),Color("7a9b92"),ivory,0,false,1.9)
 person(Vector3(5.5,0,-4.6),ivory,Color("ece4ca"),2,false,1.27)
 person(Vector3(8,.32,STORE_Z+2.66),Color("c88334"),ivory,0,false,PI)
 person(Vector3(44.53,0,-28.95),ivory,teal,0,true,PI)
 for route in [
  [Vector3(3.35,0,31),Vector3(3.35,0,-7),Vector3(3.35,0,-26)],
  [Vector3(-3.18,0,-25),Vector3(-3.18,0,2),Vector3(-3.18,0,6.4)],
  [Vector3(6,0,-9.2),Vector3(36,0,-9.2),Vector3(41,0,-12)],
  [Vector3(5,0,1.3),Vector3(18,0,1.3),Vector3(20.39,0,1.3)],
  [Vector3(6,0,22.86),Vector3(19.9,0,22.86),Vector3(20.08,0,22.86)],
  [Vector3(-3,0,39),Vector3(-3,0,19),Vector3(-3,0,13.8)],
  [Vector3(12.6,0,-32),Vector3(12.6,0,-22)],
  [Vector3(40,0,-12.27),Vector3(6,0,-12.27)],
  [Vector3(42,0,-20),Vector3(42,0,-11),Vector3(43,0,15)]]:
  var i=walker.size()
  for j in route.size():
   var pe=route[j]
   if i in [0,1,5]:
    pe.x=road(pe.z)+signf(pe.x)*3.74
   elif i in [2,7]:
    pe.z=path_z(pe.x)+(3.37 if i==2 else -3.37)
   if i==8 and j==1:pe.z=-6.9
   pe.y=surface_height(pe.x,pe.z)+.018
   route[j]=pe
  var model=person(route[0],[Color("be5830"),ivory,teal,brass][i%4],[ivory,Color("884249"),Color("34656e")][i%3],i%3,i%2==1)
  model.pedestrian=true
  var names=["Sasi","Mary","Kannan","Radha","Babu","Suma","Unni","Latha","Jose"]
  var stories=["I’m going to the school stop. The red bus calls there.","The hens like banana. Try Meena’s store.","I came across the bridge for a letter. Ask inside the post office.","Leela’s field is flooded again. Open the drain in the east.","I’m off to the landing. Mani knows where the fish bite.","I left the paper at the tea shop for you.","There’s a sum on the school board. Can you solve it?","Unni left his slate at school again. I’ll take it to him.","I’ve got to post a reply before I go home."]
  walker.append({"who":names[i],"story":stories[i],"m":model,"route":route,"next":1,"delay":rr(0,3),"speed":rr(.85,1.37)})
 return hero

const WalkDetour=preload("res://foot_detour.gd")
const FootJobs=preload("res://pedestrian_jobs.gd")

func walk_people(dt):
 for w in walker:
  if w.get("regional",false):continue
  var m=w.m
  var root=m.root
  if get("actor") and root.position.distance_squared_to(get("actor").position)>1600.:
   w.pose_dt=w.get("pose_dt",0.)+dt
   if w.pose_dt<.068:continue
   var step=w.pose_dt
   w.pose_dt=0.
   _step_local(w,m,root,step)
  else:_step_local(w,m,root,dt)
 for i in [1,5,6]:
  if cast[i].root.visible:pose(cast[i],dt,0.)

# The west footpath crosses a second road. A parked two-wheeler can
# occupy the exit from that crossing, even though it is off the asphalt.
# Start side-stepping before the tyre and keep that line past both ends.
func _verge_aim(p:Vector3,aim:Vector3,direction:float,riding):
 if direction==0.:return aim
 for m in riding.machines:
  if m.state!="park":continue
  var centre=m.art.position
  var delta=centre-p
  if absf(delta.z)>3.8 or absf(delta.x)>3.2 or absf(delta.y)>.95:continue
  var axis=m.art.global_basis
  var half=axis.z.abs()*(m.spec.reach+.03)+axis.x.abs()*.40
  var depth=half.z+.40
  var along=delta.z*direction
  if along< -depth or along>depth+1.8:continue
  var outer=centre.x-half.x-.40
  var inner=centre.x+half.x+.40
  if maxf(p.x,aim.x)<=outer or minf(p.x,aim.x)>=inner:continue
  # Favour the house side. Keep clear of the bus lane, posts and walls.
  for x in [outer,inner]:
   var clear=true
   var grid=walls.get_meta("district_grid",{})
   for z in [p.z,centre.z-depth,centre.z,centre.z+depth]:
    if x>road(z)-3.16:clear=false;break
    for b in grid.get(Vector2i(floori(x*.125),floori(z*.125)),[]):
     if b[3] and b[3].disabled:continue
     var gap=(Vector2(x,z)-b[0]).abs()-b[1]
     if maxf(gap.x,gap.y)<.31:clear=false;break
    if not clear:break
   if not clear:continue
   # The ordinary crossing check below still vetoes steps into traffic.
   var advance=minf(absf(aim.z-p.z),maxf(0.,along-depth))
   if absf(x-p.x)<.04:advance=absf(aim.z-p.z)
   return Vector3(x,p.y,p.z+direction*advance)
 return aim

func _step_local(w,m,root,dt):
  if root.has_meta(&"road_injury"):return
  m.erase("field_inspection")
  if m.has("errand_prop"):m.errand_prop.hide()
  if not w.has("plan"):FootJobs.setup(self,w,get("mins"))
  if w.get("abode",false):return
  if w.get("meal_stage","")!="":return # The dining detour owns this gait.
  if w.delay>0.:
   w.delay-=dt
   pose(m,dt,0.)
   return
  if w.has("bypass"):
   pose(m,dt,WalkDetour.advance(self,w,dt,FootJobs.pace(self,w)))
   return
  if FootJobs.hold(self,w,dt):
   pose(m,dt,0.)
   var s=w.plan[w.index]
   FootJobs.gesture(w,s.act,w.elapsed,s.time-w.elapsed,self)
   return
  var aim=FootJobs.aim(self,w)
  if "riding" in self:
   if w.west:aim=_verge_aim(root.position,aim,signf(w.route[w.next].z-root.position.z),get("riding"))
   else:aim=get("riding").avoid(root.position,aim)
  var diff=aim-root.position
  diff.y=0.
  var moving=0.0
  if diff.length()<.12 and Vector2(root.position.x-w.route[w.next].x,root.position.z-w.route[w.next].z).length()<.17:
   FootJobs.arrive(w)
  elif diff.length()>.001:
   root.rotation.y=lerp_angle(root.rotation.y,atan2(-diff.x,-diff.z),minf(1,dt*6))
   moving=FootJobs.pace(self,w)
   var location=root.position+diff.normalized()*minf(dt*moving,diff.length())
   var saved=root.position
   location=FootJobs.pass_neighbour(self,w,location)
   if location==saved:moving=0.
   var brain=get("traffic_brain")
   if "actor" in self and get("actor")!=null and preload("res://greetings.gd").yields(w,location,get("actor").position,dt):
    moving=0.
    if w.blocked_by_player>.55:WalkDetour.begin(self,w,dt)
   elif brain.cross_safe(saved,location):
    root.position=location
    w.erase("bypass_retry")
   elif (w.west or w.who=="Sasi") and absf(saved.z-path_z(saved.x))<3.12 and location!=saved:
    # Already on the crossing. A bend in the walking line can aim at
    # the corner of a stopped truck. Slide along its bumper within the
    # crossing, keeping the same clearance as every other walking step.
    moving=0.
    var stride=location.distance_to(saved)
    var ahead=signf(w.route[w.next].z-saved.z)
    for lean in [0.,.45,-.45,.87,-.87]:
     var step=saved+Vector3(lean,0.,ahead).normalized()*stride
     var side=(road(step.z)-step.x)*(1. if w.west else -1.)
     if side<3.18 or side>5.52 or step.distance_squared_to(get("actor").position)<.72:continue
     if not brain.cross_safe(saved,step) or FootJobs.pass_neighbour(self,w,step)!=step:continue
     root.position=step
     moving=stride/dt
     break
   elif WalkDetour.begin(self,w,dt):
    moving=0.
   else:
    moving=0.
    # Step out of the traffic stream if a stopped driver and a walker
    # reach the same corner together instead of waiting for one another.
    var edge=Vector3.ZERO
    if w.west or w.who=="Sasi":edge=Vector3.RIGHT*(1. if w.who=="Sasi" else -1.)
    if w.who=="Kannan" and (saved.x<19.5 or saved.x>37.5):
     edge=Vector3.BACK*(1. if w.who=="Kannan" else -1.)
    if edge!=Vector3.ZERO:
     var border=absf(saved.x-road(saved.z)) if edge.x else absf(saved.z-path_z(saved.x))
     var q=saved+edge*dt*w.speed
     if border<4.11 and brain.cross_safe(saved,q):
      root.position=q
      moving=w.speed
  root.position.y=surface_height(root.position.x,root.position.z)+.018
  pose(m,dt,moving)
func vehicles():
 bicycle=Node3D.new()
 add_child(bicycle)
 bicycle.position=Vector3(-4.43,.04,8.6)
 var cycle_art=Fleet.mount(bicycle,"bike")
 cycle_stand=preload("res://cycle_stand.gd").install(cycle_art)
 wheels=[cycle_art.get_node("Wheel0"),cycle_art.get_node("Wheel1")]
 fork=cycle_art.get_node("Fork")
 wheels[1].reparent(fork,true)
 pedals=[cycle_art.get_node("CrankR"),cycle_art.get_node("CrankL")]
 platforms=[cycle_art.get_node("PedalR"),cycle_art.get_node("PedalL")]
 for i in 2:platforms[i].reparent(pedals[i],true)
 pedals[1].rotation.x=PI
 platforms[1].rotation.x=-PI
 canoe=Node3D.new()
 add_child(canoe)
 canoe.position=Vector3(24.03,-.08,12)
 Fleet.mount(canoe,"canoe")
 b.rod(Vector3.ZERO,UP*.19,.052,red)
 b.rod(UP*.13,UP*.19,.054,ivory)
 fish_float=b.flush(self)
 fish_float.visible=false
 bus=Node3D.new()
 add_child(bus)
 bus_art=Fleet.mount(bus,"bus")
 bus_art.rotation.y=PI
 bus_art.position.z=-.815
 for node in bus_art.get_children():
  if node.name.begins_with("Wheel"):bus_hubs.append(node)

# Solve the two links in the plane chosen by the bend direction.
# Distances in world space. Keep the bone lengths constant at the actor's scale.
func limb_joint(origin:Vector3,target:Vector3,pole:Vector3,a:float,c:float):
 var v=target-origin
 var dist=clampf(v.length(),absf(a-c)+.0002,a+c-.00008)
 var axis=v.normalized() if v.length_squared()>.000001 else Vector3.DOWN
 var bend=pole-axis*pole.dot(axis)
 if bend.length_squared()<.0001:bend=axis.cross(Vector3.RIGHT if absf(axis.x)<.87 else Vector3.UP)
 var along=(dist*dist+a*a-c*c)/(2.*dist)
 return origin+axis*along+bend.normalized()*sqrt(maxf(0.,a*a-along*along))

func aim_down(bone,dir:Vector3,size0:float,weight=1.):
 if dir.length_squared()<.0000001:return
 var rot=Quaternion(Vector3.DOWN,dir.normalized())
 if weight<1.:rot=bone.global_basis.orthonormalized().get_rotation_quaternion().slerp(rot,weight)
 bone.global_basis=Basis(rot).scaled(Vector3.ONE*size0)

func plant(m,i,ankle_global:Vector3,forward_global:Vector3):
 var axis=m.root.global_basis.orthonormalized()
 var size0=m.root.global_basis.get_scale().x
 var pole=(forward_global.normalized()*.65-axis.z*.35+axis.x*(i*2-1)*.094)
 var base=m.legs[i].global_position
 var knee=limb_joint(base,ankle_global,pole,.355*size0,.355*size0)
 aim_down(m.legs[i],knee-base,size0)
 aim_down(m.knees[i],ankle_global-knee,size0)
 var forward=forward_global.normalized()
 if absf(forward.y)>.998 or forward.length()<.1:forward=-axis.z
 m.feet[i].global_basis=Basis.looking_at(forward,UP).scaled(Vector3.ONE*size0)

func grasp(m,i,grip_global:Vector3,influence:float):
 if influence<=.0001:return
 m.hands[i].basis=m.hands[i].basis.slerp(Basis.IDENTITY,influence)
 var axis=m.root.global_basis.orthonormalized()
 var size0=m.root.global_basis.get_scale().x
 var arm=m.arms[i]
 var base=arm.global_position
 var pole=axis*Vector3((i*2-1)*.81,-1.,.61)
 var elbow=limb_joint(base,grip_global,pole,.284*size0,.282*size0)
 aim_down(arm,elbow-base,size0,influence)
 aim_down(m.fore[i],grip_global-elbow,size0,influence)


# A resting hand uses the local thigh axis. Solve to a wrist joint and then
# turn the hand palm down. The old single elbow-to-fingers link put the
# fingertips under a raised knee whenever the cushion or footwell changed.
func rest_lap(m, weight:float=1., brace:float=0., support:Vector3=Vector3.ZERO):
 if weight<=.00001:return
 var b0:Basis=m.body.global_basis.orthonormalized()
 var factor:float=m.root.global_basis.get_scale().x
 var h:Transform3D=m.hips.global_transform
 var inverse=h.affine_inverse()
 for i in 2:
  var s=i*2.-1.
  var knee:Vector3=inverse*m.knees[i].global_position
  var hip=Vector3(s*.104,0,0)
  var thigh=knee-hip
  var up=Vector3.RIGHT.cross(thigh).normalized()
  if up.y<.15:up=Vector3.UP
  var digits=Vector3(-s*.23,clampf(thigh.y/.355,-.31,.32),-.97).normalized()
  var side=digits.cross(up).normalized()
  var normal=side.cross(digits).normalized()
  var center=hip.lerp(knee,.798 if i else .862)
  if not i:center.x-=.043
  if m.woman and i==0:
   center.z=-.33
   center.x=minf(center.x,-.133)
  center.y=maxf(.164+.036*knee.y,.168+.863*knee.y)
  if s>0. and not m.woman:center.y+=.004
  var use_rail=brace if i==1 else 0.
  if use_rail>.0001:
   center=center.lerp(inverse*support+up*.029,use_rail)
   center.y+=.108*sin(use_rail*PI)
   digits=digits.lerp(Vector3(.41,-.28,-.87),use_rail).normalized()
   side=digits.cross(up).normalized()
   normal=side.cross(digits).normalized()
  var wrist=h*(center-digits*.052)
  var arm=m.arms[i]
  var fore=m.fore[i]
  var elbow=limb_joint(arm.global_position,wrist,b0*(Vector3(-1.7,-.4,-1.15) if m.woman and i==0 else Vector3(s*(1.04 if i==0 else .886),-1.,.35)),.284*factor,.23*factor)
  aim_down(arm,elbow-arm.global_position,factor,weight)
  aim_down(fore,wrist-elbow,factor,weight)
  var palm=b0*Basis(normal*s,-digits,side*s)
  var relative=fore.global_basis.orthonormalized().inverse()*palm
  m.hands[i].basis=m.hands[i].basis.slerp(relative,weight)

