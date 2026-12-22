extends SceneTree
const Seats=preload("res://ferry_seats.gd")
const Rider=preload("res://rider.gd")
const DT=1./30.
var g
var f
var errors=[]
var max_gap=0.
var closest=INF
var blade_room=INF
var dock_height=0.
var pull_height=0.
var board_step=0.
var jump=0.
var prev=[]
var toe=INF
var fore_jitter=0.
var elbow_time
var worst_t
var gap_time
var max_scale_error=0.

func check(ok,msg):
 if not ok and not errors.has(msg):
  errors.append(msg)
  printerr("FAIL ",msg)

func _initialize():run.call_deferred()

func frame(r,t,out=false):
 var h=g.hero
 var m=r.m
 var v=f.oarsman
 f.clock+=DT
 f.stroke=fposmod(f.clock*4.35,TAU)
 f.boat.rotation.x=.017*sin(f.clock*2.7)
 f.boat.rotation.z=.07*sin(f.stroke)
 Seats.row(g,f,DT)
 var a=Seats.hero(g,f,t,out,DT)
 var b=Seats.rider(g,f,r,t,out,DT)
 g.finish_clothes(h)
 if t==0.:
  check(a.distance_to(Seats.entry(f,f.bank))<.01,"Hero on their own plank")
  check(b.distance_to(f.entries[f.bank])<.01,"Regular on other plank")
 if t==1.:
  check(a.distance_to(f.boat.to_global(Seats.BOW))<.001,"Bow seat")
  check(b.distance_to(f.boat.to_global(f.SEAT))<.001,"Stern seat")
  check(h.root.global_basis.z.dot(v.root.global_basis.z)<-.59,"Bow faces Velu")
 for rig in [h,m,v]:
  check(is_finite(rig.head.global_position.length()),"Head remains attached")
  check(rig.wrap.visible==rig.has_wrap,"Wrap rendered on every passenger")
  max_scale_error=maxf(max_scale_error,absf(rig.root.global_basis.get_scale().x-rig.profile.height/178.))
 for rig in [h,m]:
  var d=v.hips.global_position.distance_to(rig.hips.global_position)
  closest=minf(closest,d)
  check(d>.55,"Passenger stays clear of Velu")
 for i in 2:
  var hand=v.gripping[i]
  var gap=(v.hands[i].global_position-hand.to_global(Rider.BAR_WRIST)).length()
  if gap>max_gap:
   max_gap=gap
   gap_time=[i,t,f.phase,f.stroke]
  check(hand.visible and not v.hands[i].visible,"One curled hand per wrist")
  check(hand.global_position.distance_to(f.blade.to_global(Vector3.DOWN*.49*i))<.001,"Hand on paddle")
  var p=h.feet[i].to_global(Vector3(0,0,-.18))
  for foot in v.feet:
   toe=minf(toe,p.distance_to(foot.to_global(Vector3(0,0,-.18))))
 var origin=f.blade.global_position
 var tip=f.blade.to_global(Vector3.DOWN*1.91)
 for joint in h.knees+h.hands+[h.head,h.hips]:
  var point=joint.global_position
  blade_room=minf(blade_room,point.distance_to(Geometry3D.get_closest_point_to_segment(point,origin,tip)))
 var height=f.boat.to_local(origin).y
 if t==0.:dock_height=maxf(dock_height,height)
 if t==1.:pull_height=maxf(pull_height,height)
 var now=[a,b,h.head.global_position,m.head.global_position,h.hips.global_position,m.hips.global_position,v.fore[0].global_position,v.fore[1].global_position]
 if prev:
  for i in now.size():
   var travel=now[i].distance_to(prev[i])
   if f.phase!="cross" and i<=5:board_step=maxf(board_step,travel)
   if i>5:
    if travel>fore_jitter:
     fore_jitter=travel
     elbow_time=[i,t,f.phase,f.stroke,f.age]
   elif travel>jump:
    jump=travel
    worst_t=[i,t,f.phase]
 prev=now

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 f=g.shuttle
 g.mode="ferry"
 for r in f.riders:
  prev=[]
  f.boat.position=f.berths[f.bank]
  f.phase="board"
  f.power=0.
  for j in 130:
   f.age=j*DT
   frame(r,j/129.)
  f.phase="cross"
  var n=ceili(f.DURATION.cross/DT)
  for j in n+1:
   f.age=j*DT
   f.power=minf(1.,f.age*3.)
   f.boat.transform=f.channel.sample(f.bank,float(j)/n)
   frame(r,1.)
  f.bank=1-f.bank
  f.phase="land"
  f.power=0.
  for j in 130:
   f.age=j*DT
   frame(r,1.-j/129.,true)
  for j in 60:
   f.clock+=DT
   g.pose(r.m,DT,0.)
   Seats.shore(g,r,DT)
  check(r.m.has("nuance"),"Expressions remain active ashore")
 print("Camera/hip/head step ",jump," at ",worst_t," nearest hips ",closest," nearest toes ",toe," wrist error ",max_gap," at ",gap_time," elbow step ",fore_jitter," at ",elbow_time," scale error ",max_scale_error)
 check(max_gap<.01,"Anatomical paddle grip")
 check(jump<.18 and fore_jitter<.19,"Smooth movement and paddle stroke")
 check(max_scale_error<.001,"Passengers retain their height through entry and exit")
 check(dock_height<.66 and pull_height>.96,"Resting paddle clear of Velu's face")
 print("Boarding step ",board_step," clearance to blade ",blade_room)
 check(blade_room>.056,"Paddle clear of bow passenger")
 check(toe>.04,"Separate foot space")
 print("Ferry seating ",errors.size()," failures")
 quit(errors.size())
