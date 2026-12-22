extends SceneTree

const Seats=preload("res://ferry_seats.gd")
const DT=1./15.
var g
var f
var errors=[]
var checks=0
var private_boat
var mid_save="user://ferry-regression.json"

func _initialize():run.call_deferred()

func check(ok,msg):
 checks+=1
 if not ok and msg not in errors:
  printerr("FAIL ",msg)
  errors.append(msg)

func land(i):
 g.leave_vehicle(Seats.entry(f,i)+Vector3.UP*.01)
 g.hero.root.position=g.pos
 g.update_prompt()

func ride(i,interrupt=false):
 land(i)
 check(g.active=="Ferry","Use at either jetty")
 g.interact()
 if g.dialogue!="":g.choose(0)
 check(g.mode=="ferry","Board with E or touch")
 var previous=g.pos
 var crossed=false
 var stored=false
 var landing=false
 var distance=0.
 var previous_boat=f.boat.position
 for j in 1300:
  f.tick(g,DT)
  g.update_prompt()
  g.update_goal()
  if g.mode!="ferry":break
  if f.phase=="cross":
   crossed=true
   distance+=f.boat.position.distance_to(previous_boat)
   check(g.pos.distance_to(f.boat.to_global(Seats.BOW))<.002,"Seated in bow")
   check(g.pos.distance_to(f.oarsman.root.global_position)>.96,"Space for oarsman")
   check(g.pos.distance_to(f.riders[f.active].m.root.global_position)>2.,"Stern reserved for commuter")
   check(f.oarsman.root.visible and f.riders[f.active].m.root.visible,"Crew visible")
   if not stored and f.age>5.:
    g.save_game(mid_save)
    var data=JSON.parse_string(FileAccess.get_file_as_string(mid_save))
    check(g.ferry_deck(data.x,data.z),"Dry save during crossing")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(mid_save))
    g.interact()
    check(g.mode=="ferry","No midstream dismount")
    if interrupt:g.weather_amount=1.
    stored=true
  previous_boat=f.boat.position
  if f.phase=="land":landing=true
  check(not g.swimming.wet,"No swimming on board")
  check(g.actor.position.distance_to(previous)<.49,"Smooth player transfer")
  previous=g.pos
 check(crossed and landing and distance>100.,"Long passage")
 check(g.mode=="foot" and f.bank==1-i and g.actor.position.distance_to(Seats.entry(f,1-i))<.1,"Walk off at destination")
 check(g.swimming.depth(g,g.actor.position)==0. and not g.swimming.wet,"Dry landing")
 check(g.canoe.transform==private_boat,"No interference with personal canoe")
 print("Ride from ",f.NAMES[i]," travelled ",distance," m")
 for j in 55:f.tick(g,DT)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.set_process(false)
 await physics_frame
 f=g.shuttle
 private_boat=g.canoe.transform
 g.mins=310.
 g.weather_amount=0.
 f.tick(g,DT)
 land(0)
 check(g.active=="Closed","No trips at night")
 g.mins=460.
 for i in 2:
  land(i)
  check(g.surface_height(g.pos.x,g.pos.z)==.12 and g.swimming.jump_target(g)==null,"Protected boarding lane")
 g.actor.position=f.boat.position+Vector3(.05,-1.,-.32)
 g.swimming.wet=true
 for j in 12:f.separate(g)
 check(not f.near_hull(g.actor.position,1.),"Swimmer separates from the hull")
 g.actor.position=f.berths[0]+Vector3(-1.21,-.53,.1)
 g.update_prompt()
 check(g.active=="Ferry" and g.prompt.begins_with("Climb"),"Climb from water")
 g.interact()
 check(not g.swimming.wet and g.active=="Ferry","Climb to planks")
 ride(0)
 ride(1,true)
 check(f.phase=="closed","Complete journey before storm stop")
 g.weather_amount=0.
 f.tick(g,DT)
 land(1)
 g.interact()
 check(g.dialogue!="","Can catch an inbound service")
 g.choose(1)
 check(g.mode=="foot","Can decline to wait")
 ride(1)
 land(0)
 g.interact()
 check(g.mode=="ferry","Board after return")
 g.rescue()
 check(g.mode=="foot" and not g.swimming.wet,"Recovery releases passenger")
 for j in 120:f.tick(g,DT)
 check(g.mode=="foot" and g.actor.position.distance_to(f.boat.position)>2.,"No reattachment")
 print("Ferry gameplay ",checks," checks, ",errors.size()," failures")
 quit(int(not errors.is_empty()))
