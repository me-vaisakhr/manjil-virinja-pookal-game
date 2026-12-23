extends SceneTree
const Reaction=preload("res://pedestrian_response.gd")

class Trial extends "res://cast.gd":
 var actor=Node3D.new()
 var hero
 var mode="foot"
 var board={}
 var presence={"rows":[]}
 func surface_height(_x,_z):return 0.

var errors=0
var g
var response=Reaction.new()
func _initialize():run.call_deferred()
func check(ok,msg):
 if not ok:
  errors+=1
  if errors<=10:printerr("FAIL ",msg)

func walk(m,dt):
 response.clear_pose()
 g.pose(m,dt,0.)
 g.finish_clothes(m)

func impact(m,speed,hz):
 var dt=1./hz
 var pos=m.root.global_position
 var direction=Vector3(.853,0.,-.43).normalized()
 check(response.hit(g,m.root,direction*speed,speed),"register collision")
 check(not response.hit(g,m.root,direction*speed,speed),"no duplicate contact")
 var minimum=INF
 var ankle=INF
 var hand=INF
 var waist=INF
 var peak=0.
 var moved=0.
 var prev=m.head.global_position
 var span=0.
 var high=0.
 for i in 16*hz:
  walk(m,dt)
  var clean=m.body.transform
  var clean_knee=m.knees[0].transform
  response.tick(g,dt)
  if not response.active(m.root):break
  span+=dt
  minimum=minf(minimum,m.head.global_position.y)
  waist=minf(waist,m.hips.global_position.y)
  high=maxf(high,m.head.global_position.y)
  for j in 2:
   ankle=minf(ankle,m.feet[j].global_position.y)
   hand=minf(hand,m.hands[j].global_position.y)
  var delta=m.root.global_position-pos
  if speed<Reaction.FALL:check(delta.length()<.001,"light taps should leave feet in place")
  else:
   var along=delta.dot(direction)
   check(along>=moved-.001 and along<=moved+speed*1.02*dt+.001,"bounded travel")
   check(delta.cross(direction).length()<.001,"no lateral skating")
   moved=along
  peak=maxf(peak,prev.distance_to(m.head.global_position)*hz)
  prev=m.head.global_position
  response.clear_pose()
  check(m.body.transform==clean and m.knees[0].transform==clean_knee,"pose accumulated")
 print(speed," m/s at ",hz," Hz for ",span,"s, lowest head ",minimum," hip ",waist," hand ",hand," ankle ",ankle," peak speed ",peak," highest head ",high)
 check(ankle>.025 and waist>.105 and hand>.02,"rig penetrates ground")
 check((minimum<.52 and minimum>.12) if speed>=Reaction.FALL else minimum>.90,"appropriate fall severity")
 check(not response.active(m.root) and not m.root.has_meta("road_injury"),"resume")
 if speed>=Reaction.FALL:check(moved>1.,"no planted feet during a hard fall")
 m.root.global_position=pos
 return moved

func crossing(m,hz,mass=1.,wall=false):
 var pos=m.root.global_position
 var motion=Vector3.RIGHT*7.9+Vector3.BACK*2.5
 check(response.hit(g,m.root,motion,7.9,Vector3.LEFT,mass),"crossing")
 var nearest=INF
 var start=0.
 var dt=1./hz
 var head=0.
 for i in 3*hz:
  response.tick(g,dt)
  var at=m.root.global_position-pos
  if i==0:start=at.length()/dt
  head=maxf(head,m.head.global_position.x-pos.x)
  var t=minf(7.34/8.,dt*(i+1.))
  nearest=minf(nearest,at.x-(7.34*t-4.*t*t))
 var end=m.root.global_position-pos
 print("Crossing ",hz,"Hz mass ",mass," displacement ",end," speed ",start," min bumper gap ",nearest," head reach ",head)
 check(absf(start-7.9*1.08*mass/(mass+.07))<.01,"transmitted speed")
 if wall:check(head<=2.6 and end.x<1.6,"wall arrests fall")
 else:
  check(nearest>0.,"stays clear of front bumper")
  check(end.z>0. and end.z<end.x*.19,"glancing impacts follow face with tangential drag")
 response.tick(g,20.)
 response.clear_pose()
 m.root.global_position=pos
 return end.x

func run():
 g=Trial.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.hero=g.person(Vector3.ZERO,Color.WHITE,Color.WHITE)
 g.hero.avatar=true
 var crew=preload("res://beat_cast.gd").new()
 crew.build(g)
 var m=crew.porter
 m.root.show()
 m.root.position=Vector3(0.,0.,-1.)
 m.root.rotation.y=1.65
 walk(m,.03)
 var loc=m.root.position
 check(response.startle(g,m.root,loc+Vector3.FORWARD),"witness")
 var angle=0.
 var anchor=m.feet[1].global_position
 for i in 62:
  response.tick(g,1./30.)
  angle=maxf(angle,absf(m.head.rotation.y))
  check(m.feet[1].global_position.distance_to(anchor)<.0001,"witness foot slide")
  check(not response.active(m.root) and m.root.position==loc,"near miss must not pin pedestrian")
 check(angle>.2 and response.reactions.is_empty(),"witness looked and resumed")
 check(not response.hit(g,m.root,Vector3.ZERO,0.),"stationary")
 var rests=[]
 for hz in [15,30,60]:
  impact(m,2.,hz)
  var slow=impact(m,4.,hz)
  var fast=impact(m,13.,hz)
  var stop=crossing(m,hz)
  check(slow<stop and stop<fast,"energy changes distance")
  rests.append(stop)
 check(absf(rests[0]-rests[2])<.001,"frame independent travel")
 check(crossing(m,60,5.)>rests[2],"vehicle mass changes impulse")
 var wall=StaticBody3D.new()
 var solid=CollisionShape3D.new()
 solid.shape=BoxShape3D.new()
 solid.shape.size=Vector3(.24,2.,4.)
 wall.add_child(solid)
 g.add_child(wall)
 wall.position=loc+Vector3(2.72,1.,0.)
 await physics_frame
 crossing(m,60,1.,true)
 wall.free()
 m.root.rotation.y=-1.2
 for hz in [15,30,60]:
  impact(m,4.,hz)
  impact(m,13.,hz)
 m.root.rotation.y=1.65
 g.cast.erase(m)
 g.presence.rows=[{"model":m,"root":m.root}]
 response.hit(g,m.root,Vector3.BACK,14.)
 check(not response.can_help(m.root) and not response.help(g,m.root),"no help while moving")
 for i in 60:response.tick(g,1./30.)
 check(response.can_help(m.root),"can help at rest")
 check(response.active(m.root),"streamed hit")
 g.actor.global_position=m.root.global_position+Vector3(.82,0.,.54)
 g.hero.root.global_position=g.actor.global_position
 check(response.help(g,m.root) and not response.help(g,m.root),"help once")
 check(response.active(g.actor) and response.helper(),"helper")
 var low=INF
 var grip=INF
 var prior=g.hero.fore[1].transform
 for i in 50:
  response.tick(g,1./30.)
  low=minf(low,g.hero.head.global_position.y)
  if response.helper():
   var target=response.reactions[g.hero.root.get_instance_id()].contact
   grip=minf(grip,g.hero.hands[1].global_position.distance_to(target.global_position))
 print("Aid nearest grip ",grip," m")
 check(grip<.22 and g.hero.fore[1].transform==prior,"reach and release patient")
 check(low<.98 and not response.active(g.actor) and response.active(m.root),"helper crouches first")
 for i in 36:response.tick(g,1./30.)
 check(not response.active(m.root),"assisted victim recovers")
 m.root.position=loc
 var prop=Node3D.new()
 m.root.add_child(prop)
 m.work_props=[prop]
 response.hit(g,m.root,Vector3.RIGHT,2.4)
 var route=m.root.position+Vector3(.075,0.,-.05)
 for i in 30:
  m.root.position=route
  response.tick(g,1./30.)
  check(not prop.visible and m.root.position==loc,"injury owns pose")
 for i in 15:
  m.root.position=route
  response.tick(g,1./30.)
 check(prop.visible and m.root.position==route and response.reactions.is_empty(),"resume after schedule skips ahead")
 check(response.hit(g,g.actor,Vector3.RIGHT,7.) and response.active(g.hero.root),"player alias")
 var from=g.actor.position
 response.tick(g,.34)
 check(g.actor.position.x>from.x+1. and g.actor.position==g.hero.root.position,"avatar and collider move together")
 g.mode="drive"
 response.tick(g,.1)
 check(not response.active(g.actor),"change of mode")
 response.hit(g,m.root,Vector3.BACK,6.)
 response.tick(g,.1)
 m.root.free()
 response.tick(g,.1)
 check(response.reactions.is_empty(),"streamed out character recovered")
 print("Pedestrian reaction errors ",errors)
 quit(int(errors>0))
