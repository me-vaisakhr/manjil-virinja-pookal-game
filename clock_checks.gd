extends RefCounted
# Read the direction each mesh actually points in its own dial, not the
# angle the timekeeper was asked to set. No simulation ticks between jumps.
static func reading(node,up,right):
 var vertices=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var tip=Vector3.ZERO
 var farthest=-1.
 for p in vertices:
  if p.dot(up)>farthest:farthest=p.dot(up)
 var count=0
 for p in vertices:
  if p.dot(up)>=farthest-.000001:
   tip+=p
   count+=1
 var dir=node.basis*(tip/count)
 return Vector2(dir.dot(right),dir.dot(up)).normalized()

static func run(g):
 var old=g.mins
 var kinds={}
 for dial in g.village_clock.faces:
  if not is_instance_valid(dial.hour):continue
  kinds[dial.where]=kinds.get(dial.where,0)+1
 g.check(kinds.get("counter")==12 and kinds.get("wall")==3 and kinds.get("tower")==4 and kinds.get("tea")==1,"All 20 fixed dials are live "+str(kinds))
 for sample in [[0.,"12:00 AM"],[195.9,"3:15 AM"],[395.,"6:35 AM"],[630.79,"10:30 AM"],[1350.9,"10:30 PM"],[685.73,"11:25 AM"],[719.99,"11:59 AM"],[720.,"12:00 PM"],[940.98,"3:40 PM"],[1092.,"6:12 PM"],[1439.99,"11:59 PM"],[1440.,"12:00 AM"],[45.,"12:45 AM"]]:
  g.mins=sample[0]
  var correct=g.msg_time()==sample[1]
  var hero_found=false
  for face in g.village_clock.faces:
   if not is_instance_valid(face.hour):continue
   var up=Vector3.FORWARD if face.where=="counter" else Vector3.UP
   var right=Vector3.FORWARD if face.where=="wrist" else Vector3.RIGHT
   if face.hour==g.hero.watch_hour:hero_found=true
   var m=int(sample[0])%60
   var hour=(int(sample[0])/60)%12
   var theta=deg_to_rad(hour*30.+m*.5)
   var phi=deg_to_rad(m*6.)
   var da=reading(face.hour,up,right).distance_to(Vector2(sin(theta),cos(theta)))
   var db=reading(face.hand,up,right).distance_to(Vector2(sin(phi),cos(phi)))
   if maxf(da,db)>.006:
    print("Mismatch ",face.where," error ",da," / ",db)
    correct=false
  g.check(correct and hero_found,"Worn watch, NPCs, bazaar, tower and tea clock match HUD at "+sample[1])
 g.mins=630.
 var pivot=g.hero.watch_hour.get_parent()
 var red=pivot.basis.y.normalized()
 var ten=pivot.basis*g.hero.watch_hour.basis.y
 var six=pivot.basis*g.hero.watch_minute.basis.y
 g.check(red.dot(Vector3.DOWN)>.999 and six.dot(red)<-.999 and ten.dot(red)>.706 and ten.dot(Vector3.FORWARD)>.706,"At 10:30 the minute hand opposes the red marker and the hour hand sits between 10 and 11")
 g.mins=old
 var before=g.hero.profile.wrist
 var saves=[g.mode,g.board,g.tea,g.hand_anim,g.call_gesture,g.umbrellas.requested,g.left,g.notice,g.dialogue,g.actions]
 g.dialogue=""
 g.actions=[]
 g.mode="foot"
 g.board={}
 g.tea=false
 g.hand_anim=0.
 g.call_gesture=0.
 g.umbrellas.requested=false
 g.hero.profile.wrist=0
 g.glance.toggle(g)
 g.check(g.glance.remaining==0.,"a bare wrist does not bring up the watch")
 g.hero.profile.wrist=before
 var e=InputEventKey.new()
 e.keycode=KEY_7
 e.pressed=true
 g._unhandled_input(e)
 g.glance.tick(g,.49)
 var face=g.hero.watch_hour.global_basis.x.normalized()
 var to_eye=(g.hero.head.to_global(Vector3(0,.134,-.09))-g.hero.watch_hour.global_position).normalized()
 print("Glance ",g.glance.weight," alignment ",face.dot(to_eye))
 g.check(g.glance.weight>.99 and face.dot(to_eye)>.8,"7 raises the worn dial towards the eyes")
 g.glance.tick(g,4.4)
 g.check(g.glance.weight==0. and g.glance.remaining==0.,"watch is lowered after the glance")
 g.mode=saves[0]
 g.board=saves[1]
 g.tea=saves[2]
 g.hand_anim=saves[3]
 g.call_gesture=saves[4]
 g.umbrellas.requested=saves[5]
 g.left=saves[6]
 g.notice=saves[7]
 g.dialogue=saves[8]
 g.actions=saves[9]
 g.pose(g.hero,0.,0.)
