extends SceneTree

class Street extends "res://cast.gd":
 var bazaar=preload("res://bazaar.gd").new()
 var actor=Node3D.new()
 var cam=Camera3D.new()
 var mins=660.
 var game_time=0.
 func surface_height(_x,_z):return 0.

func _initialize():
 run.call_deferred()

func advance(g,time,steps=12):
 g.mins=time
 for i in steps:
  g.game_time+=1./30.
  g.bazaar.tick(g)

func run():
 var g=Street.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.add_child(g.cam)
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 var b=g.bazaar
 var journal=preload("res://workday.gd").new()
 var state=g.rng.state
 b.setup(g)
 await physics_frame
 assert(g.cast.is_empty() and state==g.rng.state)
 var lunches={}
 for id in b.sites:
  var s=b.sites[id]
  var start=b.ROW[id][3]*60
  var end=b.ROW[id][4]*60
  var meal=b.JOB[id][0]
  lunches[meal]=true
  g.actor.position=s.point-Vector3.BACK*4.
  g.cam.position=g.actor.position+Vector3.UP*1.6
  g.cam.look_at(s.keeper.root.global_position+Vector3.UP*1.37)
  advance(g,start)
  assert(b.describe(id,start).current==b.JOB[id][2] and s.prop.visible)
  advance(g,start+6)
  assert(b.describe(id,start+6).current==b.JOB[id][3] and s.prop.mesh==s.stock_piece)
  advance(g,meal)
  assert(b.describe(id,meal).current=="Lunch break" and s.prop.mesh==b._meal)
  journal.candidate={}
  journal.best=INF
  journal.consider(g,"keeper",id,b.JOB[id][1],s.keeper.root,1.37,17.)
  assert(journal.candidate.get("subject")==id)
  assert(journal.describe(g,journal.candidate).current=="Lunch break")
  var high=0.
  var low=INF
  for frame in 90:
   advance(g,meal,2)
   var h=s.keeper.hands[1].global_position.y
   high=maxf(high,h)
   low=minf(low,h)
  assert(high-low>.23)
  g.actor.position=s.point
  advance(g,meal+1)
  assert(s.open and not s.prop.visible and b.describe(id,meal+1).current=="Serve a customer")
  g.actor.position=s.point-Vector3.BACK*4.
  advance(g,meal+2)
  assert(s.prop.visible and b.describe(id,meal+2).current=="Lunch break")
  advance(g,end-1)
  assert(s.prop.mesh==b._notes and b.describe(id,end-1).next=="Close the shutters")
  advance(g,end)
  assert(not s.open and s.shutter.visible and not s.keeper.root.visible)
  advance(g,start+1440)
  assert(s.open and s.keeper.root.visible and s.prop.mesh==s.stock_piece)
 assert(lunches.size()==8)
 print("PASS eight bazaar workdays, animated lunches, customer priority, Follow, closing and reopening")
 quit()
