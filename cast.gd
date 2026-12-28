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
 var m=person_upper(pos,ang,p,rr(0,6))
 preload("res://portrait.gd").build(self,m,p)
 person_lower(m)
 cast.append(m)
 return m

# A counter keeper can be prepared out of view across several frames.
# Each part flushes the shared builder before another actor can use it.
func person_upper(pos,ang,p,phase):
 var root=Node3D.new()
 add_child(root)
 root.position=pos
 root.rotation.y=ang
 root.scale=Vector3.ONE*(p.height/178.)
 var torso=Node3D.new()
 root.add_child(torso)
 var m={"root":root,"body":torso,"arms":[],"fore":[],"hands":[],"legs":[],"knees":[],"feet":[],"woman":p.female,"profile":p,"lap_mix":0.,"phase":phase}
 b.anatomical=true
 preload("res://tailor.gd").build(self,m,p)
 m.head=Node3D.new()
 torso.add_child(m.head)
 m.head.position=UP*1.429
 b.anatomical=false
 return m

func person_lower(m):
 var torso=m.body
 var p=m.profile
 b.anatomical=true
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
   # Leave clearance under the wrap when the thigh folds back against
   # the chest. Preserve the width of the exposed knee on a bicycle.
   var radius=.072 if preload("res://identity.gd").can_tuck(p) else .092
   b.rod(Vector3.ZERO,Vector3(0,-.301,0),radius,skirt,.067,18)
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
   if p.get("child",false) and p.footwear==3 and bottom in [8,9]:
    b.rod(Vector3(0,-.177,.009),Vector3(0,-.346,0),.065,Color("ede6d8"),.043,18)
    b.rod(Vector3(0,-.175,.009),Vector3(0,-.207,.007),.066,Color("ede6d8").darkened(.045),.064,18)
    b.rod(Vector3(0,-.187,.009),Vector3(0,-.193,.008),.066,skirt,.066,18)
  if bottom in [4,6,7]:b.egg(Vector3(0,-.336,0),Vector3(.043,.053,.042),skin,12,7)
  m.knees.append(preload("res://anatomy.gd").pivot(b,leg,Vector3(0,-.355,0)))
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
  var lining=.89 if preload("res://identity.gd").can_tuck(p) else 1.
  b.egg(Vector3.ZERO,Vector3(.185*wide,.093,.114)*lining,skirt,18,10)
 m.hips=b.flush(torso,UP*.79)
 m.wrap=make_wrap(m.hips,p.shirt if m.tunic else skirt,long_form,p,wide)
 b.anatomical=false
 preload("res://anatomy.gd").build(m)
 finish_clothes(m)
 var budget=get("distance_lod")
 if budget:preload("res://crowd_lod.gd").install(m,budget)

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
 if barefoot:
  if not empty:preload("res://anatomy.gd").bare_foot(b,p,j)
  return
 else:
  b.egg(Vector3(0,-.035,-.051),Vector3(.074,.026,.136),dark,20,9)
  b.egg(Vector3(0,-.029,-.051),Vector3(.0745,.018,.1365),leather,20,9)
 if shoe:
  b.egg(Vector3(0,.001,-.054),Vector3(.071,.045,.128),leather,20,10)
  b.egg(Vector3(0,.021,-.004),Vector3(.065,.055,.077),leather,20,10)
  for k in 4:
   var h=Vector3(0,.043+.006*k,-.085+.011*k)
   b.rod(h-R*.029,h+R*.029,.0028,Color("a28160"))
  return
 preload("res://sandals.gd").make(b,p,j,empty,leather,brass,dark)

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
uniform float floor_pose = 0.;
uniform float bus_step = 0.;
uniform float seat_height;
uniform mat3 lap_frame;
uniform mat3 waist_basis = mat3(1.);
uniform bool ankle_length;
uniform float squat = 0.;
uniform float gait;
uniform float cut;
uniform bool checks;
uniform bool wrap_cut;
uniform bool doubled;
uniform float sweep;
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
 // A folded mundu doubles back on itself. It does not have a skirt's flare.
 if(wrap_cut){
  width=.193+.025*smoothstep(-.35,-.04,t)-.030*smoothstep(.07,1.08,t)-.013*hem;
  width+=.007*gait*rise;
  ripple*=.62;
 }
 width*=mix(cut,max(.971,cut),rise);
 float radius=.19-.036*smoothstep(-.21,.27,t)-.028*narrow+.017*hem;
 radius*=mix(cut,1.,rise);
 if(wrap_cut)radius-=.013*rise+.016*hem;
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
 if(loose>.9){
  // The school skirt has more free hem than a straight wrap.
  float give=smoothstep(.15,1.2,t)*(1.-seated)*(1.-squat);
  air+=.35*give;
  p+=give*(right*.014+up_dir*x*.012)*sweep;
 }
 float flap=air*(.64+.32*catch0+.14*sin(a*4.+3.*t));
 p+=breeze*(flap*.062);
 p+=up_dir*(flap*length(breeze)*.03);
 float floor_y=dot(hem_ankle,up_dir)+.016;
 p+=up_dir*max(0.,floor_y-dot(p,up_dir))*tail*(1.-gait*.66);
 // Constrain the cloth at the height of each shin. During a stride the
 // rear heel crosses the old interpolated panel, especially in a breeze.
 if(ankle_length && !wrap_cut && seated<.05 && squat<.03 && t>.35){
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
  float drape_end=planted+(wrap_cut?.023:.061)+.009*abs(u)+min(.085,local_lift*.52);
  p.y=mix(p.y,drape_end,edge);
  p.z=mix(p.z,min(p.z,back_edge+.018+ripple),edge*gather*back_span);
 }
 // Hang the overlapping sheet from the pelvis. Sample *both* legs at
 // the row's actual height and span the forward knee and trailing calf.
 // Ease back to the bent-hip solver as the body sits or crouches.
 if(wrap_cut && seated<.34 && squat<1. && t>0. && (!doubled || gait<1.)){
  float hang=(1.-smoothstep(0.,.34,seated))*(1.-squat);
  if(doubled)hang*=1.-gait;
  float drop=doubled?smoothstep(.16,1.,t):smoothstep(.3,1.9,t);
  float anchor=min(al.y,ar.y);
  float leg_y=mix(kl.y,kr.y,side);
  float lifted=mix(al.y,ar.y,side)-anchor;
  float knee_y=doubled?mix(min(kl.y,kr.y),leg_y,.33):anchor*.49;
  // A walking hem follows the planted foot. Pick up a small amount
  // of cloth near the lifting heel instead of yanking that half up.
  float walk=1.-smoothstep(.0,.63,gait);
  float edge_y=anchor+.041+min(.117,lifted*.92);
  float lift=mix(lifted,abs(al.y-ar.y),smoothstep(.47,.94,-v)*.65);
  edge_y=mix(edge_y,anchor+.043+min(.096,lift*.59),walk);
  edge_y+=gait*(.034+.056*abs(al.y-ar.y));
  float y=knee_y*min(1.,t)+max(0.,(t-1.)/.954)*(edge_y-knee_y);
  y+=drop*(.007*u+.004*sin(3.*a)+.004*sweep*x);
  if(doubled){
   // The returned edge rises into the tuck. Tension fades at each hip.
   y+=drop*(.009+.008*v+.026*exp(-3.7*(a-.23)*(a-.23)));
  }
  vec3 l=mix(vec3(-.104,0.,0.),kl,clamp(y/min(kl.y,-.05),0.,1.));
  vec3 r=mix(vec3(.104,0.,0.),kr,clamp(y/min(kr.y,-.05),0.,1.));
  l=mix(l,al,clamp((y-kl.y)/min(al.y-kl.y,-.05),0.,1.));
  r=mix(r,ar,clamp((y-kr.y)/min(ar.y-kr.y,-.05),0.,1.));
  float down=clamp(y/min(anchor,-.15),0.,1.);
  float heel=max(al.z,ar.z);
  float clear=smoothstep(.0,.53,-v);
  float wide=max(width,.192-.006*hem)+ripple;
  if(!doubled)y+=.017*hem*max(0.,v);
  float bent=min(kl.z,kr.z);
  vec3 draped=vec3(u*wide+mix(l.x+.104,r.x-.104,side),y,0.);
  if(walk<1.){
   float lead=smoothstep(-.092,.092,l.z-r.z);
   float cover=mix(1.-lead,lead,front);
   float span=smoothstep(.02,.65,abs(v));
   float rim=mix(l.z,r.z,mix(side,cover,span));
   // Bridge the negative space behind a flexing knee. A tensioned
   // panel from seat to heel cannot curl in against the knee hollow.
   float seat_span=mix(.045,heel,down);
   float rear0=max(max(l.z,r.z)+.021,seat_span+.035*sin(down*3.14159));
   rear0=max(rear0,heel*smoothstep(.02,.79,down));
   rim=mix(rim,rear0,clear);
   float gap=mix(.14,.11,smoothstep(.0,.9,t))-.019*hem;
   gap+=.014*clear+.012*hem;
   // Round off the knee where the projecting line of the shin changes
   // direction. The small lift over the ankle leaves the sandal free.
   gap+=.012*exp(-31.*(t-.76)*(t-.76))+.012*exp(-32.*(t-1.24)*(t-1.24));
   gap+=.014*smoothstep(.23,.5,abs(l.z-r.z));
   // Allow the cloth to round over the kneecap and fall toward the foot.
   float shin_z=mix(bent,min(al.z,ar.z),smoothstep(.77,2.1,t));
   float bend_front=max(0.,min(l.z,r.z)-shin_z);
   float drive=smoothstep(.06,.68,t)*smoothstep(.03,.65,v);
   rim-=drive*max(0.,min(l.z,r.z)-bent)*gait*(1.-smoothstep(.77,1.82,t));
   // At a run the knee can rise between two rows. Include a rounded
   // allowance in front of each kneecap before adding the loose edge.
   if(gait>0. && !doubled){
    float over=mix(kl.y,kr.y,smoothstep(-.05,.05,kl.z-kr.z));
    float pad=1.-smoothstep(.063,.219,abs(y-over));
    float buffer=min(rim,bent-.032);
    rim=mix(rim,buffer,pad*gait*smoothstep(.03,.56,v));
   }
   if(!doubled)rim-=min(bend_front,.068)*smoothstep(.82,1.29,t)*smoothstep(.02,.58,v);
   draped.z=rim-v*(gap+ripple);
  }
  // A slightly taut panel connects the seat to the back of the calf.
  // Ease into the hem along the shin rather than following the inside
  // of the knee joint and making a second corner underneath it.
  if(walk>0.){
   float calf0=smoothstep(.19,1.,down);
   float trailing=max(mix(.018,heel,down),max(l.z,r.z)-.019);
   trailing+=.024*smoothstep(.03,.16,abs(al.y-ar.y))*smoothstep(.41,.85,down);
   float leading=mix(bent,min(al.z,ar.z),smoothstep(.78,1.97,t));
   float towards=smoothstep(.035,.895,abs(v));
   float belly=mix(.0,bent,smoothstep(-.27,.93,t));
   float edge=mix(trailing,mix(belly,leading,smoothstep(.52,.9,t)),front);
   float along=mix(l.z,r.z,smoothstep(-.82,.82,x));
   float local=mix(along,.5*(trailing+belly),.54);
   float centre=mix(local,edge,towards);
   float clearance=mix(.134,.088,calf0)+.011*clear;
   clearance-=.015*front*exp(-7.*(t-.933)*(t-.933));
   draped.z=mix(draped.z,centre-v*(clearance+ripple),walk);
   // Leave clearance on the outside edge of the raised heel.
   float swing=smoothstep(.015,.135,lifted)*hem*walk;
   draped.z+=.037*swing*smoothstep(.18,.71,-v);
   draped.x+=.020*swing*u;
  }
  draped.x+=sweep*drop*.007;
  draped.z+=drop*sweep*(.006+.005*cos(a*3.));
  draped+=breeze*drop*(doubled?.012:.021);
  p=mix(p,draped,hang*smoothstep(.0,mix(.56-.19*gait,.205,walk),t));
  axis=normalize(mix(axis,depth,hang*smoothstep(0.,.48,t)));
 }
 if(wrap_cut && doubled){
  float half_sit=4.*seated*(1.-seated);
  p+=axis*(.037*half_sit*smoothstep(.22,.83,t)*v);
  p+=right*(.010*half_sit*smoothstep(.22,.83,t)*u);
  p.z-=gait*.015*v*smoothstep(.16,.72,t);
 }
 // On a high bus step the leading kneecap can rise above the belt
 // in the leaning pelvis frame. Lift the near corner over it. The
 // other leg and the lowered rear hem keep the ordinary hanging cut.
 if (bus_step>0. && wrap_cut && t>-.31) {
  for(int j=0;j<2;j++){
   vec3 k=j==0?kl:kr;
   vec3 f=j==0?al:ar;
   float sign_x=j==0?-1.:1.;
   float high=smoothstep(-.305,-.166,k.y)*bus_step;
   float near_side=smoothstep(-.61,.12,u*sign_x);
   float facing=smoothstep(-.18,.44,v);
   float lift=high*near_side*smoothstep(-.31,.09,t);
   float along=smoothstep(-.28,.42,t);
   float turn0=smoothstep(.39,.81,t);
   float fall=smoothstep(.78,1.87,t);
   vec3 cap0=k+vec3(0.,.131*(1.-turn0),-.027-.095*turn0);
   vec3 over=mix(vec3(p.x,.118,-.177),cap0,along);
   over=mix(over,vec3(f.x,p.y,min(f.z,k.z+.109)-.109),fall);
   float extra=lift*(1.-smoothstep(1.32,1.89,t));
   p.y=mix(p.y,max(p.y,over.y+ripple),extra*facing);
   p.z=mix(p.z,min(p.z,over.z-ripple),extra*facing);
   float seam=smoothstep(.57,.98,u*sign_x);
   p.x+=sign_x*max(0.,.111+sign_x*(k.x-p.x))*seam*extra;
  }
 }
 vec3 out_dir=normalize(right*x+axis*z);
 // Sitting on a bench places the knees well in front of the seat.
 // Sweep the cloth from the waist, around both kneecaps and down the
 // shins in the upright player frame, independent of the chest angle.
 if (wrap_cut && seated>.001 && floor_pose<.345 && squat<1.){
  vec3 l=lap_frame*kl, r=lap_frame*kr;
  vec3 fa=lap_frame*al, fb=lap_frame*ar;
  float side0=smoothstep(-.76,.76,x);
  vec3 k=mix(l,r,side0);
  vec3 f=mix(fa,fb,side0);
  float mid=1.-smoothstep(.0,.82,abs(x));
  float across= .5+.5*v;
  float enter=smoothstep(-.26,.74,t);
  float crown=smoothstep(.52,.94,t);
  float bend0=smoothstep(.65,1.22,t);
  float calf0=clamp((t-.975)/.979,0.,1.);
  float shin0=smoothstep(.95,1.954,t);
  float rear0=smoothstep(.07,.92,-v);
  vec3 belt=lap_frame*vec3(x*.206*cut,.118-.112*smoothstep(-.36,.10,t),-v*.163*cut);
  float leg_width=mix((r.x-l.x)*.5,(fb.x-fa.x)*.5,shin0);
  float edge0=mix(.104,.076,shin0);
  float centre0=mix((r.x+l.x)*.5,(fa.x+fb.x)*.5,shin0);
  float z0=mix(k.z,f.z,shin0);
  float slack=.017*mid+.005*cos(7.*a);
  float high=mix(k.y+.132-slack,k.y+.012,bend0);
  float low=mix(-.099,k.y-.084,crown);
  vec3 lap_pt=vec3(centre0+u*(leg_width+edge0),mix(low,high,across),z0-v*mix(.100,.079,shin0));
  lap_pt.z+=.078*v*(1.-crown);
  lap_pt.y+=.028*sin(3.14159*enter)*across+.004*pleat;
  lap_pt.y=mix(lap_pt.y,mix(min(fa.y,fb.y),f.y,.31)+.031,calf0);
  lap_pt.y-=.049*smoothstep(.79,1.016,t)*(doubled?1.:0.);
  vec3 cloth=mix(belt,lap_pt,mix(enter,smoothstep(-.10,.972,t),rear0));
  float under=smoothstep(-.14,.584,t)*(1.-smoothstep(.47,.92,t));
  cloth.z+=.051*rear0*sin(3.14159*enter);
  cloth.z=mix(cloth.z,.137-.038*smoothstep(.0,.51,t),rear0*under);
  cloth.y+=.037*sin(3.14159*enter)*across;
  cloth.y+=.013*front*sin(5.*a+1.7*t)*enter;
  float sit=seated*(1.-smoothstep(.035,.345,floor_pose))*(1.-squat);
  vec3 facing=normalize(vec3(x,v*(1.-bend0),-z*(.14+bend0)));
  vec3 n=normalize(mix(vec3(x,0.,-z),facing,enter));
  p=mix(p,transpose(lap_frame)*cloth,sit);
  // The two endpoints both clear the knee, but the interpolation
  // crosses it as the torso leans into a sit. Bow the front outward
  // along that short arc, releasing at full extension and at rest.
  float tension=4.*sit*(1.-sit)*smoothstep(.11,.72,v);
  tension*=smoothstep(.22,.68,t)*(1.-smoothstep(1.06,1.52,t));
  p+=transpose(lap_frame)*vec3(0.,.022,-.043)*tension;
  out_dir=normalize(mix(out_dir,transpose(lap_frame)*n,sit));
 }

 // A cross-legged lap needs a hanging hem. Use the upright actor frame
 // here so that turning either shin inward cannot rotate the cloth upward.
 if (wrap_cut && floor_pose>.0) {
  float settle=smoothstep(.035,.345,floor_pose);
  vec3 l=lap_frame*kl, r=lap_frame*kr;
  vec3 fa=lap_frame*al, fb=lap_frame*ar;
  float theta=abs(atan(x,z));
  float flank=sign(x);
  float part=clamp(x/.758,-1.,1.);
  vec3 k=mix(l,r,.5+.5*part);
  float mid=1.-smoothstep(.0,.83,abs(part));
  float ease=smoothstep(-.37,.04,t);
  float enter=smoothstep(-.29,.738,t);
  float crown=smoothstep(.58,.891,t);
  float roll=smoothstep(.64,1.014,t);
  float fall=smoothstep(.97,1.954,t);
  float base=-seat_height+.012;
  float cross_legs=smoothstep(.28,.89,floor_pose);
  // Map a continuous front panel onto two rounded knee caps. The rear
  // of each arc returns behind the thigh before curving around the seat.
  float phase=clamp((theta-.86)/1.466,0.,1.)*2.57;
  vec3 radial=vec3(flank*sin(phase),0.,-cos(phase));
  float radius0=.035+.076*crown-.019*roll;
  vec3 rim=k+radial*radius0;
  float hollow=.083*mid+.017*sin(6.*a+2.2*t);
  float lip=mix(k.y+.112-hollow,k.y-.033-.031*mid,roll);
  lip+=.009*sin(7.*a+.57)*roll;
  lip-=.072*roll*smoothstep(1.4,2.52,theta);
  rim.y=lip;
  rim.z=mix(rim.z,min(l.z,r.z)-.022-.056*crown,mid*.75);
  float rear=smoothstep(2.326,3.14,theta);
  if(theta>2.326){
   float run=clamp(abs(x)/.728,0.,1.);
   rim.x*=run;
   rim.z=mix(.161-.043*roll,rim.z,pow(run,2.45));
   rim.y=mix(max(base,-.096-.036*roll),lip,smoothstep(.29,1.,run));
  }
  // Hold the waistband against the lower torso. Carry the outer sheet
  // over the knees and let its centre sag between their unequal heights.
  vec3 waist=lap_frame*vec3(u*mix(.184,.211,ease)*cut,.125-.055*ease,-v*mix(.144,.163,ease)*cut);
  vec3 laid=mix(waist,rim,enter);
  float arch=sin(3.14159*enter);
  laid.y+=arch*(.041+.02*mid)*(1.-rear);
  laid.z+=arch*.039*rear;
  laid.x+=.011*u*arch;
  laid.z-=.032*v*arch;
  float edge=1.-smoothstep(.856,1.894,theta);
  if(doubled){
   float lift=max(0.,max(fa.y,fb.y)+.063-laid.y);
   laid.y+=lift*edge*cross_legs*(1.-smoothstep(.46,.88,abs(part)));
  }else{
   float reach=min(min(fa.z,fb.z)-.231,min(l.z,r.z)-.119);
   float bow=smoothstep(.69,1.34,t);
   float fan=1.-smoothstep(.55,1.392,theta);
   laid.z=mix(laid.z,min(laid.z,reach),bow*fan);
   laid.y=mix(laid.y,base+.006*abs(u),fall);
   laid.x*=1.-.018*fall;
  }
  float wave=sin(10.*a+1.23*t)+.34*sin(17.*a-4.*t);
  vec3 n=normalize(mix(vec3(x,0.,-z),radial,enter*(1.-rear)));
  n=normalize(n+vec3(.129*u,(1.76-2.06*roll)*enter*(1.-rear),0.));
  laid+=n*(.006*wave+.009*sin(10.*t-5.*abs(part))*edge)*ease;
  laid.y=max(laid.y,base+.0035*wave);
  p=mix(p,transpose(lap_frame)*laid,settle);
  out_dir=normalize(mix(out_dir,transpose(lap_frame)*n,settle));
 }

 if(wrap_cut){
  // Fold the turned edge against the actual shirt cross-section.
  // This band is attached to the waist even during the brief point at
  // which the pelvis twists independently of the torso.
  float pin=1.-smoothstep(-.275,.085,t);
  float facing=smoothstep(-.12,.11,z);
  float slack=smoothstep(-.34,.065,t);
  float belt_h=-t*.34;
  float waist_depth=mix(.155,.168,facing)+.005*slack;
  vec3 belt_pt=vec3(x*((.201+.009*slack)*cut+UV2.x),belt_h,-v*(waist_depth*cut+UV2.y));
  vec3 n=normalize(waist_basis*vec3(.81*x,.04,-z));
  p=mix(p,waist_basis*belt_pt,pin);
  out_dir=normalize(mix(out_dir,n,pin));
  // The underside of the turned edge crosses the upper thigh as a
  // seated player leans forward. Clear the tapered thigh in its own
  // pose rather than inflating the whole cloth to the widest point.
  float sit0=smoothstep(.0,.38,max(seated,floor_pose));
  if(sit0>0. && t<.97){
   vec3 base=vec3((x>=0.?1.:-1.)*.104,0.,0.);
   vec3 leg=mix(kl,kr,step(.0,x))-base;
   float along=clamp(dot(leg,p-base)/max(.0001,dot(leg,leg)),0.,.85);
   vec3 offset=p-base-leg*along;
   float dist=length(offset);
   float safe=.115-.036*along;
   p+=offset*(max(.0,safe-dist)/max(.0001,dist))*sit0;
  }
  // Sheet relief is applied *after* leg clearance, so the free edge
  // stays on top of the inner panel even where both cover the knee.
  vec3 fold_normal=normalize(mix(out_dir,right*x+depth*z,transfer*.86));
  p+=fold_normal*VERTEX.y*(1.-.45*pin);
  // Long cotton ridges continue below the knot and collapse into softer
  // creases in the lap. Shadows between the ridges preserve the outline
  // even on sunlit off-white clothing.
  float ridge=sin(a*14.+.43*t+.17*sweep);
  p+=out_dir*(.0041*ridge*smoothstep(-.12,.71,t)*(1.-.38*seated));
 }
 VERTEX=p;
 vec3 across=right*z-axis*x;
 NORMAL=normalize(out_dir-across*((.115+.198*rise)*cos(10.*a+h*.86)+(COLOR.b-.5)*1.73));
 gold=COLOR.r;
 shade=COLOR.g*(1.+.045*pleat-.075*pow(abs(sin(5.*a+.47*t)),6.));
 if(wrap_cut){
  float yarn=cos(14.*a+.43*t+.17*sweep);
  float loft=smoothstep(-.18,.4,t);
  NORMAL=normalize(NORMAL-across*(.21*yarn*loft));
  shade*=1.-.142*loft*pow(.5+.5*yarn,3.);
  shade*=1.-.13*(1.-smoothstep(-.18,.18,t));
  shade*=1.-.17*seated*front*(1.-smoothstep(.0,.77,t));
 }
}
void fragment(){
 vec3 cloth=dye*shade;
 if (wrap_cut)cloth*=1.-.29*smoothstep(.54,.94,dot(dye,vec3(.2126,.7152,.0722)));
 if(checks){
  vec2 d=abs(fract(loom)-.5);
  vec2 fade=1.-smoothstep(vec2(.08),vec2(.47),fwidth(loom));
  vec2 line=(1.-smoothstep(vec2(.03),vec2(.09),d))*fade;
  vec2 alternating=step(vec2(1.),mod(loom,2.))*fade;
  vec2 pin=(1.-smoothstep(vec2(.008),vec2(.033),abs(d-.145)))*fade;
  float crossing=max(line.x,line.y);
  float thread=max(pin.x,pin.y);
  cloth*=1.-.20*(alternating.x+alternating.y);
  cloth=mix(cloth,braid*shade,.67*crossing);
  cloth+=vec3(.107*thread+.055*line.x*line.y)*shade;
 }
 if(wrap_cut){
  if(doubled && floor_pose>.035){
   vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
   NORMAL=normalize(mix(NORMAL,face*sign(dot(face,NORMAL)),.38*smoothstep(.035,.345,floor_pose)));
  }
  vec2 filament=loom*vec2(31.,10.);
  vec2 detail=(1.-smoothstep(vec2(.14),vec2(.51),fwidth(filament)))*cos(filament*6.283185);
  cloth*=1.+.012*(detail.x+detail.y);
 }
 ALBEDO=mix(cloth,braid*(wrap_cut?shade:1.),gold*.94);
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
 var sheet=style in [0,1,2,5]
 mat.set_shader_parameter("wrap_cut",sheet)
 mat.set_shader_parameter("doubled",sheet and folded)
 var school=style==9
 var sari=style==3
 var end=(1.954 if long_form else (1.202 if school else (1.081 if tunic else 1.014)))
 var loose=1. if school else (.61 if sari else (.5 if long_form else (.48 if tunic else .28)))
 mat.set_shader_parameter("loose",loose)
 mat.set_shader_parameter("ankle_length",long_form)
 mat.set_shader_parameter("breeze",Vector3.ZERO)
 var stations=[-.368,-.302,-.226,-.135,0.,.16,.32,.51,.72]
 if sheet:
  stations=[-.368,-.352,-.321,-.281,-.26,-.239,-.221,-.183,-.124,-.055,.025,.108,.194,.277,.36,.449,.542,.65,.77]
 if long_form:stations.append_array([.85,.937,1.,1.072,1.18,1.25,1.302,1.38,1.45,1.51,1.59,1.66,1.72,1.79])
 elif school:stations.append_array([.85,.937,1.02])
 elif tunic:stations.append(.858)
 stations.append_array([end-.125,end-.113,end-.106,end-.093,end-.084,end-.067,end-.054,end-.048,end-.02,end-.013,end])
 var angles=[]
 var segments=72 if school else 48
 for k in segments+1:angles.append(-PI+TAU*k/segments)
 if sari:
  for k in range(-22,23):angles.append(k*.017+.006)
 elif sheet:
  # One open sheet. Start below the overlap, go around the back and
  # end on top at the front. Close samples pick out the turned edge.
  angles.clear()
  for k in range(-6,40):angles.append(k*TAU/44.)
  angles.append_array([.052,.081,.116,.144,.177,.216,.25,.327])
  for d0 in [.72,.635,.55,.47,.397,.332,.273,.219,.17,.143,.124,.109,.097,.079,.055,.029,.015,.006,0.]:
   angles.append(TAU+.17-d0)
 angles.sort()
 var divs=angles.size()-1
 var offsets=PackedVector2Array()
 for j in stations.size():
  var t=stations[j]
  var d=end-t
  var rise0=smoothstep(-.37,.85,t)
  var fan=smoothstep(-.42,end,t)
  for k in divs+1:
   var raw=angles[k]
   var outer=raw>PI
   var edge=TAU+.17-raw
   var a=raw
   var lift=0.
   var row=t
   if sheet:
    # Both layers share the same grain and tuck point. The outside
    # edge drifts across the front as the cloth opens below the knot.
    if outer:a-=TAU
    var drape=smoothstep(-.25,end,t)
    a+=(-.098+.262*drape+.028*sin(t*5.))*(1.-smoothstep(.28,1.62,absf(a)))
    row+=(-.021*sin(a*2.+.33)+.036*exp(-22.*a*a))*(1.-smoothstep(-.22,.27,t))
   var x=sin(a)
   var z=cos(a)
   var marking=[(d>.09 and d<.111) or (d>.014 and d<.055),d>.014 and d<.048,d>.014 and d<.109,false]
   var band=1. if marking[profile.border] and not (sheet and folded) else 0.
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
    width0=.061*pow(fan,1.88)-.012*sin(PI*fan)
    depth0=.051*fan*fan
    relief=.017*phase*rise0
    normal0=-sin(a*18.)*.34*rise0
    light-=.15*(1.-phase)*rise0
   elif tunic:
    width0=.016*(1.-rise0)+.031*fan*fan
    depth0=.006+.035*fan
    var slit=smoothstep(.965,.999,absf(x))*smoothstep(.32,.82,t)
    light-=.31*slit
    relief=-.01*slit
   elif sheet:
    # Pressed cotton, a rolled waist and a shadow just below its lip.
    var roll=smoothstep(-.372,-.323,t)*(1.-smoothstep(-.278,-.24,t))
    var lip=smoothstep(-.267,-.24,t)*(1.-smoothstep(-.24,-.175,t))
    var press=cos(13.*a+.84*t+.46*sin(7.*a-1.4*t))
    var crease=pow(.5+.5*press,4.)
    lift=.010*roll+.005*crease+.002
    light-=.32*lip+.11*(1.-crease)+.14*(1.-smoothstep(-.37,-.349,t))
    normal0=-.22*sin(13.*a+.84*t+.46*sin(7.*a-1.4*t))
    var free=1.-smoothstep(.04,.52,edge)
    var gap=raw-.17
    var occlude=smoothstep(-.017,.014,gap)*(1.-smoothstep(.018,.164,gap))
    if outer:
     var welt=1.-smoothstep(.013,.084,edge)
     lift+=free*(.012+.005*rise0)+.009*welt
     normal0+=.48*welt
     if edge<.009:
      lift-=.009
      light*=.57
     elif edge<.048:light+=.12
     if profile.border!=3:
      var kara=edge>.022 and edge<(.145 if profile.border==2 else .089)
      if kara or (profile.border==0 and edge>.106 and edge<.129):band=1.
    else:
     light*=1.-.52*occlude
    if d<.021:
     lift+=.006
     light*=.89
    elif d<.041:light*=.66
    if folded:
     # The lower half is drawn up into the waist. Two bias folds fall
     # away from the pinched end across the thighs, softer at the hips.
     var away=absf(a-.038)
     var across=1.-smoothstep(.69,1.79,away)
     var pinch=exp(-pow((t+.228)/.163,2.)-pow((a-.025)/.219,2.))
     lift+=.017*pinch
     normal0+=.25*pinch*signf(a-.025)
     var line=t+.25-(.59 if a>.038 else .42)*pow(away,.89)
     var fold0=exp(-pow(line/.083,2.))+.62*exp(-pow((line-.225)/.108,2.))
     var valley=exp(-pow((line-.094)/.063,2.))+.59*exp(-pow((line-.35)/.092,2.))
     var bias=exp(-pow((line-.55)/.115,2.))*across
     lift+=across*(.013*fold0-.003*valley)+.009*bias
     light-=.13*bias
     light+=across*(.12*fold0-.265*valley)
     normal0+=across*.24*(fold0-valley)*signf(a-.038)
     # The hem is the fold. The original horizontal kara returns to the waist.
     if profile.border!=3:
      if t>=-.321 and t<-.28:band=.84
   # Turn the inside of the existing rolled edge back into the waist.
   # The camera sees this opening over the back of a bending player.
   if sheet and j==0:
    width0-=.078*wide
    depth0-=.088*wide
   points.append(Vector3(x,lift,z))
   attrs.append(Vector2(a,row))
   offsets.append(Vector2(width0+relief,depth0+relief))
   bands.append(Color(band,clampf(light,.16,1.),clampf(.5+normal0*.61,0.,1.),1.))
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
 squat=maxf(squat,m.get("work_squat",0.))
 preload("res://anatomy.gd").sync(m)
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
 if not m.hips.basis.is_equal_approx(Basis.IDENTITY) or m.get("belt_turn",false):
  mat.set_shader_parameter(&"waist_basis",waist)
  m.belt_turn=not waist.is_equal_approx(Basis.IDENTITY)
 var boarding=m.get("bus_step",0.)
 if boarding>0. or m.get("step_drape",false):
  mat.set_shader_parameter(&"bus_step",boarding)
  m.step_drape=boarding>0.
 var fold=m.get("floor_pose",0.)
 if fold>0. or m.get("floor_drape",true):
  mat.set_shader_parameter(&"floor_pose",fold)
  m.floor_drape=fold>0.
  if fold>0.:
   mat.set_shader_parameter(&"seat_height",(m.body.transform*hip).y)
 if fold>0. or m.lap_mix>.001:
  mat.set_shader_parameter(&"lap_frame",m.body.basis*m.hips.basis)
 for i in 2:
  var joint:Transform3D=m.legs[i].transform*m.knees[i].transform
  mat.set_shader_parameter(&"kl" if i==0 else &"kr",waist*(joint.origin-hip))
  mat.set_shader_parameter(&"al" if i==0 else &"ar",waist*(joint*m.feet[i].position-hip))
 mat.set_shader_parameter(&"breeze",m.get("breeze",Vector3.ZERO))
 if m.profile.bottom in [0,1,2,5,9]:
  mat.set_shader_parameter(&"sweep",sin(TAU*(m.phase-.12))*m.get("stride",0.))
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
const HandForm=preload("res://hand_form.gd")
func pose(model,dt,speed,mode=0):
 if model.has("cabin_brace"):model.erase("cabin_brace")
 if model.has("floor_pose"):model.erase("floor_pose")
 if model.has("bus_step"):model.erase("bus_step")
 if model.has("work_squat"):model.erase("work_squat")
 HandForm.gait(model,absf(speed),mode)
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
 if model.has("footwork"):preload("res://stride.gd").reset(model)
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

func people(progress=Callable()):
 var hero=person(Vector3(0,0,10),Color("276b71"),ivory,1)
 hero.avatar=true
 b.rod(Vector3(0,-.31,0),Vector3.ZERO,.117,Color("7c9893"))
 b.rod(Vector3(0,-.04,0),Vector3.ZERO,.122,brass)
 b.rod(Vector3(0,-.32,0),Vector3(0,-.27,0),.122,dark)
 carry=b.flush(hero.fore[1],Vector3(0,-.33,-.04))
 carry.visible=false
 person(Vector3(-6.34,.32,5),ivory,teal,0,false,-PI/2)
 if progress.is_valid():await progress.call("Meeting the villagers",.44)
 person(Vector3(13,.005,11.49),Color("7a322c"),Color("df9146"),1,true,-.2)
 person(Vector3(18.49,.005,12.48),Color("7a9b92"),ivory,0,false,1.9)
 if progress.is_valid():await progress.call("Meeting the villagers",.455)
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
  # Hand the browser a frame between pairs, after the shared builder
  # has been flushed. The roster and random draw order stay identical.
  if progress.is_valid() and i%2==0:await progress.call("Meeting the villagers",.47+.006*i)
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
 # Shape the fingers in advance of contact. The outward reach
 # briefly opens the hand before the fingers close around the target.
 HandForm.flex(m.hands[i],.53*sin(PI*influence),.81*smoothstep(.47,1.,influence))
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
  HandForm.flex(m.hands[i],.18*weight*(1.-use_rail),use_rail*.84)
  var palm=b0*Basis(normal*s,-digits,side*s)
  var relative=fore.global_basis.orthonormalized().inverse()*palm
  m.hands[i].basis=m.hands[i].basis.slerp(relative,weight)
 if m.has("cabin_brace"):preload("res://cabin_brace.gd").protect(self,m)

