extends SceneTree

const Rooms=preload("res://campus_rooms.gd")
const Cast=preload("res://school_cast.gd")
const OFFICE=preload("res://campus_yard.gd").OFFICE_STEPS+Vector3.BACK*2.

func _initialize():
 run.call_deferred()

func steps(g,n):
 for j in n:
  g.left=maxf(0.,g.left-.1)
  g.school.tick(g,.1)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.mins=590.
 g.weather_amount=0.
 g.raining=false
 var s=g.school
 var v=s.visitor
 var cast=s.people.people
 for p in [OFFICE,Rooms.staff_seat(2),Rooms.approach(1),Rooms.door(1)]:
  g.leave_vehicle(p)
  steps(g,4)
  assert(v.room==-1)
 g.left=0.
 var aisle=Rooms.door(1)+Vector3.FORWARD*1.1
 g.leave_vehicle(aisle)
 steps(g,6)
 assert(v.room==1 and v.level==0)
 assert(cast[14].school_pose=="glance" and cast[9].school_pose!="glance")
 assert(cast[s.teacher_for(1)].school_pose=="notice")
 var seen={}
 for j in 29:
  steps(g,1)
  for i in s.FIRST:
   if cast[i].school_pose!="glance":continue
   assert(i/8==1 and cast[i].lap_mix>.98)
   assert(cast[i].body.global_transform.is_finite() and cast[i].root.position.is_equal_approx(Rooms.seat(1,i%8)))
   if absf(cast[i].head.rotation.y)>.1:seen[i]=true
 assert(seen.size()==8 and v.level==0)
 for i in s.FIRST:assert(cast[i].school_pose!="glance")
 g.leave_vehicle(Rooms.door(1))
 steps(g,1)
 assert(v.room==-1 and v.pressure==0.)
 # Briefly crossing the threshold again should not restart eight glances.
 g.leave_vehicle(aisle)
 steps(g,9)
 for i in s.FIRST:assert(cast[i].school_pose!="glance")
 steps(g,31)
 assert(v.level==1 and v.teacher_pose=="address" and g.notice.contains("Can I help"))
 steps(g,74)
 assert(v.level==2 and v.teacher_pose=="dismiss" and g.notice.contains("step outside"))
 steps(g,35)
 assert(v.teacher_pose=="" and v.level==2)
 g.leave_vehicle(Rooms.door(1))
 steps(g,1)
 g.leave_vehicle(aisle)
 s.board_disturbed(1)
 steps(g,10)
 assert(v.level==0 and g.left==0.)
 print("Only the occupied class noticed, resumed work and responded twice to lingering")
 # Check the rotation and its inverse for every subject period.
 for period in range(1,8):
  for r in s.STAFF:
   var i=s.teacher_for(r,period)
   assert(s._room(i,str(period))==r)
   if period>1:assert(s.teacher_for(r,period-1)!=i)
 assert(s.teacher_for(1,1)==s.teacher_for(0,2) and s.teacher_for(0,2)==s.teacher_for(3,3))
 g.leave_vehicle(s.COURT)
 g.mins=609.99
 steps(g,1)
 g.mins=610.
 steps(g,1)
 var body=PhysicsShapeQueryParameters3D.new()
 body.shape=CapsuleShape3D.new()
 body.shape.height=1.75
 body.shape.radius=.29
 body.collision_mask=1
 body.exclude=[g.actor.get_rid()]
 var previous=[]
 for r in s.STAFF:
  var i=s.FIRST+r
  assert(not s.walkers[i].queue.is_empty() and s._room(i)!=r)
  previous.append(s.walkers[i].p)
 for i in s.FIRST:assert(s.walkers[i].queue.is_empty())
 var outside=[]
 outside.resize(s.STAFF)
 outside.fill(false)
 for j in 370:
  steps(g,1)
  for r in s.STAFF:
   var i=s.FIRST+r
   var at=s.walkers[i].p
   assert(at.distance_to(previous[r])<.16,"Teacher skipped a section of the route")
   if not s.walkers[i].queue.is_empty():
    body.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.98)
    for hit in g.get_world_3d().direct_space_state.intersect_shape(body):
     assert(hit.collider!=g.walls,"Blocked teacher route at "+str(at))
   if at.z>= -43.35:outside[r]=true
   if at.z<= -46.1 and at.z>= -50.4:
    var centre=Rooms.center_x(s._room(i) if outside[r] else r)
    assert(absf(at.x-centre)<.01,"Teacher missed a doorway")
   previous[r]=at
 for r in s.STAFF:
  var i=s.teacher_for(r)
  assert(outside[r] and s.walkers[i].queue.is_empty())
  assert(s.walkers[i].p.distance_to(Rooms.teacher(r))<1.7)
  assert(s.describe(i).place=="Std "+Rooms.ROOMS[r])
 print("All five teachers left through the door and reached their next classroom")
 g.leave_vehicle(Rooms.teacher(1)+Vector3.BACK*.74)
 g.message("Another conversation",1.)
 s.board_disturbed(1)
 steps(g,5)
 assert(g.notice=="Another conversation" and v.level==0)
 steps(g,8)
 var teacher=s.teacher_for(1)
 assert(g.notice.begins_with(Cast.NAMES[teacher]) and v.level==2)
 assert(cast[teacher].school_pose=="dismiss" and cast[s.FIRST+1].school_pose!="dismiss")
 g.mins=655.
 steps(g,1)
 assert(v.room==-1)
 s.board_disturbed(1)
 steps(g,2)
 assert(v.level==0)
 # After break the staff must leave their own desks, even if their new
 # classroom is at the opposite end of the building.
 g.mins=669.99
 steps(g,1)
 g.mins=670.
 steps(g,1)
 for i in s.STAFF:
  var w=s.walkers[s.FIRST+i]
  assert(w.queue.has(Rooms.staff_aisle(i)))
  assert(w.queue.has(Rooms.door(s._room(s.FIRST+i))))
 # Disturbances are counted while observed, never during a fast-forward.
 g.mins=700.
 g.leave_vehicle(Rooms.door(2)+Vector3.FORWARD*1.3)
 g.actor.velocity=Vector3.RIGHT*3.6
 g.left=0.
 steps(g,20)
 assert(v.room==2 and v.level==1 and g.notice.contains("aisle"))
 g.mins=733.
 steps(g,1)
 assert(v.pressure<.5 and v.level==0)
 print("PASS School visitor, rotation, board response, message priority and breaks")
 quit()
