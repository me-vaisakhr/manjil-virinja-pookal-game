extends SceneTree
# Repeatable checks for the actions shown in the name reveal.
# godot --headless --script res://river_motion_checks.gd -- --test
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass

 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  var dt=1./60.
  # Same crest, shoulders and bridge ramps with both service bodies.
  for model in ["bus","privatebus"]:
   select_service(model)
   var worst=0.
   var worst_art=0.
   var tested=0
   for k in range(-92,93):
    var z=k*.5
    var x=road(z)+1.2
    bus.transform=Transform3D(Basis(UP,PI+atan2(road(z+.5)-road(z-.5),1.)),Vector3(x,tyre_height(x,z),z))
    service_contact.fit(self)
    for w in service_contact.wheels:
     var p=w.node.global_position
     var tyre=w.node if w.node is MeshInstance3D else w.node.get_child(0)
     var radius=tyre.get_aabb().size.y*.5
     worst=maxf(worst,absf(p.y-tyre_height(p.x,p.z)-radius))
     worst_art=maxf(worst_art,absf(radius-w.r))
     tested+=1
   print(model," tyre checks: ",tested,", max error ",worst,", hub offset ",worst_art)
   check(model==service_model and tested==1110 and worst<.013,"both axles and twins contact the road on "+model)
  select_service("bus")
  # Fold is derived from the saved bottom style. Exercise both styles.
  var saved_outfit=hero.profile.duplicate(true)
  for tucked in [false,true]:
   var appearance=saved_outfit.duplicate(true)
   appearance.bottom=0 if tucked else 1
   apply_appearance(appearance)
   var original=hero.profile.duplicate(true)
   var underlay=[hero.legs[0].material_override,hero.legs[1].material_override]
   var drape:MeshInstance3D
   var fabric:Mesh
   var ok=original.folded==tucked
   for k in 25:
    # Last sample remounts at the starting crank angle.
    if k==24:
     pose(hero,dt,0.,0)
     finish_clothes(hero)
     ok=ok and hero.wrap.visible and not drape.visible and not hero.cycle_fold and hero.profile==original
     for i in 2:ok=ok and hero.legs[i].material_override==underlay[i]
    crank=k*TAU/24.
    pose(hero,dt,0.,1)
    pedal_pose()
    finish_clothes(hero)
    if k==0:
     drape=hero.get("cycle_drape")
     if not drape or not drape.mesh or not drape.material_override is ShaderMaterial:
      ok=false
      break
     fabric=drape.mesh
    ok=ok and hero.cycle_fold and not hero.wrap.visible and drape.visible and drape.get_parent()==hero.root
    ok=ok and drape==hero.cycle_drape and drape.mesh==fabric and drape.global_position.distance_to(hero.hips.global_position)<.001
    var cloth=drape.material_override as ShaderMaterial
    for i in 2:
     var skin=hero.legs[i].material_override
     ok=ok and skin is StandardMaterial3D and skin.albedo_color.is_equal_approx(hero.profile.skin)
     var knee=cloth.get_shader_parameter(&"knee_l" if i==0 else &"knee_r")
     ok=ok and knee is Vector3 and knee.distance_to(drape.to_local(hero.knees[i].global_position))<.001
   check(ok and hero.profile==original,"one riding wrap tracks both knees and survives dismount and remount, fold "+str(tucked))
  var trousers=saved_outfit.duplicate(true)
  trousers.top=0
  trousers.bottom=4
  apply_appearance(trousers)
  pose(hero,dt,0.,1)
  pedal_pose()
  finish_clothes(hero)
  check(not hero.has_wrap and not hero.wrap.visible and not hero.get("cycle_drape") and not hero.get("cycle_fold",false),"cycling in trousers adds no wrap")
  apply_appearance(saved_outfit)
  # Check moving, standing and facing back down the stair at each rise.
  var flight=verandas.near_run(Vector3(-7.05,.18,23.))
  check(flight!=null,"home step layout exists")
  if flight:
   for sign0 in [-1.,1.]:
    var foot_error=0.
    for k in 3:
     for progress in [.2,.5,.9]:
      var base=flight.start+flight.inside*verandas.RUN*(float(k)+progress)
      for i in 2:
       for motion in [0.,1.]:
        if motion>0. and k%2!=i:continue
        var dir=flight.inside*sign0
        var heel=verandas.contact(flight,base,dir,1.,i,motion)
        var sole=heel+dir*.051-UP*.061
        var centre=flight.start+flight.inside*.31*(k+.5)+UP*(.105*(k+1))
        foot_error=maxf(foot_error,absf(sole.y-centre.y))
        foot_error=maxf(foot_error,absf((sole-centre).dot(flight.inside)))
    check(foot_error<.001,"sandal plants at all three tread centres, direction "+str(sign0))
  # Trigger approach flight through the production flock scheduler.
  mins=602.
  var birds=wildlife.village
  var crane=birds.flock[8]
  var start=crane.body.position
  var last=start
  var forward=true
  var unfolded=false
  var trailing=false
  var max_step=0.
  var high=0.
  for k in 480:
   birds.tick(self,dt,start,k*dt)
   var p=crane.body.position
   high=maxf(high,p.y-start.y)
   max_step=maxf(max_step,p.distance_to(last))
   forward=forward and (p-last).dot(crane.finish-start)>-.002
   unfolded=unfolded or crane.wings[0].visible and crane.wings[1].visible
   trailing=trailing or crane.legs.rotation.x< -1.3
   last=p
   if crane.flight<=0.:break
  check(forward and unfolded and trailing and high>.55 and max_step<.21,"crane takes off and glides forward with legs trailing")
  check(crane.flight==0. and last.distance_to(crane.finish)<.001 and absf(crane.legs.rotation.x)<.01 and not crane.wings[0].visible,"crane folds wings and settles on a new site")
  check(river_life.patches.size()>40 and river_life.bed!=null and fish_school.school.size()==54,"riverbed, vegetation and six shoals are loaded")
  var above=0.
  var below=0.
  var moving=false
  for i in 600:
   water_clock+=dt
   var p=Vector3(24.+4.*sin(i*.014),-.6,5.+12.*sin(i*.018))
   fish_school.tick(self,dt,p)
   for fish in fish_school.school:
    var pt=fish.body.position
    above=maxf(above,pt.y-wave_height(pt,water_clock)+.132)
    below=maxf(below,river_bed(pt.x,pt.z)+.12-pt.y)
    moving=moving or absf(fish.fin.rotation.y)>.43
  print("Fish clearance excesses: ",above,", ",below)
  check(moving and above<.001 and below<.001,"moving fish remain between the surveyed floor and waves")
  var original_env=cam.environment
  var near0=cam.near
  leave_vehicle(Vector3(28.,-1.43,10.))
  swimming.after_move(self,actor.position)
  var start_pos=actor.position
  for i in 35:
   update_camera(dt)
   river_life.view(self,dt,true)
  check(river_life.underwater and cam.environment!=original_env and cam.position.y<-.38 and cam.position.y>river_bed(cam.position.x,cam.position.z)+.2 and actor.position==start_pos,"submerged camera stays above bed without changing swimmer depth")
  for i in 35:
   update_camera(dt)
   river_life.view(self,dt,false)
  check(not river_life.underwater and cam.environment==original_env and is_equal_approx(cam.near,near0) and cam.position.y>-.225,"releasing underwater view restores camera and atmosphere")
  river_life.view(self,1.,true)
  leave_vehicle(START)
  update_camera(dt)
  river_life.view(self,dt,true)
  check(not river_life.underwater and cam.environment==original_env,"dry ground cancels submerged view even when held")
  print("RIVER AND MOTION TEST FAILURES ",failures)
  get_tree().quit(failures)

func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 call_deferred("run")

func run():root.add_child(Trial.new())
