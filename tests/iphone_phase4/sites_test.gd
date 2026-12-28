# Run with the iPhone Phase 4 pack, a fresh profile and --lab-sites.
extends SceneTree

func _initialize():run.call_deferred()

func run():
 root.size=Vector2i(725,331)
 var g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.safe=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 var f=g.feast
 var p=f.prayers
 g.mins=600.
 var ok=f.lab_sites and f.lab_site_builds==0
 var origin=f.church.global_position
 var batch=g.b
 var count=g.cast.size()
 # Roadside crossing from the phone trace, just inside the old radius.
 g.cam.global_position=Vector3(-14.1,2.,-78.7)
 var d=g.cam.global_position.distance_to(origin)
 for i in 4:
  await process_frame
  f.pose(f.clock+.033)
 ok=ok and d>88. and d<110. and f.lab_site_steps==0
 print("Roadside ",d," m, builds ",f.lab_site_builds)
 # A competing character job owns this frame. Subsequent catch-up
 # physics calls must not run multiple construction steps per draw.
 g.cam.global_position=origin+Vector3.BACK*86.
 g.lab_rig_frame=Engine.get_process_frames()
 f.pose(f.clock+.033)
 ok=ok and p.lab_pending==null
 await process_frame
 f.pose(f.clock+.033)
 f.pose(f.clock+.033)
 ok=ok and f.lab_site_steps==1 and p.leaders[0]==null
 var partial=p.lab_pending.m.root
 ok=ok and not partial.visible
 g.cam.global_position=origin+Vector3.BACK*95.
 f.pose(f.clock+.033)
 ok=ok and not is_instance_valid(partial) and p.lab_pending==null
 g.cam.global_position=origin+Vector3.BACK*84.
 for i in 48:
  await process_frame
  var before=f.lab_site_steps
  var state=g.rng.state
  f.pose(f.clock+.033)
  f.pose(f.clock+.033)
  ok=ok and f.lab_site_steps-before<=1 and g.rng.state==state and g.b==batch
  if f.staffed.has(0):break
 ok=ok and f.staffed.has(0) and f.lab_site_builds==3 and f.lab_site_us>0
 ok=ok and f.lab_site_steps>f.lab_site_builds and not p.leaders[0].root.visible
 var priest=p.leaders[0].root
 print("Approach ",f.lab_site_steps," parts, ",f.lab_site_builds," full actors")
 g.cam.global_position=origin+Vector3.BACK*12.
 f.pose(f.clock+.033)
 ok=ok and priest.visible and p.people[1].driver and p.people[1].scooter.get_parent()==f.church
 # Redirect an unfinished job to a different kind of site. Teleports
 # and saved arrivals must finish the correct roster on the first tick.
 await process_frame
 g.cam.global_position=f.temple.global_position+Vector3.BACK*86.
 f.pose(f.clock+.033)
 partial=p.lab_pending.m.root
 g.cam.global_position=f.mosque.global_position+Vector3.BACK*10.
 f.pose(f.clock+.033)
 ok=ok and not is_instance_valid(partial) and p.lab_pending==null
 ok=ok and f.staffed.has(2) and f.lab_site_builds==7 and p.leaders[2].root.visible
 ok=ok and p.leaders[1]==null and not priest.visible
 g.cam.global_position=f.temple.global_position+Vector3.BACK*10.
 f.pose(f.clock+.033)
 ok=ok and f.staffed.has(1) and f.lab_site_builds==11 and p.leaders[1].root.visible
 g.cam.global_position=origin+Vector3.BACK*5.
 f.pose(f.clock+.033)
 ok=ok and f.lab_site_builds==11 and priest==p.leaders[0].root and priest.visible
 ok=ok and g.cast.size()==count and g.b==batch
 # With the switch disabled the old 110 m, one-actor policy still runs.
 f.lab_sites=false
 await process_frame
 g.cam.global_position=f.sites[3].global_position+Vector3.BACK*105.
 f.pose(f.clock+.033)
 ok=ok and f.lab_site_builds==12 and p.leaders[3]!=null
 print("Site test ",ok," across ",f.lab_site_builds," actors")
 g.free()
 quit(0 if ok else 1)
