extends SceneTree
# godot --headless --script res://dog_checks.gd
class Trial extends "res://living.gd":
 var hero
 var actor=CharacterBody3D.new()
 var mode="foot"
 var mins=700.
 var board={}
 var tea=false
 var day=1
 var flags={}
 var cam=Camera3D.new()
 var sight=preload("res://sightline.gd").new()
 func surface_height(_x,_z):return 0.

var g
var dog
var rig
var bad=0
var passed=0
const DT=1./60.
func check(ok,label):
 if ok:passed+=1
 else:
  bad+=1
  printerr("FAIL: ",label)

func _init():call_deferred("go")

func step(invited=false,fed=false):
 dog.tick(g,DT,g.actor.position,true,invited,fed)

func visit(d,feed,height):
 g.hero.root.scale=Vector3.ONE*height/178.
 g.hero.profile.height=height
 g.actor.position=g.yard_dog.position+Vector3(d,0,0)
 g.hero.root.position=g.actor.position
 g.hero.root.rotation.y=-1.57
 g.yard_dog.rotation.y=1.57
 g.canine.velocity=Vector3(0,0,3.4)
 check(dog.available(g),"within reach")
 dog.begin(g,feed)
 var anchor=g.yard_dog.position
 var error=0.
 var drift=0.
 var saw_food=false
 var above_ground=true
 var shift=0.
 var previous=Vector3.ZERO
 for i in 200:
  step(true,feed)
  g.pose(g.hero,DT,0.)
  dog.animate(g,DT)
  g.cam.position=anchor+Vector3(0,1.2,4.)
  g.cam.look_at(anchor+Vector3.UP*.8)
  if dog.petting:dog.camera(g)
  if i>56 and i<139:
   var hand=g.hero.hands[1].to_global(Vector3(0,-.052,0))
   error=maxf(error,hand.distance_to(dog.touch()))
   if previous!=Vector3.ZERO:shift+=hand.distance_to(previous)
   previous=hand
   saw_food=saw_food or rig.meal.visible
  drift=maxf(drift,anchor.distance_to(g.yard_dog.position))
  for joint in rig.tail:
   if joint.global_position.y<.012:above_ground=false
  if i==90:
   check(rig.sit>.97 and g.hero.root.visible,"sitting next to player")
   check((-g.cam.basis.z).dot((rig.head.global_position-g.cam.position).normalized())>.89,"camera includes dog")
 check(drift<.003,"no skating during pet or feed "+str(drift))
 check(above_ground,"tail clears ground through full stroke")
 check(error<.01,"palm contact "+str([error,d,height,feed]))
 if not feed:check(shift>.23,"hand moves across the crown")
 check(saw_food==feed and not rig.meal.visible,"fish only during feeding")
 check(not dog.petting,"action released")

func go():
 g=Trial.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.add_child(g.cam)
 g.sight.query.shape=g.sight.ball
 g.sight.ball.radius=.156
 g.add_child(g.sight.shield)
 var floor_body=StaticBody3D.new()
 var collision=CollisionShape3D.new()
 collision.shape=BoxShape3D.new()
 collision.shape.size=Vector3(110.,.2,110.)
 collision.position.y=-.10
 floor_body.add_child(collision)
 g.add_child(floor_body)
 g.rng.seed=1984
 # The route planner has its own RNG. Keep the dog on the same route
 # for each run so the activity and contact checks start in the same pose.
 g.wander_rng.seed=1984
 g.grade()
 g.hero=g.person(Vector3.ZERO,g.ivory,g.teal)
 dog=g.village_dog
 dog.make(g)
 rig=dog.rig
 g.actor.position=Vector3(9.,0,2.)
 await physics_frame
 await physics_frame
 var states={}
 var peak=0.
 var lowest=1.
 var lowest_tail=1.
 var widest=0.
 var joints=true
 for i in 2080:
  step()
  states[dog.state]=true
  peak=maxf(peak,rig.run)
  if g.canine.is_on_floor():
   for r in rig.legs:lowest=minf(lowest,r.paw.global_position.y-.031)
   for s in rig.tail:lowest_tail=minf(lowest_tail,s.global_position.y)
  widest=maxf(widest,-rig.jaw.rotation.x)
  if rig.tail[0].get_parent()!=rig.spine:joints=false
  for j in range(1,rig.tail.size()):
   if rig.tail[j].global_position.distance_to(rig.tail[j-1].to_global(Vector3.BACK*.063))>.0001:joints=false
 for activity in ["walk","run","sniff","sit","bark","lie","sleep"]:
  check(states.has(activity),activity+" occurs naturally")
 check(g.canine.is_on_floor() and absf(lowest)<.01,"grounded paws")
 check(joints and lowest_tail>.01,"tail chain attached above ground "+str(lowest_tail))
 check(peak>.93,"running gait")
 check(widest>.35 and dog.voice.stream.data.size()>10000,"bark opens jaw with sound")
 g.mins=1330.
 for i in 145:step()
 check(rig.down>.99 and rig.sleep>.99 and rig.eyes[0].scale.y<.1 and rig.head.global_position.y<.18,"sleeps at night")
 g.mins=780.
 for d in [.53,.79,1.1,1.42]:
  for feed in [true,false]:visit(d,feed,178.)
 visit(1.16,false,137.)
 dog.begin(g,false)
 g.actor.position+=Vector3.RIGHT*3.
 var before=g.yard_dog.position
 for i in 80:step(false,true)
 check(not dog.petting and g.yard_dog.position.x>before.x+.3,"walk away and fed dog follows")
 check(not dog.available(g),"out of reach")
 for i in 340:step(false,true)
 var close=g.yard_dog.position
 for i in 128:step(false,true)
 check(g.actor.position.distance_to(close)<1.31 and close.distance_to(g.yard_dog.position)<.002 and dog.state=="sit","companion settles beside player")
 dog.begin(g,false)
 for i in 18:step(true,true)
 g.actor.position+=Vector3.FORWARD*.31
 step(true,true)
 check(not dog.petting,"moving interrupts the stroke with time left on the love timer")
 g.actor.position=g.yard_dog.position+Vector3.RIGHT*.94
 var wall=StaticBody3D.new()
 var box=CollisionShape3D.new()
 box.shape=BoxShape3D.new()
 box.shape.size=Vector3(.14,2.,2.)
 wall.add_child(box)
 wall.position=g.yard_dog.position+Vector3(.47,1.,0.)
 g.add_child(wall)
 await physics_frame
 check(not dog.available(g),"no petting through walls")
 wall.position=g.yard_dog.position+Vector3(.47,1.,.85)
 box.shape.size=Vector3(2.,2.,.14)
 await physics_frame
 check(dog.available(g),"clear path to the dog")
 dog.begin(g,false)
 dog.elapsed=1.35
 g.cam.position=g.actor.position+Vector3(0,1,3.)
 dog.camera(g)
 check(g.cam.position.z<g.yard_dog.position.z-.44,"camera uses the unobstructed side")
 dog.finish()
 g.nervous=1.5
 g.dog_target=g.yard_dog.position+Vector3.FORWARD*4.
 step()
 check(dog.state=="run","responds to approaching traffic")

 dog.voice.stop()
 await create_timer(.125).timeout
 print("Village dog: ",passed," passed, ",bad," failed")
 quit(1 if bad else 0)
