extends SceneTree

class Yard extends "res://living.gd":
 var day=1
 var mins=720.
 var flags={}
 var raining=true
 var weather_amount=.94
 var cam=Camera3D.new()
 func surface_height(_x,_z):return 0.

var errors=0
const DT=1./60.
func check(ok,label):
 if not ok:
  printerr("FAIL ",label)
  errors+=1

func _initialize():run.call_deferred()

func run():
 var g=Yard.new()
 root.add_child(g)
 g.add_child(g.cam)
 var ground=StaticBody3D.new()
 var floor_shape=CollisionShape3D.new()
 floor_shape.shape=BoxShape3D.new()
 floor_shape.shape.size=Vector3(100.,.2,100.)
 floor_shape.position.y=-.1
 ground.add_child(floor_shape)
 g.add_child(ground)
 var dog=g.village_dog
 dog.make(g)
 var r=dog.rig
 var shake=r.shake
 var aim=dog.daily.den+Vector3.UP*.5
 g.cam.position=aim+Vector3(2.,.3,-.5)
 g.cam.look_at(aim)
 await physics_frame
 await physics_frame
 var peak=0.
 var roll=0.
 var slip=0.
 var feet=[]
 var count=0
 var shaking=false
 for i in 570:
  dog.tick(g,DT,Vector3(7,0,4),true,false,false)
  if dog.state=="shake" and not shaking:
   count+=1
   check(dog.daily.at_home,"shake after reaching shelter")
  shaking=dog.state=="shake"
  if not shaking or shake.elapsed<.42:continue
  roll=maxf(roll,absf(r.head.rotation.z))
  if shake.spray:peak=maxi(peak,shake.spray.multimesh.visible_instance_count)
  if not feet:
   for leg in r.legs:feet.append(leg.paw.global_position)
  for j in 4:slip=maxf(slip,feet[j].distance_to(r.legs[j].paw.global_position))
 check(count==1 and r.down>.95,"one shake, then rest")
 check(roll>.7 and slip<.003,"vigorous movement with stable pads")
 check(peak>=15 and not shake.spray.visible,"brief local spray")
 print("Shelter shakes ",count," visible drops ",peak," pad slip ",slip)
 r.root.position=g.dog_home
 g.cam.position=Vector3(32,0,0)
 for i in 90:r.pose(g,DT,i*DT,0.,"stand",0.,0.,false)
 g.raining=false
 g.weather_amount=0.
 for i in 60:r.pose(g,DT,i*DT,0.,"stand",0.,0.,false)
 check(shake.elapsed>.95 and shake.spray and not shake.spray.visible,"clearing rain, no distant spray")
 r.pose(g,DT,1.,0.,"feed",0.,0.,false)
 check(not shake.busy(),"handoff interrupts the shake")
 print("Canine shake failures ",errors)
 quit(int(errors>0))
