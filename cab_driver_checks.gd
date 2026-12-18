extends RefCounted
const Driver=preload("res://cab_driver.gd")
const Fleet=preload("res://fleet.gd")

# Run against separate instances so the checks also exercise the ownership
# boundary between parked, displayed, NPC and player-controlled machines.
static func run(g):
 var cab=Driver.new()
 var count=g.cast.size()
 for key in Driver.SCALE:
  var art=Fleet.mount(g,key)
  art.transform=Transform3D(Basis.from_euler(Vector3(.08,-.47,-.034)),Vector3(3.,2.,-7.))
  var factory=art.get_node("Body/alloy").mesh
  var steering=art.get_node_or_null("Steering")
  var rest=steering.transform if steering else Transform3D.IDENTITY
  cab.setup(g,key,art)
  var name0=key+" cab "
  var initial=cab.eye
  var rig=cab.m
  var rig_ok=art.get_node("Driver").visible==false and not art.get_node("DriverChest").visible and not art.get_node("DriverHead").visible and rig.root.visible
  g.check(rig_ok and g.cast.size()==count,name0+"player replaces driver without duplicating pedestrian")
  var clear=true
  var contact=true
  var planted=true
  var last
  var travel=.0
  for n in 33:
   var t=float(n)/32.
   var dyn={"speed":8.-4.*t,"steer":.62*(2.*t-1.),"braking":n>=19,"roll":.07*sin(6.*t)}
   cab.tick(.05,dyn,n%2==0)
   if last!=null:travel+=cab.grip_points[0].distance_to(last)
   last=cab.grip_points[0]
   var top=art.to_local(rig.head.to_global(Vector3.UP*.355))
   var limit={"privatebus":2.377,"bus":2.698,"taxi":1.095,"saloon":1.07,"matador":1.457,"auto":1.15,"pinkauto":1.15}.get(key,1.868)
   clear=clear and top.y<limit and rig.head.visible==(n%2==1) and cab.eye.y<top.y and cab.eye.y>cab.seat.y+.55
   var hip=art.to_local(rig.hips.global_position)
   planted=planted and absf(hip.y-cab.seat.y-.101*cab.size0)<.002 and absf(hip.x-cab.seat.x)<.002
   for i in 2:
    var target=art.to_global(cab.grip_points[i])
    var hand=cab.grip_mesh[i]
    contact=contact and hand.global_position.distance_to(target)<.001
    var rim=cab.wheel.to_local(hand.global_position)
    if cab.bars:
     contact=contact and cab.inserts.size()==2 and absf(absf(rim.x)-.170)<.001 and absf(rim.z+cab._sweep(rim.x))<.001
    else:
     contact=contact and absf(rim.length()-cab.radius)<.001 and absf(rim.dot(Vector3.RIGHT.cross(cab.RAKE)))<.001
    var wrist=hand.to_global(Vector3(0.,.040 if cab.bars else .031,-.054))
    contact=contact and wrist.distance_to(rig.fore[i].to_global(Vector3.DOWN*.23))<.001 and absf(rig.fore[i].global_basis.y.length()/cab.size0-1.)<.10
  g.check(clear and planted and cab.eye.distance_to(initial)>.002,name0+"seat, roof and moving cockpit eye")
  g.check(contact and travel>.05,name0+"both wrists track the turning controls")
  cab.clear()
  var restored=art.get_node("DriverHead").visible and art.get_node("DriverChest").visible and art.get_node("Driver").visible and not art.has_node("AtWheel")
  restored=restored and art.get_node("Body/alloy").mesh==factory and not art.has_node("Handlebar")
  if steering:restored=restored and steering.transform.is_equal_approx(rest)
  g.check(restored,name0+"original driver and steering geometry restored")
  art.free()
