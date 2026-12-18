extends SceneTree
# godot --headless --script res://waiter_checks.gd
# Use the real staff rig, furniture colliders, stocks and tea vessels.
class Trial extends "res://cast.gd":
 var mode="foot"
 var muted=true
 var board={}
 var hero
 var chaya=preload("res://chaya.gd").new()
 var contacts=preload("res://foley.gd").new()
 var waiter=preload("res://waiter.gd").new()
 var warnings=0
 func message(_t,_seconds):warnings+=1

var g
var w
var m
var q
var food=preload("res://refreshments.gd").new()
var walls=[]
var hits={}
var passes=0
var failures=0
var peak=0.
var dt=1./30.

func _init():call_deferred("go")
func check(ok,label):
 if ok:passes+=1
 else:
  printerr("FAIL ",label)
  failures+=1

func go():
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=19840614
 g.environment()
 g.grade()
 g.walls=StaticBody3D.new()
 g.floor_forms=StaticBody3D.new()
 g.add_child(g.walls)
 g.add_child(g.floor_forms)
 g.house(-9.,5.,PI/2,g.teal,"CHAYA")
 g.hero=g.person(Vector3(5.,0.,0.),g.ivory,g.teal)
 m=g.person(Vector3(-6.34,.32,5.),g.ivory,g.teal,0,false,-PI/2)
 g.chaya.setup(g)
 q=g.cafe_layout
 w=g.waiter
 w.setup(g)
 for shape in g.walls.get_children():
  if shape is CollisionShape3D and shape.shape is BoxShape3D and not shape.disabled:
   walls.append([shape.position,shape.shape.size*.5])
 for j in 106:tick()
 check(w.cloth.visible,"Rajan wipes during a lull")
 g.chaya.begin(g,false)
 tick()
 check(not w.call_table(g,0) and not w.cloth.visible,"Kettle takes precedence")
 for j in 350:tick()
 check(g.chaya.error<.002,"Tea-pulling still reaches both glasses")
 g.chaya.cancel(g)
 var door=w._at(2.64,1.13)
 g.hero.root.position=door
 w.call_table(g,0)
 for j in 160:tick()
 check(w.blocked>0. and m.root.position.distance_to(door)>=.538 and g.warnings==1,"Yields to a player in the door")
 g.hero.root.position=q.seats[0].pos
 arrive("asking")
 w.go_back(g)
 arrive("idle")
 # Test the two table approaches, standing orders, each jar and fruit.
 # Sample both a full and a nearly depleted banana bunch.
 for index in [-1,0,1]:
  if index==1:dt=.08
  g.hero.root.position=q.seats[0].pos if index==0 else w._at(-.14,3.89)
  for id in ["chaya","dosa","pazhampori","banana","biscuit","murukku","unda"]:
   if index>=0:
    w.call_table(g,index)
    arrive("asking")
    for j in 16:tick()
   if id in ["dosa","pazhampori"]:
    w.prepare(g,id)
    arrive("kitchen")
    for j in int(1.86/dt):tick()
   else:
    w.go_back(g)
    arrive("idle")
    if id!="chaya":
     for d in q.displays:
      if d.id==id:food.set_stock(d.node,6 if index<0 else 1+index*3)
     w.select_display(g,id)
     arrive("stock")
     if id!="banana":check(w.lid and w.lid.position.y>.06,id+" lid lifted")
   var model=food.make(g,id)
   model.hide()
   var target=w._at(-.14,3.39,.861) if index<0 else q.seats[index].plate
   if index<0:w.counter(g,model,target)
   else:w.serve(g,index,model)
   arrive("arrived")
   check(model.visible and model.global_position.distance_to(target+Vector3.UP*w.TRAY_HEIGHT)<.0001,id+" resting on the serving tray")
   w.go_back(g)
   arrive("idle")
   model.free()
   tick()
   check(w.served.is_empty() and m.root.position.distance_to(w.home)<.0001,"Clears tray and returns to kettle")
 check(peak<.002,"Wrist targets within 2 mm. Max was "+str(peak))
 check(hits.is_empty(),"Body and tray clear the furniture and display jars "+str(hits))
 print("Waiter checks ",passes," passed, ",failures," failed. Peak wrist error in metres ",peak)
 quit(1 if failures>0 else 0)

func tick():
 g.pose(m,dt,0.)
 g.small_motion(m,dt)
 g.finish_clothes(m)
 g.chaya.tick(g,dt)
 w.tick(g,dt)
 peak=maxf(peak,w.grip_error)
 probe(m.root.position,.232,1.72,w.state)
 if w.tray:
  var p=w.tray.position
  probe(p+Vector3.UP*.012,.171,.16,w.state+" tray")
  for d in q.displays:
   if d.id=="banana":continue
   var v=p-d.node.global_position
   if v.y<.33 and Vector2(v.x,v.z).length()<.28:hits[d.id+w.state]=p

func probe(p,r,h,s):
 for shape in walls:
  var c=shape[0]
  var d=shape[1]
  if c.y+d.y<p.y+.005 or c.y-d.y>p.y+h:continue
  var diff=(p-c).abs()-d
  if Vector2(maxf(diff.x,0.),maxf(diff.z,0.)).length_squared()<r*r:hits[s+str(c)]=p

func arrive(target):
 for j in int(20./dt):
  if w.state==target:break
  tick()
 check(w.state==target,"Expected "+target+" got "+w.state)
