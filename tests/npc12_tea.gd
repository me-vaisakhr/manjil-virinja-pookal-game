extends SceneTree
# Run the same West Bazaar shift at game-tick and slower phone frame rates.
class Street extends "res://cast.gd":
 var bazaar=preload("res://bazaar.gd").new()
 var actor=Node3D.new()
 var cam=Camera3D.new()
 var shops=preload("res://shop_hours.gd").new()
 var cafe=preload("res://cafe.gd").new()
 var waiter=preload("res://waiter.gd").new()
 var mode="foot"
 var mins=650.
 var game_time=0.
 func surface_height(_x,_z):return 0.

var errors={}
var g


func _initialize():run.call_deferred()
func check(ok,why):
 if not ok:errors[why]=true

func shift(dt):
 var c=g.cafe
 var s=c.stall
 var m=s.keeper
 g.mins=650.
 g.actor.position=s.point-Vector3.BACK*2.7
 var pours=0
 var flowing=false
 var max_height=0.
 var previous_error=0.
 for n in int(7./dt):
  g.game_time+=dt
  s.tick(g,dt)
  var p=s.pull
  if p.stream.visible and not flowing:pours+=1
  flowing=p.stream.visible
  if flowing:
   check(p.stream.mesh and p.stream.visible and p.busy,"empty stream")
   check(p.airborne>0.,"no tea in flight")
   for i in 2:
    check(p.cups[i].grip.visible and not m.hands[i].visible,"double hands")
   max_height=maxf(max_height,absf(p.cups[1].node.position.y-p.cups[0].node.position.y))
  if p.error>previous_error+.001:
   print("Contact gap ",p.error," at ",s.work_time)
   previous_error=p.error
  check(absf(p.ml[0]+p.ml[1]+p.airborne-150.)<.001,"lost tea")
 check(pours==2 and max_height>.5,"expected two high pours")
 check(not s.pull.busy and not flowing and s.pull.ml[0]==150.,"return cycle")
 check(s.pull.error<.004,"wrist contact")
 for i in 2:
  check(m.hands[i].visible and not s.pull.cups[i].grip.visible,"missing resting hand")
  check(absf(s.shell.to_local(s.pull.cups[i].node.global_position).y-.761)<.001,"glass off counter")
 print("dt ",dt," pours ",pours," height ",max_height," max wrist gap ",s.pull.error)
 # Re-enter the area and sit while tea is in flight.
 g.actor.position=s.point+Vector3.RIGHT*17.
 s.tick(g,dt)
 check(not s.pull.board.visible,"offscreen work")
 g.actor.position=s.point-Vector3.BACK*2.7
 for n in int(2.3/dt):s.tick(g,dt)
 check(s.pull.stream.visible,"resume")
 c.seated=true
 c.table=s.seats[0]
 c.phase="pour_stall"
 c.customer={"model":Node3D.new()}
 g.add_child(c.customer.model)
 c.elapsed=.86
 s.tick(g,dt)
 check(not s.pull.busy and not s.pull.stream.visible,"service failed to interrupt")
 check(c.customer.model.global_position.distance_to(c.table.plate)<.25,"handover interrupted")
 check(m.hands[0].visible and m.hands[1].visible,"hands unavailable")
 c.customer.model.free()
 c.seated=false
 g.mins=1350.
 s.tick(g,dt)
 check(not s.pull.board.visible and not m.root.visible,"work after closing")

func run():
 g=Street.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.add_child(g.cam)
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 g.cafe.stall.setup(g)
 await physics_frame
 for rate in [48.,15.]:shift(1./rate)
 for label in errors:printerr("FAIL ",label)
 print("H12 tea stall failures ",errors.size())
 g.free()
 quit(int(not errors.is_empty()))
