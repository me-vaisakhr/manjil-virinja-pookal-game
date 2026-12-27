extends RefCounted

# Distances here are in the unscaled character frame. The root stays
# with the collision body. The visible neck floats relative to the river.
const Y=Vector3.UP
const X=Vector3.RIGHT
const F=Vector3.FORWARD
const SURFACE=-.225
const Portrait=preload("res://portrait.gd")
# Phase, wrist position from the corresponding shoulder. The catch is
# wide, the elbows fold underneath, then the hands shoot forward together.
const TIMING=[0.,.16,.32,.47,.57,.74,.88,1.]
const STROKE=[
 Vector3(-.118,-.032,-.486),Vector3(.046,-.009,-.501),
 Vector3(.361,-.039,-.331),Vector3(.196,-.139,-.165),
 Vector3(-.078,-.157,-.208),Vector3(-.119,-.045,-.457),
 Vector3(-.120,-.028,-.485),Vector3(-.118,-.032,-.486)]
# Equally spaced phases for the FAST stroke. Upper arm and forearm
# directions are in the swimmer's heading frame, mirrored on the left.
# 0 reaches, 2 catches, 4 pushes past the ribs and 6 recovers elbow first.
# Separate rays retain the exact bone lengths even between key poses.
const UPPER=[
 Vector3(.13,-.03,-1.), Vector3(.25,-.09,-1.),
 Vector3(.61,-.18,-.78), Vector3(.67,-.29,.51),
 Vector3(.24,.03,.98), Vector3(.34,.47,.86),
 Vector3(.66,.87,.13), Vector3(.51,.44,-.84)]
const LOWER=[
 Vector3(-.19,-.07,-1.), Vector3(-.26,-.4,-.92),
 Vector3(-.52,-.91,-.13), Vector3(-.63,-.83,-.08),
 Vector3(-.10,-.53,.89), Vector3(.20,-.62,.72),
 Vector3(.13,-.82,-.57), Vector3(-.32,-.61,-.77)]
var crawl=0.
var impact_arm=-1
var phase=.0
var pace=.0
var splash=false
var palms=[Vector3.ZERO,Vector3.ZERO]

func _path(t:float)->Vector3:
 for i in range(TIMING.size()-1):
  if t>TIMING[i+1]:continue
  var a=STROKE[posmod(i-1,7)]
  var b=STROKE[i]
  var c=STROKE[i+1]
  var d=STROKE[(i+2)%7]
  return b.cubic_interpolate(c,a,d,(t-TIMING[i])/(TIMING[i+1]-TIMING[i]))
 return STROKE[0]

func _ray(keys:Array,t:float)->Vector3:
 var k=floori(t)
 var a:Vector3=keys[k]
 return a.cubic_interpolate(keys[(k+1)%8],keys[(k+7)%8],keys[(k+2)%8],t-k).normalized()

# Use the outboard direction as the reference for each shoulder. This
# keeps roll continuous when an arm moves from behind to overhead. The
# swing never crosses the opposite shoulder or changes the bone length.
func _reach(ray:Vector3,side:float)->Basis:
 return Basis(Quaternion(X*side,ray))*Basis(Vector3.BACK,side*PI*.5)

# Blend the swing independently from axial twist. A direct quaternion
# blend can flip the bend direction near 180 degrees during a wade.
func _swing(start:Basis,ray:Vector3,w:float,side:float)->Basis:
 if w>=.99999:return _reach(ray,side)
 var from=-start.y.normalized()
 var twist=_reach(from,side).transposed()*start
 return _reach(from.slerp(ray,w).normalized(),side)*twist.slerp(Basis.IDENTITY,w)

func _arm(g,m,i,w:float,sweep:Vector3,turn:float):
 var s=i*2.-1.
 var scull=sin(turn)
 var hold=Vector3(.292+.101*scull,.006-.041*cos(turn),-.217+.061*scull)
 var target=hold.lerp(sweep,pace)
 # Keep the palms close to the surface on smaller frames. A constant
 # freeboard would otherwise lift the child's hands out of the water.
 var scale0=m.root.global_basis.get_scale().x
 target.y-=.207*(1./scale0-1.)
 # When the elbows fold below the chest the wrists pass side-by-side
 # beneath the chin. Leave room for both thumbs as the hands extend.
 var recover=smoothstep(.49,.6,phase)*(1.-smoothstep(.66,.79,phase))
 target.x+=.051*recover*pace
 target.x=maxf(target.x,.078-absf(m.arms[i].position.x))
 target.x*=s
 target=target.limit_length(.510)
 # A low elbow on the inward pull clears the jaw and keeps the hands
 # at the surface during recovery. Both bone lengths are from the mesh.
 var pole=Vector3(s*(.84-.34*scull),-.36,.52)
 var elbow=g.limb_joint(Vector3.ZERO,target,pole,.284,.23)
 var bank=.37*sin(turn-1.26)*pace+.25*cos(turn)*(1.-pace)
 var upper=elbow.normalized()
 var lower=(target-elbow).normalized()
 var hand=lower.lerp(F,.26+.49*recover*pace).normalized()
 var arm=m.arms[i]
 var start=m.body.basis*arm.basis
 var middle=start*m.fore[i].basis
 var end=middle*m.hands[i].basis
 if crawl>.0001:
  var t=fposmod(phase+.5*(1-i),1.)*8.
  var mirror=Vector3(s,1.,1.)
  var u=_ray(UPPER,t)*mirror
  var l=_ray(LOWER,t)*mirror
  # The relaxed hand trails the elbow, then points forward for entry.
  var h=l.lerp(_ray(LOWER,fposmod(t-.39,8.))*mirror,.64).normalized()
  # Interpolate directions through an outboard arc. Blending Euler
  # shoulder angles here would reverse at the rear of every stroke.
  var out=X*s*crawl*(1.-crawl)
  u=(u+out*1.7).normalized()
  l=(l+out*.81).normalized()
  h=(h+out*.81).normalized()
  upper=upper.slerp(u,crawl).normalized()
  lower=lower.slerp(l,crawl).normalized()
  hand=hand.slerp(h,crawl).normalized()
 # Blend in a common frame before returning each joint to its parent.
 # During a wade the base pose is still being driven by the walking rig.
 var a=_swing(start,upper,w,s)
 var b=_swing(middle,lower,w,s)
 var wrist=_swing(end,hand,w,s)*Basis(Y,s*bank*w*(1.-crawl))
 arm.basis=m.body.basis.inverse()*a
 m.fore[i].basis=a.inverse()*b
 m.hands[i].basis=b.inverse()*wrist
 palms[i]=m.hands[i].to_global(Vector3.DOWN*.065)

func _kick(m,i,w:float,turn:float):
 var s=i*2.-1.
 # Alternating kicks when vertical. The moving stroke draws the heels
 # up together before turning the toes outward, whipping and gliding.
 var tuck=smoothstep(.315,.58,phase)*(1.-smoothstep(.62,.82,phase))
 var whip=smoothstep(.472,.669,phase)*(1.-smoothstep(.683,.902,phase))
 var fold=.48+.36*s*sin(turn)
 var hip=lerpf(.16+fold*.72,.027+.72*tuck,pace)
 var knee=lerpf(-.39-.80*fold,-.055-1.58*tuck,pace)
 var room=.64 if m.has_wrap and not m.profile.get("folded",false) else 1.
 var flare=lerpf(.2+.105*s*cos(turn),-.019+.38*whip,pace)*room
 var foot=lerpf(-.42+.32*s*cos(turn),-1.04+.89*whip,pace)
 var thigh=Basis.from_euler(Vector3(hip,-.31*s*whip*pace,flare*s))
 var shin=Basis.from_euler(Vector3(knee,0.,.30*s*room*whip*pace))
 var ankle=Basis.from_euler(Vector3(foot,-s*.51*whip*pace,.06*s))
 if crawl>.0001:
  # Six beats per full arm cycle. The heel and toes follow the thigh.
  var beat=turn*3.+i*PI
  thigh=thigh.slerp(Basis.from_euler(Vector3(-.066+.208*room*sin(beat),0.,s*.044)),crawl)
  shin=shin.slerp(Basis(X,-.092-.37*room*maxf(0.,sin(beat+.87))),crawl)
  ankle=ankle.slerp(Basis(X,-1.14+.107*sin(beat-.77)),crawl)
 m.legs[i].basis=m.legs[i].basis.slerp(thigh,w)
 m.knees[i].basis=m.knees[i].basis.slerp(shin,w)
 m.feet[i].basis=m.feet[i].basis.slerp(ankle,w)

func pose(g,dt:float,blend:float,model=null,water_speed=-1.,heave=0.):
 var m=g.hero if model==null else model
 impact_arm=-1
 splash=false
 if blend<=.0001:
  phase=0.
  pace=0.
  crawl=0.
  return
 var scale0=m.root.global_basis.get_scale().y
 var effort=absf(g.speed) if water_speed<0. else water_speed
 var speed=clampf(effort/1.46,0.,1.)
 # Keep the paired breaststroke at cruising pace. Bring in the crawl
 # under sustained fast input and release it before finding the bank.
 var crawl_effort=smoothstep(1.24,1.57,effort)*smoothstep(.73,.99,blend)
 crawl=move_toward(crawl,crawl_effort,dt*2.21)
 pace=lerpf(pace,smoothstep(.025,.74,speed),1.-exp(-dt*5.2))
 var old=phase
 phase=fposmod(phase+dt*(.54+.31*speed)/sqrt(scale0),1.)
 splash=old<.303 and phase>=.303 and pace>.35 and blend>.55
 if crawl>.5:
  # Only the entering hand throws spray. The other arm is pushing
  # underwater behind the shoulder at that instant.
  for i in 2:
   var at=.312+.5*i
   if old<at and (phase>=at or phase<old):impact_arm=i
  splash=impact_arm>=0 and blend>.68
 var w=clampf(blend,0.,1.)
 var turn=TAU*phase
 var breath=.5-.5*cos(turn)
 var lean=lerpf(.16+.034*sin(turn),1.145-.24*breath,pace)
 var bank=lerpf(.046,.015,pace)*sin(turn+.2)
 var chest=Basis.from_euler(Vector3(-lean,.037*(1.-pace)*sin(turn),bank))
 var gaze=Basis.from_euler(Vector3(-.035+pace*(.094*breath-.118),.026*sin(turn),-.37*bank))
 var lens=Portrait.mount(m.profile)+Vector3(0.,Portrait.EYE_Y,-.142)*Portrait.proportions(m.profile)
 var bob=lerpf(.018*sin(turn*2.),.035*(2.*breath-1.),pace)
 var freeboard=.23+bob
 if crawl>.0001:
  # Roll toward the pulling side. Take the breath beside the raised
  # elbow, then look back down before that hand enters the water.
  var roll=.49*cos(turn-.70*TAU)
  var inhale=smoothstep(.41,.625,phase)*(1.-smoothstep(.715,.93,phase))
  lean=lerpf(lean,1.405-.096*inhale,crawl)
  chest=Basis(X,-lean)*Basis(Y,-roll)
  gaze=gaze.slerp(Basis.from_euler(Vector3(-.86+.67*inhale,-1.01*inhale,.18*roll)),crawl)
  freeboard=lerpf(freeboard,-.031+.157*inhale+.012*cos(2.*turn),crawl)
 var neck=Vector3(0.,(SURFACE+freeboard+heave-m.root.global_position.y)/scale0-(gaze*lens).y,-.042-.245*pace)
 var old_head=m.head.transform
 # Blend around the neck, avoiding an arc through the surface at entry.
 var anchor=m.body.transform*m.head.position
 m.body.basis=m.body.basis.slerp(chest,w)
 m.body.position=anchor.lerp(neck,w)-m.body.basis*m.head.position
 m.head.basis=m.head.basis.slerp(chest.inverse()*gaze,w)
 # Walking resets every limb except the gaze. The pose cache restores
 # this exact head transform on the next frame, including at a landing.
 if m.has("nuance"):m.nuance.rest.append([m.head,old_head,m.head.transform])
 var sweep=_path(phase)
 for i in 2:
  _arm(g,m,i,w,sweep,turn)
  _kick(m,i,w,turn)
 # A wet plait trails behind the raised neck rather than going through
 # the upper back. Use the motion cache so land and vehicle poses recover.
 if m.has("nuance") and m.get("hair_motion")!=null:
  for hair in [m.hair_motion,m.get("second_plait")]:
   if not hair:continue
   var rest=hair.transform
   var trailing=hair.name=="Waves"
   var lag=.038*sin(turn-.08) if not trailing else .012*sin(turn)
   var pull=lean*(.52 if trailing else (.89 if m.get("second_plait") else .971))+lag
   var target=Basis.from_euler(Vector3(-pull,0.,.052*sin(turn)))
   hair.basis=hair.basis.slerp(target,w)
   if trailing:
    hair.set_blend_shape_value(0,lerpf(hair.get_blend_shape_value(0),-.94*pace,w))
   m.nuance.rest.append([hair,rest,hair.transform])
 m.grounded=[null,null]
 m.heels=false
 g.finish_clothes(m)
