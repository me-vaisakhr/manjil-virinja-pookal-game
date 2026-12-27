extends SceneTree
# Use an active camera even in headless runs. Count successful pose solves
# separately from movement, attendance and the school's logical clock.
const School=preload("res://school_day.gd")
const DT=1./60.
class Village extends "res://cast.gd":
 var cam=Camera3D.new()
 var pos=Vector3.ZERO
 var distance_lod={"phone":false,"safe":false}
 var test=false
 func surface_height(_x,_z):return .44

var errors=0
func _initialize():run.call_deferred()
func check(condition,label):
 if condition:return
 if errors<12:printerr("FAIL ",label)
 errors+=1

func updates(g,s,at,offset,phone,away=false):
 g.distance_lod.phone=phone
 g.cam.position=at+Vector3.UP+Vector3.BACK*offset
 g.cam.look_at(at+Vector3.UP+Vector3.BACK*(offset+2.) if away else at+Vector3.UP)
 var m=s.people.people[0]
 s.people.hide_person(0)
 var count=0
 for n in 61:
  var t=n*DT
  s.people.show_person(0,at,PI,"idle",t,0.,-1)
  if n and m.last_time==t:count+=1
 return count

func rate_test(g,s):
 var at=s._spot(0)
 var near=updates(g,s,at,2.,true)
 var mid=updates(g,s,at,7.,true)
 var far=updates(g,s,at,23.,true)
 var full=updates(g,s,at,7.,false)
 var away=updates(g,s,at,7.,false,true)
 print("Solves per 60 steps, near / phone mid / phone far / desktop mid / behind: ",[near,mid,far,full,away])
 check(near==60 and full==60,"near motion throttled")
 check(away==4 and mid==15 and far==7,"distance and visibility tiers")
 var m=s.people.people[0]
 # A new posture and every frame of its blend take priority over a slot.
 s.people.show_person(0,at,PI,"sit",1.+DT,0.,-1)
 check(m.last_time==1.+DT and m.school_pose=="sit","missed pose change")
 for k in range(2,21):
  var t=1.+k*DT
  s.people.show_person(0,at,PI,"sit",t,0.,-1)
  check(m.last_time==t,"stranded a seated blend")
 s.people.hide_person(0)
 s.people.show_person(0,at,PI,"idle",1.35,0.,-1)
 check(m.root.visible and m.last_time==1.35,"reappeared in a stale pose")
 # Walker speed and route are sampled continuously despite the camera.
 var w=s.walkers[0]
 w.queue=[at+Vector3.RIGHT*1.46]
 for k in 60:
  s.clock=1.4+k*DT
  s._routine(0,DT)
  check(m.root.position==w.p and m.last_time==s.clock,"off-camera movement")
 check(w.p.distance_to(at+Vector3.RIGHT*1.46)<.001,"schedule drift")
 w.p=at
 w.queue.clear()

func assembly(g,s):
 g.cam.position=Vector3(-24.,1.66,-33.)
 g.cam.look_at(Vector3(-24.,1.32,-36.))
 var phase=[]
 for i in School.Cast.N:s.people.hide_person(i)
 for j in [.01,.24,2.5,6.9]:
  s.clock=23.+j
  s.last_minute=550.+s.clock*School.STEP
  var joined=0
  for i in School.Cast.N:
   s._routine(i,DT)
   var m=s.people.people[i]
   check(m.root.visible and m.root.position==s._spot(i),"assembly line")
   if m.school_pose=="assembly":joined+=1
   if i<School.FIRST and j==.01:
    var wrist=m.body.to_local(m.hands[0].global_position)
    check(wrist.y>1. and wrist.z<-.15,"forearm intersected the satchel")
   if j==2.5:
    var gap=m.hands[0].global_position.distance_to(m.hands[1].global_position)
    check(gap<.072 and gap>.02 and m.head.rotation.x<-.25,"palms and bow")
    check(not m.face_anim.shell.visible,"eyes stayed open")
   if i<School.FIRST:check(m.bag.visible and not m.pencil.visible and not m.bat.visible,"equipment")
  phase.append(joined)
 print("Quiet greeting roster at four points: ",phase)
 check(phase[0]==5 and phase[1]>5 and phase[1]<45 and phase[2]==45 and phase[3]==0,"staggered greeting and release")
 s.walkers[2].attends=false
 s.clock=26.
 s.last_minute=550.+26.*School.STEP
 s._routine(2,DT)
 check(not s.people.people[2].root.visible,"absent child")
 s.shelter=true
 s.walkers[1].p=s._spot(1)
 s._routine(1,DT)
 check(s.people.people[1].school_pose=="sit","shelter takes precedence")

func run():
 var g=Village.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.cam.current=true
 var s=School.new()
 var state=g.rng.state
 s.people.build(g)
 s.stage="Assembly"
 s.slot=s.stage
 s.current_day=1
 s.last_minute=551.
 for i in School.Cast.N:
  s.walkers.append({"p":s._spot(i),"attends":true,"dismissal":930.,"queue":[],"delay":0.,"transfer":null})
 rate_test(g,s)
 assembly(g,s)
 check(g.rng.state==state and g.cast.is_empty(),"world RNG or cast changed")
 print("H11 school failures ",errors)
 quit(int(errors>0))
