extends SceneTree
# Run with godot --headless --path . --script res://hunger_checks.gd
# Build the actual tea shop, actors and service. Omit traffic and audio
# so an occupied doorway, rain and changing menus are repeatable.
var passes=0
var failures=0
func check(ok,label):
 if ok:passes+=1
 else:
  failures+=1
  printerr("FAIL ",label)

const DT=.08
const Jobs=preload("res://pedestrian_jobs.gd")
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 var mins=395.
 var day=1
 var flags={}
 var game_time=0.
 var raining=false
 var hero
 var actor=Node3D.new()
 var tea_service=preload("res://tea_service.gd").new()
 var staff_jobs=preload("res://staff_jobs.gd").new()
 var hunger=preload("res://hunger.gd").new()
 var routines=preload("res://routines.gd").new()
 var shops=preload("res://shop_hours.gd").new()
 var passengers={"riders":[],"calls":[]}
 var traffic_brain=preload("res://traffic_brain.gd").new()
 var waiter=preload("res://waiter.gd").new()
 var chaya=preload("res://chaya.gd").new()
 var cafe=preload("res://cafe.gd").new()
 var pos=Vector3.ZERO
 func inside(_p):return false
 func room_for(p):
  for room in rooms:
   var q=room.rot.inverse()*(p-room.center)
   if absf(q.x)<4.09 and q.z<1.52 and q.z> -3.03:return room.kind
  return ""
 var umbrellas=preload("res://umbrella.gd").new()
 var tea_cups=[Node3D.new(),Node3D.new(),Node3D.new()]
 var contacts=FakeAudio.new()
 func message(_m,_d):pass
class FakeAudio:
 func emit(_g,_id,_point,_db):pass
func _init():call_deferred("go")
func go():
 for t in [355.,395.,740.,940.]:
  print("Beginning ",t)
  var g=Trial.new()
  g.mins=t
  g.raining=t==355.
  root.add_child(g)
  g.rng.seed=19840614
  g.environment()
  g.grade()
  g.walls=StaticBody3D.new()
  g.floor_forms=StaticBody3D.new()
  g.add_child(g.walls)
  g.add_child(g.floor_forms)
  g.house(-9.,5.,PI/2,g.teal,"CHAYA")
  g.add_child(g.actor)
  g.actor.position=Vector3(-3.94,.05,6.45)
  g.hero=g.people()
  g.hero.root.position=g.actor.position
  for cup in g.tea_cups:g.add_child(cup)
  for w in g.walker:g.umbrellas.prepare(w)
  g.routines.setup(g)
  g.chaya.setup(g)
  g.waiter.setup(g)
  g.tea_service.setup(g)
  g.hunger.setup(g)
  g.cafe.setup(g)
  g.routines.tick(g)
  var expected={355.:{"Suma":"idli"},395.:{"Mary":"dosa","Suma":"idli"},740.:{"Mary":"meals","Suma":"meals"},940.:{"Mary":"pazhampori","Suma":"unda","Unni":"banana","Latha":"banana"}}[t]
  var meals={}
  var resumed={}
  var stock=g.cafe.stock.duplicate()
  var door=false
  var early=false
  var hand=false
  var low=5.
  var overlap=false
  var queued=false
  var z=g.hunger
  var first=g.actor.position
  # During lunch, a player keeps the front seat after finishing a meal.
  if t==740.:
   g.cafe.seated=true
   g.cafe.phase="more"
   g.actor.position=g.cafe_layout.seats[0].pos
   g.hero.root.position=g.cafe_layout.seats[0].seatTop
  for i in range(3850 if t==940. else 2210):
   g.mins+=DT*.24
   g.game_time+=DT
   if t==355.:
    g.actor.position=g.cafe_layout.customer_route[6] if g.game_time<63. else first
    g.hero.root.position=g.actor.position
   g.routines.tick(g)
   g.walk_people(DT)
   for w in g.walker:g.umbrellas.tick_walker(g,w,DT)
   z.tick(g,DT)
   g.tea_service.tick(g,DT)
   g.waiter.tick(g,DT)
   g.cafe.tick(g,DT)
   if t==355. and g.game_time<63.:
    queued=queued or not z.queue.is_empty()
    early=early or not z.guest.is_empty()
   if z.guest:
    var w=z.guest
    var m=w.m
    var point=m.root.global_position
    low=minf(low,point.distance_to(g.cast[1].root.position))
    if w.meal_stage in ["enter","exit"]:
     if point.distance_to(g.cafe_layout.customer_route[6])<.11:door=true
     for shape in g.walls.get_children():
      var d=(point-shape.position).abs()-shape.shape.size*.5
      if shape.position.y+shape.shape.size.y*.5>.4 and d.x<.22 and d.z<.22:overlap=true
    if w.meal_stage=="eat":
     hand=hand or g.cafe.visitor.in_hand
     early=early or w.hunger<60. or not Jobs.describe(g,w).current.begins_with("Eating")
    if w.meal_stage=="rest" and w.ate!="" and w.hunger<60.:
     meals[w.who]=w.ate
   for w in g.routines.regulars:
    if meals.has(w.who) and not w.working and w.get("meal_stage","")=="":resumed[w.who]=w.ate
   if resumed.size()>=expected.size():break
  if t==740.:check(g.cafe.phase=="more" and meals.size()==2,"Both lunch guests can eat while a player lingers at their table")
  check(meals==expected,"Time-specific order list at %s %s"%[t,meals])
  check(resumed==expected,"Diners walk back to work")
  check(door and not overlap and low>.57,"Guests follow the door route, clear walls and waiter")
  check(not early and hand,"Actual eating precedes satiety and shows in journal")
  check(not z.aisle_busy and z.guest.is_empty() and z.queue.is_empty(),"Aisle and bench release")
  if t==355.:check(queued,"Customer waits for the player to move")
  if t==940.:
   check(g.cafe.stock.banana==stock.banana-2 and g.cafe.stock.unda==stock.unda-1,"Jar and fruit stock match orders")
   check(g.flags.last_meals.size()==9,"Local walkers eat at the shop or take food breaks")
  var w=g.routines.regulars[5]
  var meal=w.next_meal
  w.meal_day=-1
  check(not z._need(g,w) and w.next_meal==meal,"Restored meal time prevents repeat orders")
  g.free()
  await process_frame
 print("Hunger checks ",passes+failures," failures ",failures)
 quit(int(failures>0))
