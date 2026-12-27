extends SceneTree
# Exercise the wheels and live ox rig over the same uneven road
# mesh as gameplay, including the western shoulders and bridge ramps.
const Cart=preload("res://bullock_cart.gd")
const Road=preload("res://cart_route.gd")
var failures={}
func check(ok,label):
 if not ok:failures[label]=failures.get(label,0)+1
func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.set_process(false)
 var route=Road.new()
 route.build(g)
 var team=Cart.new()
 var cart=team.build(g,g)
 check(not team.on_road,"local market does not sample the road")
 team.on_road=true
 var max_wheel=0.
 var max_foot=0.
 var max_swing=0.
 var planted=0
 var slope=0.
 var samples=ceili(route.length/.125)
 for i in range(samples+1):
  var d=minf(route.length,i*.125)
  cart.transform=route.pose(g,d)
  slope=maxf(slope,absf(cart.basis.z.y))
  team.animate(.1,1.25,true)
  for wheel in team.wheels:
   var rim=wheel.global_position-cart.global_basis.y*Cart.RADIUS
   max_wheel=maxf(max_wheel,absf(g.tyre_height(rim.x,rim.z)-rim.y))
  for ox in team.oxen:
   var down=0
   for leg in ox.legs:
    var sole=leg.foot.to_global(Vector3.DOWN*.1)
    var clearance=sole.y-g.tyre_height(sole.x,sole.z)
    if absf(leg.foot.rotation.x)<.00001 and clearance<.05:
     max_foot=maxf(max_foot,absf(clearance))
     down+=1
     planted+=1
    max_swing=maxf(max_swing,clearance)
    check(clearance>-.003,"buried hoof")
   check(down>=2,"stance contacts missing")
 check(slope>.18 and samples>2500,"both ramps and village road covered")
 check(max_wheel<.011,"tyre contact")
 check(max_foot<.001 and planted>=4*samples,"stance error")
 check(max_swing>.09 and max_swing<.152,"swing lift")
 print("H10 road samples ",samples+1,", planted hooves ",planted,", max errors in metres: wheel ",max_wheel,", hoof ",max_foot,", swing ",max_swing,", failures ",failures)
 quit(int(not failures.is_empty()))
