extends SceneTree
const Windows=preload("res://house_windows.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var problems=0

func check(ok,reason):
 if not ok:
  printerr("FAIL ",reason)
  problems+=1

func _initialize():run.call_deferred()

# Trace through the rendered mesh, including the backs of the walls. A
# window has a through opening between bars and a solid bar in its centre.
func blocked(faces,p,normal):
 var a=p+normal*.35
 var b=p-normal*.35
 for i in range(0,faces.size(),3):
  if Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2])!=null:return true
 return false

func verify(faces,p,r):
 check(not blocked(faces,p+r.x*.073+U*.013,r.z),"solid infill at "+str(p))
 check(blocked(faces,p+r.x*.002+U*.013,r.z),"missing centre iron at "+str(p))
 check(blocked(faces,p+r.x*.073-U*.654,r.z),"no sill "+str(p))

func local_mesh(g,x,z):
 for node in g.get_children():
  if node is MeshInstance3D and node.visibility_range_end==103. and is_equal_approx(node.position.x,x) and is_equal_approx(node.position.z,z):
   return node.mesh.get_faces()
 check(false,"no house shell at "+str(Vector2(x,z)))
 return PackedVector3Array()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var house=g.home_windows
 check(house.windows.size()==6 and house.batch.instance_count==12,"shutter count")
 var home=local_mesh(g,-11.,23.)
 var neighbour=local_mesh(g,13.,39.)
 var frame=house.inverse.affine_inverse()
 for i in house.windows.size():
  var w=house.windows[i]
  verify(home,w.at,w.r)
  verify(neighbour,w.at+X*.03*signf(w.at.x) if is_equal_approx(w.at.z,1.51) else w.at,w.r)
  for side in [-1.,1.]:
   var p=frame*(w.at+w.r.z*.9*side-U*1.4)
   check(house.nearest(p)==i,"reach "+str(i))
  g.leave_vehicle(frame*(w.at+w.r.z*(.54 if i==0 else .91)-U*1.4))
  g.update_prompt()
  check(g.active=="Shutters" and g.prompt=="Close window shutters","window %d prompt "%i+g.prompt)
  g.local_action()
  check(g.prompt=="Open window shutters","open prompt "+g.prompt)
  house.tick(.35)
  check(w.travel>.5 and w.travel<.7,"shutter failed to swing")
  house.tick(.6)
  check(not house.is_open(i) and w.travel==0.,"shutter failed to close")
  for j in 2:
   var side=2.*j-1.
   var shut=Windows._pivot(w.at,w.r,w.width,side,0.)
   var hinge=shut*(X*.5*side)
   var swung=Windows._pivot(w.at,w.r,w.width,side,Windows.OPEN*side)
   check(hinge.distance_to(swung*(X*.5*side))<.005,"detached hinge")
   check(absf((shut*(-X*.5*side)-w.at).dot(w.r.x))<.003,"shutters leave a gap")
 check(house.nearest(frame*Vector3(0.,.34,2.35))<0,"door prompt blocked")
 check(house.moving.is_empty(),"swing never settled")
 var saved=house.snapshot()
 house.restore([null,17])
 check(house.snapshot().all(func(open):return open),"old save fallback")
 house.restore(saved)
 check(not house.snapshot().has(true),"closed state lost")
 var k=g.households
 for h in [k.houses[1], k.houses[2], k.district.values()[0]]:
  for i in h.windows.windows.size():
   var bay=h.windows.windows[i]
   g.leave_vehicle(h.frame*(bay.at+bay.r.z*.69-U*1.4))
   k.tick(g,.05)
   g.update_prompt()
   check(g.active=="Household" and g.prompt=="Close window shutters","neighbour %d window %d prompt "%[h.index,i]+g.prompt)
   if g.prompt!="Close window shutters":continue
   g.interact()
   k.tick(g,1.)
   check(not bay.open and bay.travel==0.,"neighbour shutter stuck")
  var state=k.snapshot()
  h.windows.restore([])
  g.leave_vehicle(g.START)
  k.tick(g,.05)
  k.restore(g,state)
  g.leave_vehicle(h.frame*Vector3(2.51,.34,.96))
  k.tick(g,.05)
  g.update_prompt()
  check(not h.windows.snapshot().has(true),"neighbour shutters reset on revisit")
  check(g.prompt=="Open window shutters","inside shutter action "+g.prompt)
  g.interact()
  k.tick(g,1.)
  check(h.windows.is_open(3),"could not reopen from inside")
 g.flags["lamp"]=false
 g.leave_vehicle(Vector3(-8.28,.35,25.49))
 k.tick(g,.05)
 g.update_prompt()
 check(g.prompt.contains("nilavilakku"),"veranda prompt "+g.prompt)
 for lit in [true,false]:
  g.interact()
  g.update_life(.1)
  check(g.lamp_flame.visible==lit and (g.lit_lamp.light_energy>0.)==lit,"oil lamp flame and light")
 var district=preload("res://scenery.gd").new()
 district.world=g
 district.root=g
 for style in [0,1,3]:
  district._homestead(style)
  var faces=district.meshes[style].get_faces()
  for w in house.windows:
   var p=w.at+U*.245
   if p.z>1.:p.x=2.51*signf(p.x)
   verify(faces,p,w.r)
  if style==3:verify(faces,Vector3(0.,4.55,2.65),Basis.IDENTITY)
 print("Window mesh and interaction problems ",problems)
 quit(int(problems>0))
