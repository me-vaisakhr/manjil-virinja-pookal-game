extends SceneTree
const Solver=preload("res://walker_space.gd")
const Identity=preload("res://identity.gd")
class Trial extends "res://cast.gd":
 var actor=Node3D.new()
 var hero={}
 var mode="foot"
 var board={}
 func surface_height(_x,_z):return 0.

var problems={}
var samples=0
var min_pair=INF
var min_player=INF
var peak_step=0.
var drift=0.
func _initialize():run.call_deferred()

func check(ok,label):
 if not ok:problems[label]=true

func trial(g,people,rate,player,reverse):
 var dt=1./rate
 var solver=Solver.new()
 var rows=[]
 g.actor.position=Vector3.ZERO if player else Vector3(7.,0.,-4.)
 for j in (1 if player else 2):
  var m=people[j]
  m.phase=.24+.5*j
  m.erase("footwork")
  rows.append({"root":m.root,"model":m,"mobile":true,"child":false})
 if reverse:rows.reverse()
 var old=[null,null]
 var prior=[null,null]
 for i in range(-3*rate,3*rate):
  var time=i*dt
  for j in rows.size():
   var m=people[j]
   m.root.position=Vector3(0.,0.,(2*j-1)*time*1.18)
   m.root.rotation=Vector3(0.,PI*j,0.)
   g.pose(m,dt,1.18)
   g.finish_clothes(m)
  solver.resolve(g,rows,dt)
  var a=people[0].root.position
  if player:min_player=minf(min_player,a.length())
  else:min_pair=minf(min_pair,a.distance_to(people[1].root.position))
  for j in rows.size():
   var m=people[j]
   var p=m.root.position
   if old[j]!=null:peak_step=maxf(peak_step,p.distance_to(old[j])/dt)
   if i==-rate/2:check(absf(p.x)>.45,"late warning")
   if i==0:check(p.x*(2*j-1)>.55,"wrong shoulder or no arc")
   if i==2*rate:check(absf(p.x)<.02,"offset leaked into the next leg")
   check(m.body.transform.is_finite(),"unstable body")
   # Feet at unchanged pitch during mid-stance should remain close to
   # their last patch of ground as the torso moves into the next lane.
   var anchors=[]
   for k in 2:
    var held=m.footwork.stance[k] and absf(m.footwork.pitch[k])<.01
    var pos=m.feet[k].global_position if held else null
    if pos!=null and prior[j]!=null and prior[j][k]!=null:
     drift=maxf(drift,pos.distance_to(prior[j][k]))
    anchors.append(pos)
   prior[j]=anchors
   old[j]=p
   samples+=1
 solver.resolve(g,[],dt)
 check(solver.tracks.is_empty(),"retired track")

func slow_approach(g,m):
 var solver=Solver.new()
 var rows=[{"root":m.root,"model":m,"mobile":true,"child":false}]
 g.actor.position=Vector3.ZERO
 m.stride=0.
 m.erase("footwork")
 m.head.rotation=Vector3.ZERO
 for i in 120:
  m.root.position=Vector3(0.,0.,1.8-i*.18/60.)
  g.pose(m,1./60.,.18)
  solver.resolve(g,rows,1./60.)
  check(absf(m.head.rotation.y)<.48,"neck twist during a slow approach")
 check(absf(m.root.position.x)>.6,"slow approach never yielded")

func run():
 var g=Trial.new()
 root.add_child(g)
 g.add_child(g.actor)
 var people=[]
 for j in 2:
  var p=Identity.preset([0,5][j])
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,PI*j,p)
  m.pedestrian=true
  people.append(m)
 g.cast.clear()
 for rate in [24,60]:
  trial(g,people,rate,false,false)
  trial(g,people,rate,false,true)
  trial(g,people,rate,true,false)
 check(min_pair>1.12,"mutual pass clearance")
 check(min_player>.96,"stationary player clearance")
 check(peak_step<1.84,"speed spike")
 check(drift<.025,"planted foot drift")
 slow_approach(g,people[0])
 var fixed=people[1].root
 var unchanged=fixed.global_transform
 Solver.new().resolve(g,[{"root":fixed,"model":people[1],"mobile":false,"child":false}],.05)
 check(fixed.global_transform==unchanged,"fixed actor displaced")
 print("H8 space ",samples," samples, closest pair ",min_pair," m, player ",min_player," m, peak ",peak_step," m/s, mid-stance motion ",drift," m")
 for item in problems:printerr("FAIL ",item)
 g.free()
 quit(int(not problems.is_empty()))
