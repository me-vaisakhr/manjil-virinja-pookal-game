extends SceneTree
const Step=1./24.
const Jobs=preload("res://pedestrian_jobs.gd")
const Day=preload("res://family_day.gd")
var g
var visits
var errors=0
var seen={}
var stamped={}
func check(ok,msg):
 if ok:return
 errors+=1
 if errors<12:printerr("FAIL ",msg)

func _initialize():run.call_deferred()

func update(t):
 g.mins=t
 g.shops.tick(g)
 g.post.tick(g,Step)
 g.households.tick(g,Step)
 if visits.serving:
  var s=visits.serving
  seen[s.who]=s.action
  check(s.m and s.m.root.visible and s.world.z< -26.7,"speaker off counter "+s.who)
  check(s.m.root.global_position.distance_to(g.cast[6].root.global_position)<2.05,"master unreachable "+s.who)
  check(s.elapsed>=0. and s.elapsed<=s.duration,"clock "+s.who)
  if s.elapsed>3. and s.elapsed<4.3:
   if s.elapsed>3.415 and s.elapsed<3.54:
    check(g.post.caption.begins_with("Postmaster"),"postmaster reply "+s.who)
    check(g.postal_art.stamp.global_position.distance_to(Vector3(44.16,2.53,-28.07))<.02,"stamp misses envelope "+s.who)
    stamped[s.who]=true
   var letter=s.m.postal_letter
   check(letter.visible and letter.global_position.distance_to(Vector3(44.16,2.53,-28.07))<.02,"stamp alignment "+s.who)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.mins=540.
 g.leave_vehicle(Vector3(48.,1.57,-26.1))
 visits=g.post.visitors
 g.shops.tick(g)
 g.routines.tick(g)
 var k=g.households
 var staff=[]
 for h in k.families.slice(0,13):
  k._prepare(g,h)
  for a in h.family:
   if a.has("post_station"):staff.append(a)
 check(staff.size()==3,"three members of real households")
 for a in staff:
  var h=k.families[a.family]
  Day.plan(h,a,1)
  var shift=a.times[a.tasks.find("Working")]
  var end=a.times[a.tasks.rfind("Walking home")]
  check(shift>542. and end<1015.,"shift fits shutters")
  var before=0.
  var through=false
  for i in 101:
   var t=shift-2.+.02*i
   Day.update(h,a,1,t)
   if absf(a.world.z+25.5)<.21:
    through=true
    check(absf(a.world.x-46.)<.53,"clipped wall")
   if i>0:check(absf(a.world.y-before)<.065,"abrupt tread")
   before=a.world.y
  check(through and a.world.z< -26.3,"entered through doorway "+a.who)
  check(Day.update(h,a,7,650.)!="Working","day off")
 update(560.)
 var positions={}
 for i in 56*24:
  update(560.+i*Step*Day.STEP)
  for a in staff:
   check(a.m and a.m.root.visible and a.world.z< -26.3,"clerk missing "+a.who)
   if positions.has(a.id):check(a.world.distance_to(positions[a.id])<.073,"jump "+a.who+" "+str(a.world))
   positions[a.id]=a.world
   for b in staff:
    if a!=b:check(a.world.distance_to(b.world)>.71,"overlap "+a.who+b.who)
 print("Counter activity ",seen)
 check(seen.size()==3,"each station brings its work to the postmaster")
 var w=visits.jose
 w.m.root.show()
 Jobs.setup(g,w,560.)
 w.index=4
 w.m.root.position=w.plan[w.index].p
 w.working=true
 w.elapsed=0.
 var queued=false
 var left=false
 for i in 45*24:
  g.mins=579.+i*Step*Day.STEP
  g._step_local(w,w.m,w.m.root,Step)
  update(g.mins)
  if w.working and w.plan[w.index].act=="queue":queued=true
  if seen.has("Jose") and w.m.root.position.z> -22.8:
   left=true
   break
 check(queued and seen.get("Jose","")=="post" and left and not w.has("post_ticket"),"Jose queue, post and leave")
 check(stamped.size()==4,"each customer saw a stamp and heard a reply")
 update(1021.)
 update(1021.01)
 check(not visits.serving and not visits.occupied,"counter closes")
 for a in staff:
  check(not a.m or g.room_for(a.world)!="POST OFFICE","staff inside after hours "+a.who+" "+str(a.world))
 print("Post office visits ",seen," failures ",errors)
 quit(int(errors>0))
