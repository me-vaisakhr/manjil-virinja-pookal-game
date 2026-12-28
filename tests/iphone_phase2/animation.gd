# Run the packed iPhone test with and without --lab-animation.
extends SceneTree
class Field extends Node3D:
 var wildlife=preload("res://wildlife.gd").new()
 var cam=Camera3D.new()
 var egret_flock=[]
 var mirrors={"enabled":false}
 var mins=940.
 func surface_height(_x,_z):return 0.

var errors=0
var checks=0
func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()
func run():
 root.size=Vector2i(725,331)
 var active=OS.get_cmdline_user_args().has("--lab-animation")
 var lod=load("res://animal_bird_lod.gd").new()
 var g=Field.new()
 root.add_child(g)
 g.add_child(g.cam)
 var village=g.wildlife.village
 village.setup(g)
 check(lod.lab_animation==active and village.plumes.lab_defer_gaze==active,"Both stages follow the experiment flag")
 for other in village.flock:other.body.hide()
 var bird=village.flock[0]
 bird.body.show()
 bird.body.position=Vector3(0,0,-15)
 g.wildlife._pond(g,Vector3(1,0,-15),0.,0)
 var heron=g.egret_flock[0]
 var plumes=village.plumes
 var pond=g.wildlife.pond
 g.cam.far=24.
 g.cam.position=Vector3(70,0,0)
 plumes.pose(bird,1.,.2,0.)
 pond.pose(heron,.3,0.,.4)
 lod.update(g,360.)
 check(lod.lab_skipped==(2 if active else 0),"Side planes exclude offscreen birds")
 check(bird.has("a9_bird")!=active and heron.has("a9_bird")!=active,"No unnecessary proxy builds")
 check(bird.gaze.get_bone_pose(1).is_equal_approx(Transform3D.IDENTITY)==active,"Hold the offscreen gaze skeleton")
 check(bird.body.visible and heron.body.visible,"Visibility still belongs to simulation")
 g.cam.position=Vector3.ZERO
 lod.update(g,360.)
 check(lod.lab_gazes==1 and lod.far_count==2,"Both rigs visible at a distance")
 var prev=bird.gaze.get_bone_pose(1)
 var skull=heron.a9_bird.rig.get_bone_pose(5)
 check(not prev.is_equal_approx(Transform3D.IDENTITY),"Gaze applied after camera cut")
 check(skull.is_equal_approx(heron.head.transform),"Feeding animation current")
 g.cam.position.z=20.
 plumes.pose(bird,2.,0.,.5)
 pond.pose(heron,1.,0.,.1)
 lod.update(g,360.)
 check(lod.lab_skipped==(2 if active else 0),"Beyond the far plane")
 check(prev.is_equal_approx(bird.gaze.get_bone_pose(1))==active,"Culled gaze stays clean")
 check(skull.is_equal_approx(heron.a9_bird.rig.get_bone_pose(5))==active,"Culled proxy stays clean")
 g.cam.position.z=9.35
 lod.update(g,360.)
 check(lod.lab_skipped==0 and lod.far_count==2,"Wing margin retains a bird at the frustum edge")
 check(not prev.is_equal_approx(bird.gaze.get_bone_pose(1)),"Re-entry uses latest pose")
 check(heron.a9_bird.rig.get_bone_pose(5).is_equal_approx(heron.head.transform),"New heron pose restored")
 check(bird.a9_bird.rig.get_bone_pose(4).is_equal_approx(bird.torso.transform*bird.gaze.get_bone_pose(1)),"New head pose restored")
 g.cam.position.z=-20.
 plumes.pose(bird,2.5,0.,0.)
 lod.update(g,360.)
 check(lod.lab_skipped==(2 if active else 0),"Behind camera")
 g.mirrors.enabled=true
 lod.update(g,360.)
 check(lod.lab_skipped==0 and lod.lab_gazes==1,"Rear-view mirror exception")
 if active:check(bird.gaze.get_bone_pose(1).is_equal_approx(bird.lab_gaze),"Correct reflected gaze")
 g.mirrors.enabled=false
 g.cam.position.z=-13.
 lod.update(g,360.)
 check(not bird.a9_bird.far and not heron.a9_bird.far and bird.torso.layers!=0,"Close details restored")
 # Simulate an escape while every bird is well outside the camera.
 g.cam.position=Vector3(160.,2.,0.)
 var origin=bird.body.position
 for i in 12:
  village.tick(g,1./24.,origin,i/24.)
  lod.update(g,360.)
 check(bird.flight>0. and bird.body.position.distance_to(origin)>.05,"Offscreen bird still flees")
 g.cam.position=bird.body.position+Vector3.BACK*2.
 lod.update(g,360.)
 if active:check(bird.gaze.get_bone_pose(1).is_equal_approx(bird.lab_gaze),"First visible flight pose")
 check(bird.torso.layers!=0 and bird.wings[0].visible,"Near airborne body and wings remain visible")
 g.free()
 if errors==0:print("PASS bird animation ",active," · ",checks," checks")
 quit(int(errors>0))
