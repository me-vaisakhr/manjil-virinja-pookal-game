extends SceneTree
# Run headless without loading the full game or touching the player's save.
class Roads extends "res://country.gd":
 var mode="foot"
 var task="TEA RUN"
 var tea=false
 var pos=Vector3(-132.267,0.,-12.487)
 var goal_pos=Vector3(-9.,0.,5.)
 var passengers=Lift.new()
 var hailed=null
 var stalls={"guided":"","tracking":null}
 var show_map=false
 var jeep=Node3D.new()

class Lift:
 var selected=-1
 var riders=[{"home":Vector3(3.,0.,6.)}]
 var chosen=null
 var reached=false
 func at_school(_r):
  return reached

var failures=0
func verify(ok,label):
 if not ok:
  push_error(label)
  failures+=1
 else:print("OK ",label)

func _initialize():
 call_deferred("run")

func run():
 var g=Roads.new()
 root.add_child(g)
 g.add_child(g.jeep)
 g.grade()
 var a=preload("res://atlas.gd").new()
 a.g=g
 var nav=a.navigator
 var graph=a.route
 var successful=0
 for district in g.districts:
  for other in g.districts:
   if district==other:continue
   graph.plot(g,district[1],other[1])
   if not graph.route.is_empty() and graph.offroad<8.:successful+=1
 verify(successful==56,"all 56 district pairs")
 nav.refresh(a,false)
 verify(nav.label=="Chayakada","tea run guidance")
 a.choose(Vector2(-450,-7),"Map pin")
 g.passengers.selected=0
 nav.refresh(a,false)
 verify(nav.destination==Vector2(3.,6.),"G traces Balan at the banyan before pickup")
 g.passengers.selected=-1
 var gate=Vector3(g.road(-33.)-3.35,0.,-33.)
 g.passengers.chosen={"kind":"jeep","dest":gate}
 g.jeep.position=g.pos
 nav.refresh(a,false)
 verify(nav.label=="Balan’s jeep" and nav.arrived,"on foot return to jeep")
 g.mode="jeep"
 nav.refresh(a,false)
 print(nav.cue)
 verify(nav.label=="School gate" and nav.cue.begins_with("Left in 13"),"stale pin is superseded by Balan route")
 verify(nav.signs.visible and nav.signs.multimesh.visible_instance_count>3,"route visible as one draw")
 var first=graph.route[0]
 g.pos=Vector3(20.,0.,-11.)
 nav.refresh(a,false)
 verify(graph.route[0].distance_to(first)>130. and nav.heading.x<0. and nav.cue.begins_with("Right"),"missed school turn replots the way back")
 g.pos=Vector3(12.,0.,-11.)
 a.choose(Vector2(112,-11),"East")
 nav.refresh(a,false)
 verify(nav.label=="East" and nav.heading.x>0.,"fresh map pin overrides automatic guidance")
 var deck=0
 # The headless dummy renderer does not retain MultiMesh transforms.
 for i in range(1,graph.route.size()-1):
  if (graph.route.size()-i)%2:continue
  var tf=nav.chevron(g,graph,i)
  var p=tf.origin
  if g.crossing_at(p.x,p.z) and absf(p.y-g.DECK-.063)<.0002 and -tf.basis.z.x>.95 and p.z< -11.:deck+=1
 verify(deck>=2,"left lane arrows point east over the deck")
 a.clear_pin()
 nav.refresh(a,false)
 verify(nav.label=="School gate","clear pin restores mission")
 g.pos=gate
 g.passengers.reached=true
 nav.refresh(a,false)
 verify(nav.arrived and not nav.visible_hint and not nav.signs.visible,"drop off clears navigation")
 g.mode="foot"
 g.passengers.chosen=null
 g.task="AT HOME"
 nav.refresh(a,false)
 verify(graph.route.is_empty() and not nav.visible_hint,"no errand or pin leaves no path")
 a.free()
 g.free()
 quit(failures)
