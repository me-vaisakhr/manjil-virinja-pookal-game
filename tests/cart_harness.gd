extends SceneTree
const Cart=preload("res://bullock_cart.gd")
class Village extends "res://cast.gd":
 func surface_height(_x,_z):return 0.

func _initialize():run.call_deferred()

func run():
 var g=Village.new()
 root.add_child(g)
 var team=Cart.new()
 var cart=team.build(g,g)
 var error=0.
 # The physical rim and the no-slip distance model must use one radius.
 for wheel in team.wheels:
  var rim=0.
  for p in wheel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   rim=maxf(rim,Vector2(p.y,p.z).length())
  error=maxf(error,absf(rim-Cart.RADIUS))
 var swing=0.
 for n in 60:
  cart.rotation.y=.02*n
  team.animate(1./30.,1.12 if n<40 else 0.,true)
  for i in 2:
   var line=team.reins[i]
   var ox=team.oxen[i]
   var point=team.driver.hands[i].to_global(Cart.Work.PALM)
   for segment in line:
    error=maxf(error,segment.global_position.distance_to(point))
    point=segment.to_global(Vector3.BACK)
   error=maxf(error,point.distance_to(ox.head.to_global(ox.halter)))
   for bell in ox.bells:
    var angle=absf(bell.rotation.x+ox.neck.rotation.x)
    if n<40:swing=maxf(swing,angle)
    if n>50:error=maxf(error,maxf(angle-.033,0.))
 var failed=error>.0001 or swing<.17
 print("Cart harness error ",error," bell swing ",swing," failures ",int(failed))
 quit(int(failed))
