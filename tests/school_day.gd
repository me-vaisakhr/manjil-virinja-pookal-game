extends SceneTree
const Hours=preload("res://school_hours.gd")
const Room=preload("res://campus_rooms.gd")
const Pitch=preload("res://school_pitch.gd")
const Yard=preload("res://campus_yard.gd")
const PUPILS=40
const TEACHERS=5

func _initialize():
 run.call_deferred()

func press(g,key):
 var e=InputEventKey.new()
 e.keycode=key
 e.pressed=true
 g._unhandled_input(e)

func snap(g,file):
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("HOME")+"/school-"+file+".png")

func go(g,p):
 g.leave_vehicle(p)
 g.hero.root.position=p
 g.update_prompt()

func play(g,kind):
 var s=g.school
 go(g,s.TOUCHLINE)
 if s.focus!=kind:go(g,Pitch.KIT+Vector3.BACK*.86)
 assert(g.active=="Campus" and s.focus==kind,g.prompt)
 press(g,KEY_E)
 assert(g.actions.size()==3 and g.actions[1][0].begins_with("Join"))
 g.choose(1)
 assert(s.playing and s.pitch.field==kind and g.actions.is_empty())

func corridor(g,points):
 # Sweep the width and height of a walker along the campus paths, using
 # the actual village collision shapes, including nearby plots and palms.
 var q=PhysicsShapeQueryParameters3D.new()
 q.shape=CapsuleShape3D.new()
 q.shape.height=1.75
 q.shape.radius=.29
 q.collision_mask=1
 q.exclude=[g.actor.get_rid()]
 for i in range(1,points.size()):
  var a=points[i-1]
  var b=points[i]
  var steps=maxi(1,ceili(a.distance_to(b)*4.))
  for j in steps+1:
   var p=a.lerp(b,float(j)/steps)
   q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,1.48,p.z))
   for hit in g.get_world_3d().direct_space_state.intersect_shape(q):
    if hit.collider==g.walls:
     var owner=g.walls.shape_find_owner(hit.shape)
     var shape=g.walls.shape_owner_get_owner(owner)
     printerr("Campus path blocked at %s by %s"%[p,shape.position])
     return false
 return true

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var s=g.school
 var roster=g.cast.size()
 var original=g.b
 var seed_before=g.rng.state
 # Bound the number of model builds so a failed duplicate cannot spin forever.
 for i in PUPILS+TEACHERS:
  if s.people.warm(g):break
 assert(s.people.people.size()==PUPILS+TEACHERS)
 assert(g.cast.size()==roster and g.b==original and g.rng.state==seed_before)
 g.day=1
 g.mins=940.
 g.update_sky()
 press(g,KEY_F7)
 assert(g.actions.is_empty() and g.pos.is_equal_approx(s.TOUCHLINE))
 assert(corridor(g,[Vector3(-4.,.44,-42.65),Yard.GATE,Vector3(-9.,.44,-42.65),s.EAST,s.FIELD_GATE,s.TOUCHLINE]))
 assert(corridor(g,[s.COURT,Yard.MAST-Vector3.BACK*1.19]))
 for r in TEACHERS:
  assert(corridor(g,[Yard.GATE,Room.approach(r),Room.teacher(r)]))
  assert(corridor(g,[Room.approach(r),Room.staff_approach(),Room.staff_door(),Room.staff_aisle(2),Room.staff_aisle(r),Room.staff_seat(r)-Vector3.BACK*.605]))
 print("Road, classrooms, staff room, flag and ground paths clear")
 play(g,"Cricket")
 for j in 105:
  g._physics_process(1./60.)
 assert(s.sim.controlled==0)
 for j in PUPILS+TEACHERS:
  var model=s.people.people[j]
  assert(model.head.has_node("Portrait") and model.legs.size()==2)
  assert(not g.cast.has(model))
  if j<PUPILS:
   assert(model.bag.get_parent()==model.body and model.bag.mesh!=null)
   if j>=12:
    var original_pupil=s.people.people[j%12]
    assert(original_pupil.bag!=model.bag and original_pupil.bag.mesh==model.bag.mesh)
    assert(original_pupil.head!=model.head and original_pupil.profile.seed!=model.profile.seed)
  else:assert(model.has("chalk"))
 for j in 6:assert(not s.people.people[s.lineup[j]].bag.visible)
 assert(s.people.people[s.lineup[0]].bat.visible)
 assert(s.people.people[s.lineup[1]].bat.visible)
 await snap(g,"cricket")
 press(g,KEY_E)
 assert(s.action)
 press(g,KEY_ESCAPE)
 assert(not s.playing and g.hero.root.visible)
 assert(g.cam.fov==61.)
 g.update_prompt()
 print("Ground prompt ",g.active," ",g.prompt)
 assert(g.active=="Campus")
 play(g,"Football")
 for j in 112:g._physics_process(1./60.)
 press(g,KEY_SPACE)
 assert(s.secondary)
 g._physics_process(1./60.)
 await snap(g,"football")
 press(g,KEY_ESCAPE)
 assert(not s.playing)
 for j in 180:s.tick(g,1./30.)
 assert(s.sim and s.sim.controlled<0)
 await snap(g,"touchline")
 g.weather_amount=.52
 g.raining=true
 s.tick(g,.02)
 assert(s.pitch.field=="Football")
 for j in 420:s.tick(g,1./30.)
 assert(not s.assembling and s.pitch.leather.visible and not s.pitch.tennis.visible)
 g.weather_amount=.94
 s.tick(g,.02)
 assert(s.shelter and not s.sim)
 g.weather_amount=0.
 g.raining=false
 g.day=1
 g.mins=539.
 press(g,KEY_F7)
 assert(g.pos.is_equal_approx(s.COURT) and g.actions.is_empty())
 for j in 30:s.tick(g,.1)
 assert(not s.yard.raised and not s.yard.pennant.visible)
 g.mins=540.
 for j in 30:s.tick(g,.1)
 assert(s.yard.raised and s.yard.pennant.visible)
 go(g,Yard.MAST-Vector3.BACK*1.19)
 assert(s.focus=="flag")
 press(g,KEY_E)
 assert(not s.yard.raised)
 for j in 30:s.tick(g,.1)
 press(g,KEY_E)
 assert(s.yard.raised)
 go(g,Vector3(Room.BELL.x,.46,Room.BELL.z+.76))
 assert(s.focus=="bell")
 press(g,KEY_E)
 s.tick(g,.1)
 assert(s.rooms.swing>0. and absf(s.rooms.bell_head.rotation.z)>.1)
 var remaining=s.rooms.swing
 press(g,KEY_E)
 assert(s.rooms.swing==remaining and g.mins==540. and g.actions.is_empty())
 for j in 30:s.tick(g,.1)
 assert(s.rooms.swing==0. and s.rooms.bell_head.rotation.z==0.)
 go(g,Room.staff_notice()-Vector3(.0,1.44,.94))
 assert(s.focus=="board")
 press(g,KEY_E)
 assert(g.actions.is_empty() and g.notice.contains("Lunch"))
 g.mins=550.
 s.visit(g,false)
 assert(s.stage=="Assembly")
 for i in PUPILS:
  var pupil=s.people.people[i]
  assert(pupil.root.visible and pupil.bag.visible and pupil.bag.position.is_zero_approx())
 print("Bell, notice, flag and assembly with cloth bags")
 g.mins=564.99
 s.tick(g,.01)
 g.mins=565.
 s.tick(g,.05)
 assert(s.rooms.swing>0. and not s.walkers[0].queue.is_empty())
 for j in 340:s.tick(g,.1)
 assert(s.stage=="Lessons" and s.subjects==["Malayalam","Maths","English","Reading","Drawing"])
 for i in PUPILS:
  assert(s.walkers[i].p.is_equal_approx(Room.seat(i/8,i%8)))
  var m=s.people.people[i]
  assert(m.school_pose in ["sit","hand","write"] and m.lap_mix>.99)
  assert(m.bag.visible and not m.bag.position.is_zero_approx())
 assert(s.describe(8).place=="Std IV" and s.describe(8).next=="English")
 assert(s.describe(PUPILS+1).place=="Std IV")
 for r in TEACHERS:
  go(g,Room.door(r))
  assert(s.focus==r)
  press(g,KEY_E)
  assert(g.actions.is_empty() and g.notice.contains(s.subjects[r]) and g.notice.contains(s.describe(8*r).next))
  assert(s.rooms.boards[r].text.contains("\n"))
 go(g,s.walkers[PUPILS].p+Vector3.BACK*.76)
 assert(s.focus==PUPILS)
 press(g,KEY_E)
 assert(g.actions.is_empty() and g.notice.contains("Janaki"))
 print("All forty seated, five timetables and teacher interaction")
 g.mins=610.
 g.update_sky()
 s.tick(g,.01)
 assert(s.subjects[1]=="English")
 g.update_goal()
 g.update_prompt()
 g.cam.position=Vector3(-22.,2.42,-45.3)
 g.cam.look_at(Vector3(-22.,1.32,-51.))
 await snap(g,"lesson")
 g.mins=654.99
 s.tick(g,.01)
 g.mins=655.
 for j in 443:s.tick(g,.1)
 assert(s.stage=="Break")
 for i in TEACHERS:
  var teacher=PUPILS+i
  assert(s.walkers[teacher].p.is_equal_approx(Room.staff_seat(i)))
  assert(s.describe(teacher).place=="Staff room" and s.people.people[teacher].school_pose=="write")
 g.mins=750.
 g.update_sky()
 s.tick(g,.01)
 assert(s.rooms.lunch.visible and not s.rooms.books.visible)
 for i in PUPILS+TEACHERS:assert(s.people.people[i].school_pose=="eat")
 print("Staff room routines and lunch")
 await snap(g,"lunch")
 g.cam.position=Vector3(-22.,5.4,-34.)
 g.cam.look_at(Vector3(-22.,1.15,-47.))
 await snap(g,"wing")
 g.mins=929.96
 s.tick(g,.01)
 g.mins=930.
 s.tick(g,1./30.)
 assert(s.people.people[0].school_pose=="sit")
 for j in 740:s.tick(g,.1)
 for i in PUPILS:
  assert(s.people.people[i].root.visible==(i in s.lineup))
 assert(s.stage=="Games" and s.sim and not s.assembling)
 assert(s.people.people[s.lineup[10]].school_pose=="hop" or s.people.people[s.lineup[11]].school_pose=="hop" or fposmod(s.hop_time,8.)<=1. or fposmod(s.hop_time,8.)>=7.)
 g.mins=1050.
 s.tick(g,.01)
 assert(not s.sim and not s.yard.raised)
 g.mins=1066.
 s.tick(g,.01)
 for p in s.people.people:assert(not p.root.visible)
 assert(Hours.at(7,605.)=="Closed")
 s.wait_until(g,565)
 assert(g.day==2 and g.mins==565.)
 print("PASS school bell, lessons, lunch, dismissal, sports, controls, weather and weekend")
 quit()
