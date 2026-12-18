extends SceneTree
const Fleet=preload("res://fleet.gd")
const LOD=preload("res://distance_lod.gd")
var g={"traffic":[],"ride":null,"hailed":null}
func _init():call_deferred("run")
func run():
 g.sun=DirectionalLight3D.new()
 g.cam=Camera3D.new()
 root.add_child(g.cam)
 root.add_child(g.sun)
 var points=[["auto",13.55,-9.36],["lorry",1.07,-21.67],["saloon",-1.36,4.89],["matador",9.03,-9.18],["pinkauto",22.68,-9.32],["taxi",-1.188,14.91],["matador",18.13,-9.454],["taxi",1.16,-27.46],["saloon",-1.07,9.8],["goods",28.4,-9.45],["matador",-1.55,20.37]]
 for p in points:
  var body=Node3D.new()
  root.add_child(body)
  body.position=Vector3(p[1],.5,p[2])
  g.traffic.append({"body":body,"art":Fleet.mount(body,p[0]),"model":p[0]})
 var lod=LOD.new()
 g.cam.position=Vector3(2.72,1.7,-10.34)
 lod.setup(g)
 var stats=Vector2i.ZERO
 for entry in lod.entries:
  for m in entry.parts:stats+=Vector2i(m.mesh.surface_get_array_index_len(0)/3,1)
 print("Baseline ",stats)
 for level in [1,0,2]:
  lod.detail=level
  lod.select_meshes(g)
  assert(lod.packed_lane)
  var used=Vector2i.ZERO
  for entry in lod.entries:
   assert(entry.near!=entry.shell.visible)
   assert(entry.car.body.visible)
   for part in entry.parts:
    assert(entry.near==(part.layers!=0))
    if part.layers!=0:used+=Vector2i(part.mesh.surface_get_array_index_len(0)/3,1)
   if entry.shell.visible:used+=Vector2i(entry.shell.mesh.surface_get_array_index_len(0)/3,1)
  print("Tier ",level," ",lod.full_count," full ",used)
  assert(used.x<stats.x and used.y<stats.y)
 g.cam.position=Vector3(98.,2.,-2.)
 lod.select_meshes(g)
 assert(lod.full_count==0)
 var car=g.traffic[0]
 g.ride=car
 lod.select_meshes(g)
 assert(lod.full_count==1)
 g.ride=null
 car.borrowed=true
 lod.select_meshes(g)
 assert(lod.full_count==1)
 car.borrowed=false
 g.cam.position=car.body.position
 lod.select_meshes(g)
 assert(lod.entries[0].near)
 print("PASS close and occupied vehicles retain original meshes")
 quit()
