extends SceneTree
# Exercise Kuttu's rig on a steady 12% slope. Use real translation, then
# pivot on the spot, so the stance checks see both kinds of foot contact.
class Hill extends "res://living.gd":
 var day=1
 var mins=720.
 func surface_height(_x,z):return -.12*z

var failed=0
func check(ok,label):
 if not ok:
  failed+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func run():
 var g=Hill.new()
 root.add_child(g)
 g.dog_home=Vector3.ZERO
 g.village_dog.make(g)
 var dog=g.village_dog.rig
 var face=dog.head.mesh
 dog.age(0.)
 check(face!=dog.head.mesh,"Kuttu has his own face markings")
 face=dog.head.mesh
 var dt=1./60.
 for size in [.44,1.]:
  dog.age((size-.44)/.56)
  dog.root.scale=Vector3.ONE*size
  for pivot in [false,true]:
   var planted=0
   var slip=0.
   var height_error=0.
   var widest=0.
   for i in 240:
    if pivot:dog.root.rotation.y+=dt*2.8
    else:dog.root.position.z-=dt*size
    dog.root.position.y=g.surface_height(0.,dog.root.position.z)
    dog.pose(g,dt,i*dt,0. if pivot else 1.,"walk",.37,0.,false)
    if i<60:continue
    for leg in dog.legs:
     widest=maxf(widest,leg.upper.basis.x.length())
     if not leg.has("plant"):continue
     var pad=leg.paw.global_position
     var floor_y=g.surface_height(pad.x,pad.z)
     if pad.y-floor_y>.0311*size:continue
     planted+=1
     height_error=maxf(height_error,absf(pad.y-.031*size-floor_y))
     slip=maxf(slip,Vector2(pad.x-leg.plant.x,pad.z-leg.plant.z).length())
   print("Scale ",size," pivot ",pivot," stance samples ",planted," slip ",slip)
   check(planted>330 and slip<.001 and height_error<.001,"planted pads remain grounded")
   check(widest>1.06,"loaded muscles flex")
   for i in 60:dog.pose(g,dt,i*dt,0.,"sit",0.,0.,false)
   check(dog.legs[0].paw.position.x<-.13 and dog.legs[1].paw.position.x>.13,"seated paws clear both flanks")
   dog.root.rotation.y=0.
   for i in 60:dog.pose(g,dt,i*dt,0.,"stand",0.,0.,false)
 var eye=dog.eyes[0]
 var neutral=eye.rotation.y
 for i in 4:dog.pose(g,dt,i*dt,0.,"stand",.67,0.,false)
 check(eye.rotation.y-neutral>.15,"gaze leads head turn")
 dog.pose(g,dt,2.1,0.,"stand",.67,0.,false)
 check(eye.scale.y<.1 and dog.head.mesh==face,"blink preserves the facial mesh")
 print("Canine motion failures ",failed)
 quit(int(failed>0))
