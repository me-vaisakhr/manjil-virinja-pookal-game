extends RefCounted
const DT=1./60.
const Keys=preload("res://livery_checks.gd")

static func choose(g,i):
 Keys._key(g,KEY_Y)
 g.viewer.display(i)
 Keys._key(g,KEY_E)

static func run(g):
 # Use the live scene and normal input path. Include the driver swap and the
 # agent's return to service, as well as stand-alone handling bench checks.
 g.rescue()
 g.frozen=false
 g.dialogue=""
 g.show_map=false
 g.help=false
 g.board={}
 g.mins=942.
 g.update_sky()
 g.reset_car()
 var loan=g.loan
 var frames=preload("res://vehicle_view.gd").RECORDS
 for i in [4,0,1,2,3,10,11,12,13,14]:
  var k=frames[i][0]
  choose(g,i)
  g.check(not g.viewer and loan.active and loan.key==k and g.mode=="drive" and g.cam.current,k+" take the wheel from studio")
  if not loan.active:return
  var vehicle=loan.body
  var model=loan.art
  var p=vehicle.position
  var driver=model.get_node("Driver")
  g._physics_process(DT)
  g.check(not driver.visible and not g.hero.root.visible and g.actor.position.distance_to(model.to_global(loan.driver.seat))<.01,k+" one visible driver and active seat")
  var d=loan.dyn
  var before=d.fuel
  if loan.door or loan.coach:
   Keys._key(g,KEY_X)
   for j in 41:loan.step(DT,Vector2.DOWN,false)
   g.check(vehicle.position.distance_to(p)<.68 and absf(d.speed)<.1,k+" no throttle with door open")
   Keys._key(g,KEY_X)
   for j in 42:loan.step(DT,Vector2.ZERO,true)
  p=vehicle.position
  var initial=loan.heading()
  for j in 99:
   loan.step(DT,Vector2(-.12 if j>64 else 0.,1.),false)
   if j%3==0:loan.driver.tick(DT*3.,d,false)
  print("ROAD ",k,"  d=",vehicle.position.distance_to(p)," speed=",d.speed," yaw=",wrapf(loan.heading()-initial,-PI,PI)," block=",loan.contact.blocked)
  g.check(vehicle.position.distance_to(p)>.75 and d.fuel<before and d.speed>.45,k+" under engine power")
  g.check(wrapf(loan.heading()-initial,-PI,PI)>.0003,k+" responds to steering")
  Keys._key(g,KEY_E)
  g.check(loan.active,k+" dismount interlock in motion")
  if not loan.active:
   loan.release(true)
   continue
  Keys._key(g,KEY_V)
  g._physics_process(DT)
  g.check(g.travel_view and g.cam.position.distance_to(model.to_global(loan.driver.eye))<.01 and g.cam.global_basis.z.dot(model.global_basis.z)<-.91,k+" camera in driver seat")
  var fov=g.cam.fov
  var near_plane=g.cam.near
  Keys._key(g,KEY_Z)
  g.update_camera(DT)
  var hands=loan.detail==1 and g.cam.fov>fov and g.cam.global_transform.is_finite()
  Keys._key(g,KEY_Z)
  g.update_camera(DT)
  var feet=loan.detail==2 and g.cam.position.is_finite()
  Keys._key(g,KEY_V)
  g.update_camera(DT)
  g.check(hands and feet and loan.detail==0 and g.travel_view and is_equal_approx(g.cam.fov,fov) and is_equal_approx(g.cam.near,near_plane),k+" Z shows hands, then pedals, V restores the road camera")
  Keys._key(g,KEY_V)
  for j in 145:loan.step(DT,Vector2.ZERO,true)
  g.check(loan.stopped(),k+" foot brake stops vehicle")
  Keys._key(g,KEY_I)
  Keys._key(g,KEY_U)
  g.check(not d.running and is_equal_approx(d.fuel,d.capacity),k+" stopped service and ignition")
  Keys._key(g,KEY_I)
  for j in 90:loan.step(DT,Vector2.ZERO,true)
  g.check(d.running,k+" restarts")
  Keys._key(g,KEY_E)
  g.check(g.mode=="foot" and not loan.active and loan.near(),k+" reversible parking")
  if not loan.active:
   g.interact()
   g.check(loan.active and loan.art==model,k+" gets back into the same vehicle")
  loan.release(true)
  g.check(driver.visible and not loan.body and not vehicle.has_meta("borrowed") and g.mode=="foot",k+" returns to NPC service")
  g.leave_vehicle(g.START)
 # Preview and drive each cargo via actual garage input. On hand-back,
 # the driver must still be working on the original consignment.
 var freight=preload("res://freight.gd")
 for idx in [3,11,13]:
  var k=frames[idx][0]
  var vehicle=loan.choose(k)
  var job=vehicle.manifest
  var original=vehicle.course
  Keys._key(g,KEY_Y)
  g.viewer.display(idx)
  var inspection=true
  for kind in freight.EXTRA+["empty",freight.NATIVE[k]]:
   Keys._key(g,KEY_L)
   var t=g.viewer.truck
   var custom=t.art.get_node("Body/Freight")
   inspection=inspection and t.cargo==kind and custom.visible==(kind in freight.EXTRA)
   inspection=inspection and t.art.get_node("Body/fabric").visible==(kind==freight.NATIVE[k])
  g.check(inspection,k+" cycles three distinct loads, empty bed and original cargo")
  for n in [3,11,13].find(idx)+1:Keys._key(g,KEY_L)
  var chosen=g.viewer.truck.cargo
  Keys._key(g,KEY_E)
  var actual=vehicle.art.get_node("Body/Freight")
  g.check(loan.active and vehicle.cargo==chosen and actual.visible and not vehicle.art.get_node("Body/fabric").visible and loan.dyn.payload==freight.KG[chosen],k+" drives with "+chosen+" and its payload")
  g.check(vehicle.art.get_node("DistanceShell").mesh.has_meta(&"bare"),k+" hides factory load at distance")
  loan.release(true)
  g.check(vehicle.manifest==job and vehicle.cargo==job and vehicle.course==original,k+" restores delivery and load on hand-back")
  g.leave_vehicle(g.START)
 # Interaction in the world, independent of studio shortcut.
 var c=g.traffic[0]
 c.vel=0.
 c.d=13.
 c.body.transform=Transform3D(Basis(Vector3.UP,PI*.5),c.path.sample_baked(c.d))
 g.leave_vehicle(c.body.to_global(Vector3(1.85,-.44,c.seat.z)))
 g.hailed=c
 g.interact()
 var before_fare=g.cash
 Keys._key(g,KEY_3)
 g.check(loan.active and loan.body==c.body and before_fare==g.cash,"street handover of the actual Ambassador without passenger fare")
 if loan.active:
  var location=c.body.position
  g.traffic_tick(DT,g.pos,true,false)
  g.check(c.body.position.is_equal_approx(location),"AI cannot steer the borrowed taxi")
  loan.release(true)
 g.rescue()
 for i in [5,6,7,8,9]:
  var expected={5:"jeep",6:"bike",7:"boat",8:"moto",9:"moto"}[i]
  choose(g,i)
  g.check(g.viewer==null and g.mode==expected,frames[i][0]+" starts from garage")
  if g.viewer:Keys._key(g,KEY_Y)
  if not g.board.is_empty():g.settle_boarding()
  g.rescue()
 var path="user://kadavu12-garage-test.json"
 var finishes={}
 for row in frames:finishes[row[0]]={"seed":5276}
 g.livery.restore(finishes)
 g.save_game(path)
 var previous=loan.snapshot()
 g.livery.restore({})
 loan.restore({})
 g.load_game(path)
 g.check(g.livery.snapshot().size()==15 and previous.size()==10 and loan.snapshot().size()==previous.size(),"engine histories and shuffled fleet survive a real save cycle")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

