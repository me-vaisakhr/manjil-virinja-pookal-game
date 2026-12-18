extends SceneTree
# godot --headless --path . --script res://foot_detour_checks.gd
const Detour=preload("res://foot_detour.gd")
const Life=preload("res://district_life.gd")
const Jobs=preload("res://pedestrian_jobs.gd")
const DT=.04
const X=-132.267

class Trial extends "res://cast.gd":
 var actor=Node3D.new()
 var day=3
 var mins=1017.
 var raining=false
 var traffic_brain=preload("res://traffic_brain.gd").new()
 func pose(_model,_dt,_speed,_mode=0):pass

var failures=0
func check(ok,label):
 if not ok:
  failures+=1
  printerr("FAIL ",label)

func _init():call_deferred("run")

func trial():
 var g=Trial.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 return g

func add_vehicle(g,pos,angle,h,speed):
 var v=Node3D.new()
 g.add_child(v)
 v.position=pos
 v.rotation.y=angle
 return g.traffic_brain.add(v,h,speed,0.,false,true,"jeep")

func district(side,dir,angle,speed=0.,sealed=false):
 var g=trial()
 var life=Life.new()
 var path=Curve3D.new()
 var centre=g.path_z(X)
 for i in 31:
  var x=X+dir*(i-8.)
  var z=g.path_z(x)+side*4.55
  path.add_point(Vector3(x,g.surface_height(x,z)+.018,z))
 var origin=path.sample_baked(0.)
 var body=Node3D.new()
 g.add_child(body)
 body.position=origin
 var w={"m":{"root":body},"who":"Thomas","regional":true,"speed":1.22,"path":path,"blocked":0.,"delay":0.,"phase":0.,"period":31.,"tasks":[{"start":0.,"from":0.,"dist":30.,"arrival":30./1.22,"finish":31.}]}
 g.walker=[w]
 g.actor.position=Vector3(X,0,centre+side*3.336)
 g.actor.position.y=g.surface_height(X,g.actor.position.z)
 var jeep=add_vehicle(g,Vector3(X,0,centre+side*5.65),angle,Vector2(.91,1.83),speed)
 if sealed:g.solid(X,centre+side*8.,.5,9.)
 var probe=preload("res://wheel_contact.gd").new()
 probe.g=g
 probe._map()
 life.present=[w]
 life.timer=999.
 life.last=g.actor.position
 var safe=true
 var walking=false
 var bypass=false
 var guard=null
 var paused=0
 for i in 450:
  # A bystander enters a planned corner. Give way, then resume the job.
  if w.has("bypass") and paused<12:
   if not guard:
    guard=Node3D.new()
    g.add_child(guard)
    g.walker.append({"m":{"root":guard}})
    var q=Detour.flat(body.position).move_toward(w.bypass.points[0],.48)
    guard.position=Vector3(q.x,body.position.y,q.y)
   paused+=1
  elif guard:guard.visible=false
  var previous=body.position
  life.tick(g,DT)
  var p=body.position
  if guard and guard.visible and p!=previous:safe=false
  if Detour.gap(Detour.flat(p),jeep)<.301 or g.road_distance(p.x,p.z)<3.12 or Detour.flat(p-previous).length()>w.speed*DT+.003:safe=false
  if w.has("bypass"):bypass=true
  if (p.x-X)*dir>4.5:
   walking=true
   break
 var label="Verge %s direction %s yaw %s speed %s sealed %s final %s"%[side,dir,angle,speed,sealed,body.position]
 check(safe,label+" continuous and clear")
 check((bypass and walking) if speed==0. and not sealed else (not walking and not bypass),label+" correct pass or wait")
 g.free()

func local():
 var g=trial()
 g.actor.position=Vector3(-30.,0.,0.)
 var body=Node3D.new()
 g.add_child(body)
 var w={"m":{"root":body,"profile":{"child":false}},"who":"Sasi","speed":1.16,"delay":0.,"working":false,"index":0,"next":1,"west":false,"plan":[{"act":"look"},{"act":"look"}],"route":[Jobs._east(g,17.),Jobs._east(g,1.)]}
 g.walker=[w]
 body.position=w.route[0]
 var car=add_vehicle(g,Jobs._east(g,10.),.32,Vector2(.91,1.83),0.)
 var safe=true
 var bypass=false
 for i in 480:
  var old=body.position
  g._step_local(w,w.m,body,DT)
  if w.has("bypass"):bypass=true
  if Detour.gap(Detour.flat(body.position),car)<.301 or Detour.flat(body.position-old).length()>w.speed*DT+.003:safe=false
  if body.position.z<3.:break
 check(safe and bypass and body.position.z<3.,"local Sasi passes jeep and keeps original job at "+str(body.position))
 g.free()

func run():
 for side in [-1.,1.]:
  for dir in [-1.,1.]:
   for angle in [PI,.45,1.57]:district(side,dir,angle)
 district(-1.,1.,0.,3.)
 district(-1.,1.,0.,0.,true)
 local()
 print("Pedestrian detour checks, failures ",failures)
 quit(1 if failures else 0)
