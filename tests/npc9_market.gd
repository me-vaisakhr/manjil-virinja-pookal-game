extends SceneTree
# Run real keeper ticks against each counter. Neither clock advancement
# nor the player opening a menu is required to see the arrival signal.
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
const DT=1./30.

func _initialize():run.call_deferred()
func check(ok,why):
 if not ok:errors[why]=true

func market(id):
 var s=g.bazaar.sites[id]
 var m=s.keeper
 var position=m.root.global_position
 var beats=0
 var voice=0
 var raised=false
 var highest=0.
 var sample_frames=0
 g.actor.position=s.point-Vector3.BACK*4.
 for i in 55:
  g.game_time+=DT
  g.bazaar.tick(g)
 check(s.prop.visible,"missing work at "+id)
 g.actor.position=s.point
 for n in 159:
  g.game_time+=DT
  g.bazaar.tick(g)
  var wrist=m.body.to_local(m.hands[0].global_position)
  var high=wrist.y>(1.31 if id=="produce" else 1.156)
  if high and not raised:beats+=1
  raised=high
  highest=maxf(highest,wrist.y)
  if m.nuance.mouth>.1:voice+=1
  if n>9:check(not s.prop.visible,"two props at "+id)
  if n>113:check(wrist.y<.9,"return to idle at "+id)
  check(m.root.global_position.is_equal_approx(position),"keeper slid at "+id)
  if id!="produce" or not s.has("sample") or not s.sample.visible:continue
  sample_frames+=1
  var palm=m.hands[0]
  var centre=palm.to_local(s.sample.global_position)
  # Test the lower skin of the fruit against the palm surface, not the
  # centre of its bounds, which includes a stem above the mango.
  var bottom=s.sample.global_position+Vector3.UP*s.sample.mesh.get_aabb().position.y*m.root.global_basis.get_scale().x
  var surface=-INF
  var vertices=palm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  for i in 240:
   var skin=palm.to_global(vertices[i])
   if Vector2(skin.x-bottom.x,skin.z-bottom.z).length()<.028:
    surface=maxf(surface,skin.y)
  check(absf(bottom.y-surface)<.006 and absf(centre.y+.077)<.002,"mango contact")
  check(palm.global_basis.x.normalized().dot(Vector3.UP)>.95,"mango balanced on palm")
  check(s.sample.mesh==s.stock_piece,"stock geometry")
 check(beats==1,"multiple offers or no offer at "+id)
 check(voice>6,"silent keeper at "+id)
 if id=="produce":
  check(sample_frames>50 and not s.sample.visible,"mango never offered or never returned")
  print("Mango supported for ",sample_frames," frames, wrist peak ",highest)
  # Briefly leaving the approach region must not restart the display.
  g.actor.position=s.point-Vector3.BACK*4.
  g.game_time+=DT
  g.bazaar.tick(g)
  g.actor.position=s.point
  for n in 50:
   g.game_time+=DT
   g.bazaar.tick(g)
   check(not s.sample.visible,"repeated display on threshold")
  g.actor.position=s.point-Vector3.BACK*4.
  for n in 49:
   g.game_time+=DT
   g.bazaar.tick(g)
  g.actor.position=s.point
  for n in 41:
   g.game_time+=DT
   g.bazaar.tick(g)
  check(s.sample.visible,"new customer was ignored")
  g.mins=1250.
  g.game_time+=DT
  g.bazaar.tick(g)
  check(not s.sample.visible and not m.root.visible,"closed shop still serving")
  g.mins=650.

func tea():
 var s=g.cafe.stall
 s.setup(g)
 var m=s.keeper
 for side in [-1.,1.]:
  g.actor.position=s.point+Vector3.RIGHT*side*.61
  var waves=0
  var lifted=false
  var i=1 if side>0. else 0
  for n in 128:
   s.tick(g,DT)
   var seat=m.body.to_local(m.hands[i].global_position)
   var other=m.body.to_local(m.hands[1-i].global_position)
   if n==23:check(seat.y>1.04 and absf(seat.x)>.39 and other.y<.86,"wrong bench")
   if n==54:check(other.y>1.18,"missing offer")
   if seat.y>1. and not lifted:waves+=1
   lifted=seat.y>1.
  check(waves==1,"tea stall invitation repeated")
  g.actor.position=s.point-Vector3.BACK*5.
  for n in 46:s.tick(g,DT)
 g.actor.position=s.point
 for n in 21:s.tick(g,DT)
 # The order takes over both hands during an invitation.
 var c=g.cafe
 c.seated=true
 c.table=s.seats[0]
 c.phase="pour_stall"
 c.customer={"model":Node3D.new()}
 g.add_child(c.customer.model)
 c.elapsed=.86
 s.tick(g,DT)
 check(m.body.to_local(m.hands[0].global_position).y<.9,"seat signal monopolises hand")
 check(c.customer.model.global_position.distance_to(c.table.plate)<.25,"service interrupted")
 c.seated=false
 g.mins=1350.
 s.tick(g,DT)
 check(not m.root.visible and s.arrival.is_empty(),"tea stall failed to close")

func run():
 g=Street.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.add_child(g.cam)
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 g.bazaar.setup(g)
 await physics_frame
 for id in g.bazaar.sites:market(id)
 tea()
 for label in errors:printerr("FAIL ",label)
 print("H9 eight keepers, market returns, both bench sides and service. Failures ",errors.size())
 g.free()
 quit(int(not errors.is_empty()))
