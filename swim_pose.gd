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

# The local -Y axis runs from shoulder to elbow, elbow to wrist, and
# wrist to fingertips. The palm normal is +X on the left and -X on the right.
func _along(delta:Vector3,x_hint:Vector3)->Basis:
 var y=-delta.normalized()
 var z=x_hint.cross(y).normalized()
 if z.length_squared()<.5:z=F.cross(y).normalized()
 return Basis(y.cross(z),y,z)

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
 var palm=Y*s+Vector3(.11*sin(turn),0.,s*bank)
 var upper=_along(elbow,X+Y*s*.58)
 var lower=_along(target-elbow,palm)
 var fingers=(target-elbow).normalized().lerp(F,.26+.49*recover*pace)
 var hand=_along(fingers,palm)
 var arm=m.arms[i]
 arm.basis=arm.basis.slerp(m.body.basis.inverse()*upper,w)
 m.fore[i].basis=m.fore[i].basis.slerp(upper.inverse()*lower,w)
 m.hands[i].basis=m.hands[i].basis.slerp(lower.inverse()*hand,w)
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
 m.legs[i].basis=m.legs[i].basis.slerp(thigh,w)
 m.knees[i].basis=m.knees[i].basis.slerp(shin,w)
 m.feet[i].basis=m.feet[i].basis.slerp(ankle,w)

func pose(g,dt:float,blend:float,model=null,water_speed=-1.,heave=0.):
 var m=g.hero if model==null else model
 splash=false
 if blend<=.0001:
  phase=0.
  pace=0.
  return
 var scale0=m.root.global_basis.get_scale().y
 var speed=clampf((absf(g.speed) if water_speed<0. else water_speed)/1.46,0.,1.)
 pace=lerpf(pace,smoothstep(.025,.74,speed),1.-exp(-dt*5.2))
 var old=phase
 phase=fposmod(phase+dt*(.54+.31*speed)/sqrt(scale0),1.)
 splash=old<.303 and phase>=.303 and pace>.35 and blend>.55
 var w=clampf(blend,0.,1.)
 var turn=TAU*phase
 var breath=.5-.5*cos(turn)
 var lean=lerpf(.16+.034*sin(turn),1.145-.24*breath,pace)
 var bank=lerpf(.046,.015,pace)*sin(turn+.2)
 var chest=Basis.from_euler(Vector3(-lean,.037*(1.-pace)*sin(turn),bank))
 var gaze=Basis.from_euler(Vector3(-.035+pace*(.094*breath-.118),.026*sin(turn),-.37*bank))
 var lens=Vector3(0.,Portrait.EYE_Y,-.142)*Portrait.proportions(m.profile)
 var bob=lerpf(.018*sin(turn*2.),.035*(2.*breath-1.),pace)
 var neck=Vector3(0.,(SURFACE+.23+bob+heave-m.root.global_position.y)/scale0-(gaze*lens).y,-.042-.245*pace)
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
