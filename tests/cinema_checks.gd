extends SceneTree
const Cinema=preload("res://cinema.gd")
var errors=0
var checks=0
func verify(ok,label):
 checks+=1
 if ok:print("PASS ",label)
 else:
  errors+=1
  print("FAIL ",label)
func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.muted=true
 g.arrival.active=false
 g.mode="foot"
 g.actor.position=Vector3(-2.6,.05,13.)
 g.pos=g.actor.position
 g.cam.position=g.actor.position+Vector3(0,2.1,4.)
 g.cam.look_at(g.actor.position+Vector3.UP*1.13)
 var c=g.cinema
 var old=g.cam.global_transform
 var fov=g.cam.fov
 var freeze=g.jeep.freeze
 var now=g.mins
 verify(not c.active and not c.layer.visible,"Ordinary play disables the complete optical layer")
 verify(Cinema.distance_for(58.,30.,4.)>7.,"Longer lens preserves approximate subject framing with a dolly")
 verify(Cinema.distance_for(30.,58.,12.)<7.,"Wider lens moves closer without changing subject scale excessively")
 verify(is_equal_approx(Cinema.direction(1.,.6).length(),1.),"Orbit direction has unit length")
 g.frozen=true
 verify(not c.begin(g),"Pause modal blocks director entry")
 g.frozen=false
 g.mode="jeep"
 verify(not c.begin(g),"Driving cannot interrupt into the director")
 g.mode="foot"
 verify(c.begin(g),"Dry on-foot camera activates director")
 verify(c.active and c.layer.visible and g.jeep.freeze,"Director freezes the parked rigid body and enables presentation")
 g.atmosphere.set_compact(false)
 c.present(g,true,true,true)
 verify(c.grade.visible and c.top.visible and c.bottom.visible,"Full mode includes grade and framing matte")
 verify(c.top.size.y>0.,"Scope frame is aspect-aware")
 g.atmosphere.set_compact(true)
 c.present(g,true,true,true)
 verify(not c.grade.visible and c.top.visible,"Compact mode has no screen-copy grade")
 c.present(g,true,false,true)
 verify(not c.top.visible and not c.bottom.visible,"Matte can be independently disabled")
 g.atmosphere.set_compact(false)
 var i=c.lens
 c.change_lens()
 verify(c.lens!=(i) and c.radius>=1.7 and c.radius<=15.,"Lens switch keeps bounded orbit distance")
 for n in 24:c.frame(g,1./24.)
 verify(g.cam.global_position.is_finite() and g.cam.fov>=29.99 and g.cam.fov<=61.01,"Orbit camera and eased lens remain finite")
 var angle=c.yaw
 c.auto_pan=true
 c.tick(g,1./60.)
 verify(c.yaw>angle,"Automatic pan rotates the camera through time")
 c.auto_pan=false
 verify(g.mins==now,"Director ticks do not advance village clock")
 c.finish(g)
 verify(not c.active and not c.layer.visible and g.cam.global_transform.is_equal_approx(old) and is_equal_approx(g.cam.fov,fov),"Exit restores previous pose, lens and optics")
 verify(g.jeep.freeze==freeze,"Exit restores parked vehicle physics state")
 verify(c.begin(g),"Re-enter director after restoration")
 c.finish(g)
 print("Cinema checks ",checks,", failures ",errors)
 quit(1 if errors else 0)
