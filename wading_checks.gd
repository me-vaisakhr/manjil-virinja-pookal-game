extends RefCounted

const Flood=preload("res://wading.gd")
const Motor=preload("res://road_dynamics.gd")
const Contact=preload("res://wheel_contact.gd")
const Keys=["jeep","scooter","bullet","saloon","taxi","matador","auto","pinkauto","lorry","goods","classic","bus","privatebus"]

static func run(g):
 var largest=0.
 var clear=true
 var scene=g.get_world_3d().direct_space_state
 var dry=true
 for z in [0.,-56.25,78.,-218.3,258.,620.4,-608.]:
  var s=g.survey
  var j=s.rows.bsearch(z)-1
  for k in 2:
   var side=s.rims[k]
   var x=lerpf(side[j],side[j+1],(z-s.rows[j])/(s.rows[j+1]-s.rows[j]))
   var dir=1.-k*2.
   dry=dry and g.river_depth(x-dir*.08,z)==0.
   for width in [.5,1.8,2.6,4.1,5.45,6.03]:
    var p=Vector3(x+dir*width,0.,z)
    p.y=g.river_bed(p.x,p.z)
    var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.1,p-Vector3.UP*.1,1)
    var hit=scene.intersect_ray(ray)
    largest=maxf(largest,absf(hit.position.y-p.y) if hit else INF)
    if width<=.5 and g.river_depth(p.x,p.z)>0.:clear=false
    if width>=1.8 and absf(g.river_depth(p.x,p.z)+.225+p.y)>.001:clear=false
 g.check(largest<.004,"visible sloping banks match collision and wheel samples to 4 mm")
 g.check(clear and dry,"dry land, shallow entry and deep water stay distinct on both banks")
 var bridges=true
 for z in g.SPANS:
  var p=Vector3(28.75,g.DECK,z)
  bridges=bridges and Flood.immersion(g,p)==0. and g.river_depth(p.x,p.z)>1.4 and g.tyre_height(p.x,p.z)==g.DECK
 g.check(bridges,"dry bridge decks above a swimmable river bed")
 var forward=Flood.drag(6.,.2,.4,.1)
 var reverse=Flood.drag(-6.,.2,.4,.1)
 g.check(forward>0. and forward<6. and absf(reverse+forward)<.00001 and Flood.drag(6.,.33,.4,.1)<forward,"water drag increases with depth and opposes motion in both directions")
 var c=Contact.new()
 c.g=g
 var ordered=true
 var common_x=g.bank_at(0.,true)
 for key in Keys:
  var limit=Flood.LIMIT[key]
  var shallow=Vector3(common_x+1.65,0.,0.)
  var deep=Vector3(common_x+4.1,0.,0.)
  var early=Flood.immersion(g,shallow)
  var late=Flood.immersion(g,deep)
  ordered=ordered and early>0. and early<limit and late>limit and c._river(Vector2(deep.x,0.))==0.
 c.g=null
 g.check(ordered,"all 13 motors can enter shallow water and flood before the channel centre")
 print("WADING   13 motors, 5 bridges, 84 river bed rays, maximum error %.5f m"%largest)
