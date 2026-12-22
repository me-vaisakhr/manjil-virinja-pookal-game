extends RefCounted
# The interaction owns the temporary props until contact. Walking away,
# loading a save or changing programmes releases them without a reward.
const Poses=preload("res://celebrants.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
var action={}
var leaf

func stop():
 if action and action.kind=="drink" and is_instance_valid(action.subject.cup):
  action.subject.cup.transform=Transform3D(Basis.IDENTITY,action.subject.CUP)
 if leaf:leaf.hide()
 action={}

func begin(g,kind,target,label,subject=null):
 var start=g.actor.position
 var delta=target-start
 var yaw=g.hero.root.rotation.y
 var angle=atan2(-delta.x,-delta.z) if delta.length_squared()>.015 else yaw
 action={"kind":kind,"label":label,"origin":start,"subject":subject,"target":target,
  "turn":yaw,"angle":angle,"elapsed":0.,"done":false}
 if kind=="serve" and not leaf:
  leaf=g.households.home._piece(g,{},"Leaf",0)
  leaf.hide()

func clap(g,elapsed):
 if elapsed<0. or elapsed>.42:return
 var weight=1.-smoothstep(.29,.42,elapsed)
 var spread=.176*smoothstep(.045,.29,elapsed)
 for i in 2:
  var at=Vector3((2*i-1)*(.029+spread),1.16,-.363)
  Poses._wrist(g,g.hero,i,at,Basis(X,PI-.19),weight)

func tick(g,dt):
 var a=action
 if g.actor.position.distance_squared_to(a.origin)>.085:
  stop()
  return {}
 a.elapsed+=dt
 var duration=2.66 if a.kind=="drink" else 2.05
 var t=clampf(a.elapsed/duration,0.,1.)
 var m=g.hero
 m.root.rotation.y=lerp_angle(a.turn,a.angle,smoothstep(0.,.23,t))
 var weight=smoothstep(.06,.46,t)*(1.-smoothstep(.62,1.,t))
 match a.kind:
  "greet":
   Poses._stand(g,m,Vector3(-.18*weight,0.,0.),weight)
   for i in 2:
    Poses._wrist(g,m,i,Vector3((2*i-1)*.029,1.186,-.36),Basis(X,PI-.19),weight)
   m.head.rotation.x=-.21*weight
  "drink":
   var lift=smoothstep(.26,.48,t)*(1.-smoothstep(.64,.86,t))
   var reach=smoothstep(.03,.26,t)*(1.-smoothstep(.86,1.,t))
   Poses._stand(g,m,Vector3(-.4*(reach-lift),0.,0.),weight)
   m.head.rotation.x=.18*lift
   var cup=a.subject.cup
   var near=m.head.to_global(Vector3(.025,.044,-.219))
   var basis=m.root.global_basis.orthonormalized()*Basis(X,.82*lift)
   cup.global_transform=Transform3D(basis,a.target.lerp(near-basis*U*.104,lift))
   g.grasp(m,1,cup.global_position+basis*Vector3(.051,.062,0.),reach)
  "flowers","serve":
   _kneel(g,m,a,t,weight)
 g.finish_clothes(m)
 if t>=1.:
  stop()
 elif not a.done and t>=.54:
  a.done=true
  if leaf:leaf.hide()
  return a
 return {}

func _kneel(g,m,a,t,weight):
 var axis=m.root.global_basis.orthonormalized()
 var f=-axis.z
 m.body.rotation=Vector3(-weight*1.18,0.,.05*weight)
 m.body.position=U*(.78-.374*weight)+Vector3.BACK*.106*weight-m.body.basis*m.hips.position
 m.head.rotation.x=.28*weight
 for i in 2:
  var s=2.*i-1.
  g.plant(m,i,m.root.to_global(Vector3(.142*s,.078,-.081*s)),f+axis.x*.09*s)
 var ground=m.root.global_position+f*.67
 if a.kind=="flowers":
  var sweep=sin((t-.54)*10.)*.167
  g.grasp(m,1,ground+axis.x*sweep+U*.079,weight)
  g.grasp(m,0,m.root.global_position-axis.x*.174+U*.455+f*.33,weight)
 elif not a.done:
  var centre=(m.root.global_position+U*.984+f*.32).lerp(a.target+U*.018,weight)
  leaf.visible=t>.12
  leaf.global_transform=Transform3D(axis,centre-f*.537)
  for i in 2:g.grasp(m,i,centre+axis.x*(2.*i-1.)*.19+U*.039,smoothstep(.02,.15,t))
 else:
  for i in 2:g.grasp(m,i,ground+axis.x*(2.*i-1.)*.19+U*.098,weight)
