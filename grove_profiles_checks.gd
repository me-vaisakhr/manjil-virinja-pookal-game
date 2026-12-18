extends SceneTree
# Run headless with --script res://grove_profiles_checks.gd -- --test
class GroveProfiles extends "res://game.gd":
 func step_throw(n):
  const DT=1./60.
  for i in n:
   game_time+=DT
   groves.tick(self,DT)
   pose(hero,DT,0.)
   groves.animate(self,DT)
   update_camera(DT)
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  mins=640.
  var tree=groves.orchards[0]
  for shape in [[6,108],[31,155],[32,190]]:
   var profile=Looks.preset(13 if shape[0]<18 else 0)
   profile.age=shape[0]
   profile.height=shape[1]
   apply_appearance(profile)
   var successes=0
   var projected=0
   var prompted=0
   var error_max=0.
   var release_y=0.
   for fruit0 in tree.crop:
    groves.reset()
    groves.fall_timer=5000.
    var radial=(fruit0.at-tree.center)*Vector3(1,0,1)
    var p=tree.center+radial.normalized()*2.65
    p.y=surface_height(p.x,p.z)+.03
    leave_vehicle(p)
    hero.root.position=pos
    yaw=atan2(radial.x,radial.z)
    update_camera(1.)
    update_prompt()
    if active=="Grove":prompted+=1
    elif shape[0]==6:print("approach ",p," field=",in_field(p.x,p.z)," prompt=",active," ",prompt)
    interact()
    for i in tree.crop.size():
     if is_same(groves.target,fruit0):break
     groves.control(self,KEY_TAB)
    step_throw(96)
    if groves.phase!="aim":
     print("No aim ",groves.phase," at ",p)
     continue
    if not cam.is_position_behind(fruit0.at) and get_viewport().get_visible_rect().has_point(cam.unproject_position(fruit0.at)):projected+=1
    else:print("hidden at ",p," view_dist=",view_dist," pitch=",pitch," pixel=",cam.unproject_position(fruit0.at))
    groves.power=.5
    groves.control(self,KEY_E)
    step_throw(roundi(groves.RELEASE*60.))
    release_y+=groves.launch.y-pos.y
    error_max=maxf(error_max,groves._arc(groves.duration).distance_to(fruit0.at))
    step_throw(100)
    if fruit0.state in ["fall","ground"]:successes+=1
    else:print("miss ",fruit0.at," ",groves.phase," ",notice)
   print("Profile ",hero.profile.height,"cm ",successes," hits, ",projected," on screen, ",prompted," prompts. Worst centre error ",error_max,"m, mean release ",release_y/tree.crop.size(),"m")
   check(successes==tree.crop.size() and projected==tree.crop.size() and prompted==tree.crop.size(),"all near-side fruit visible and hittable for %d cm"%hero.profile.height)
  get_tree().quit(1 if failures else 0)

func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):
  quit(1)
  return
 root.add_child.call_deferred(GroveProfiles.new())
