extends RefCounted
# Only the on-foot controller earns exertion. Distance from a ride, jump,
# respawn or blocked movement must never trigger a recovery pose.
const Pose=preload("res://social_pose.gd")
var effort=0.
var elapsed=-1.
var duration=0.

func reset():
 effort=0.
 elapsed=-1.

func travel(dt,fast,pace,energy):
 if fast and pace>2.7:
  elapsed=-1.
  effort=minf(6.,effort+dt)
 elif pace>.12:
  # Allow for deceleration, but walking back cools the runner down.
  elapsed=-1.
  effort=maxf(0.,effort-dt*3.)
 elif elapsed>=0.:
  elapsed+=dt
  if elapsed>=duration:reset()
 elif effort>0.:
  if effort>=2.5 and energy<=86.:
   duration=2.85+1.15*(1.-energy/86.)
   elapsed=0.
  effort=0.

func amount(g,m,available):
 if elapsed<0. and effort<=0.:return 0.
 if not available or g.mode!="foot" or g.raining or g.swimming.wet or g.swimming.air>0. or g.swimming.blend>.01 or g.oars_and_pedals.pushing or g.switches.homes.motion or g.events.motion.action or g.chaya.active or g.groves.holding or g.umbrellas.requested or g.flags.has("bundle") or g.glance.weight>0. or g.fauna.handling or g.catches.busy() or g.sand.busy() or g.school.playing or g.dialogue!="" or not Pose.available(m):
  reset()
  return 0.
 if elapsed<0.:return 0.
 return smoothstep(.04,.64,elapsed)*(1.-smoothstep(duration-.78,duration,elapsed))

func brace(g,m,w):
 var s=m.nuance
 # Two breaths with a slightly slower rise to standing. Let
 # the waistband follow the shirt. The knees still drive the lower cloth.
 var inhale=sin((elapsed-.64)*TAU/1.13)
 var tilt=(-.94+.084*inhale)*w
 Pose._lean(m,s,Vector3(tilt,0.,0.))
 Pose._tip(s,m.hips,Vector3(-tilt*.10,0.,0.))
 Pose._tip(s,m.head,Vector3((.18+.105*inhale)*w,0.,0.))
 var local=m.body.transform.affine_inverse()
 for i in 2:
  var side=2.*i-1.
  var knee=m.legs[i].transform*m.knees[i].position
  var thigh=m.legs[i].position.lerp(knee,.47)
  var wrist=thigh+local.basis*Vector3(side*.028,.012,-(.155 if m.has_wrap else .122))
  var along=local.basis*Vector3(-side*.075,-1.,.065)
  var palm=local.basis*Vector3(-side*.21,0.,1.)
  Pose._hand(g,m,s,i,wrist,along,palm,w,.17)
