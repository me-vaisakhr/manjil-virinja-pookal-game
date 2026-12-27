extends RefCounted
# Occluders that must stop the lens but not the player. The art for each
# house is one merged mesh, so use the same dimensions as the carpenter.
const CAMERA=32
const UP=Vector3.UP
var shield=StaticBody3D.new()
var ball=SphereShape3D.new()
var query=PhysicsShapeQueryParameters3D.new()
var height=0.
var last=Vector3(0.,1000.,0.)
var mode=""
var previous_boom=Vector3.ZERO
var held=0.
var cabin=false

func screen(at:Vector3,dims:Vector3,rotation=0.):
 var piece=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=dims
 piece.shape=box
 piece.position=at
 piece.rotation.y=rotation
 shield.add_child(piece)

func build(g):
 shield.collision_layer=CAMERA
 shield.collision_mask=0
 shield.name="Eaves and canopy clearance"
 ball.radius=.156
 query.shape=ball
 query.margin=.012
 # The station windows, fascia and eaves belong to one visual mesh.
 # Stop the lens at the trim without closing the pedestrian doorway.
 var station=g.incidents.station.BASE
 screen(station+Vector3(0.,3.22,-.16),Vector3(9.3,.74,7.72))
 screen(station+Vector3(0.,2.81,-4.04),Vector3(5.28,.86,.14))
 screen(station+Vector3(0.,2.83,-3.49),Vector3(8.92,.21,.20))
 screen(station+Vector3(0.,2.72,-2.15),Vector3(8.,.70,.24))
 for s in [-1.,1.]:
  screen(station+Vector3(2.46*s,1.65,-2.18),Vector3(3.10,1.56,.34))
 for i in g.house_sites.size():
  var p=g.house_sites[i]
  var row=g.VILLAGE_PLAN[i]
  var angle=row[2]*PI*.5
  var basis=Basis(UP,angle)
  screen(p+UP*3.085,Vector3(10.13,.55,8.34),angle)
  screen(p+UP*3.87,Vector3(9.,1.16,6.74),angle)
  screen(p+UP*4.72,Vector3(6.73,.72,3.15),angle)
  if row.size()<5:continue
  var kind=row[4]
  var door=2.81 if kind in ["CHAYA","STORES"] else 0.
  screen(p+basis*Vector3(door,2.61,1.51),Vector3(1.94,.79,.38),angle)
  if kind!="HOME":
   screen(p+basis*Vector3(0.,2.61,3.2),Vector3(3.44,.67,.28),angle)
  for side in [-1,1]:
   screen(p+basis*Vector3(door+.9*side,1.4,1.53),Vector3(.115,2.1,.29),angle)
 for site in g.get("hut_sites") if g.get("hut_sites")!=null else []:
  var half=site.half
  screen(site.center+UP*2.97,Vector3(half.x*2.,1.55,half.z*2.))
 # Aerial roots end within 4.4 m of the trunk. Only the higher leaf
 # canopy overhangs the new ramp, with headroom below for a raised eye.
 screen(Vector3(8.,5.84,-5.),Vector3(8.98,5.95,8.98))
 screen(Vector3(8.,6.26,-5.),Vector3(11.5,5.11,11.5))
 for branch in g.find_children("*","MultiMeshInstance3D",true,false):
  var key=branch.get_meta("scenery_kind","")
  if key not in ["0","1","2","3","tree","banana"]:continue
  var batch=branch.multimesh
  for j in batch.instance_count:
   var xf=branch.global_transform*batch.get_instance_transform(j)
   if key in ["tree","banana"]:
    var scale=xf.basis.x.length()
    if key=="tree":screen(xf.origin+UP*6.18*scale,Vector3(7.17,6.26,7.17)*scale)
    else:screen(xf.origin+UP*2.42*scale,Vector3(2.42,1.71,2.42)*scale)
   else:
    screen(xf.origin+UP*(6.56 if key=="3" else 3.72),Vector3(9.92,2.22,8.1),xf.basis.get_euler().y)
 g.add_child(shield)

func reach(g,start:Vector3,dir:Vector3,length:float,mask:int,skip=[])->float:
 if length<.001:return 0.
 var physics=g.get_world_3d().direct_space_state
 query.collision_mask=mask
 query.exclude=skip
 query.transform=Transform3D(Basis.IDENTITY,start)
 query.motion=dir*length
 var hit=physics.cast_motion(query)
 # A separate ray catches thin trim and back faces missed by a convex sweep.
 var ray=PhysicsRayQueryParameters3D.create(start,start+query.motion,mask,skip)
 var block=physics.intersect_ray(ray)
 var result=length
 if hit.size() and hit[0]<1.:result=maxf(0.,hit[0]*length-.04)
 if block:result=minf(result,maxf(0.,start.distance_to(block.position)-.214))
 return result

func follow(g,pivot:Vector3,f:Vector3,wanted:float,dt:float):
 var walk=g.mode=="foot" and g.board.is_empty()
 var veranda=false
 var here=g.actor.position
 var snap=here.distance_squared_to(last)>12. or mode!=g.mode
 mode=g.mode
 last=here
 if snap:height=pivot.y
 height=lerpf(height,pivot.y,1.-exp(-dt*13.))
 pivot.y=clampf(height,pivot.y-.28,pivot.y+.28)
 var mask=1|CAMERA
 if walk or g.mode in ["bike","boat"]:mask|=2|4
 if walk:
  var size=g.hero.profile.height/178.
  var room=g.room_for(here)!="" or g.inside(here)
  if g.home_view and room:wanted=minf(wanted,2.38)
  # Interpolate through the open parts of each porch. Prevent an instant
  # view switch on the frame the actor crosses an interaction threshold.
  var factor=0.
  var shelter=0.
  var local=here-g.incidents.station.BASE
  var frontage=(1.-smoothstep(3.96,4.88,absf(local.x)))*(1.-smoothstep(2.8,3.55,local.z))
  if frontage>0. and local.z> -8.:
   veranda=true
   shelter=frontage*smoothstep(-8.,-4.35,local.z)
   # Blend from the veranda to eye height before passing the jamb.
   # Restore the player's pitch inside, where the boom is retracted.
   factor=frontage*smoothstep(-4.33,-2.52,local.z)
   shelter*=1.-smoothstep(-2.6,-1.18,local.z)
  if not g.home_view:
   for door in g.rooms:
    if here.distance_squared_to(door.center)>190.:continue
    var q=door.rot.inverse()*(here-door.center)
    var sideways=1.-smoothstep(3.6,6.3,absf(q.x))
    var porch=sideways*(1.-smoothstep(4.1,10.15,q.z))*smoothstep(-.4,1.2,q.z)
    shelter=maxf(shelter,porch)
    var centre=2.81 if door.kind in ["CHAYA","STORES"] else 0.
    var zone=(1.-smoothstep(1.08,2.56,absf(q.x-centre)))*(1.-smoothstep(1.52,4.38,q.z))
    factor=maxf(factor,zone*smoothstep(.45,1.43,q.z))
   if absf(here.z-23.)<2.74 and here.x> -9.5:
    factor=maxf(factor,(1.-smoothstep(1.47,4.48,here.x+11.))*(1.-smoothstep(1.15,2.74,absf(here.z-23.))))
   # Through the school veranda and into the classroom aisle.
   if here.x>=-50. and here.x<=-10. and here.z>=-53. and here.z< -41.8:
    shelter=maxf(shelter,smoothstep(41.8,44.4,-here.z))
    factor=maxf(factor,smoothstep(44.35,46.6,-here.z))
   if here.x>=-49. and here.x<=-32. and here.z>=-40. and here.z< -30.7:
    shelter=maxf(shelter,smoothstep(-40.,-38.,here.z))
    factor=maxf(factor,smoothstep(-39.,-37.8,here.z))
   for house in g.households.near:
    var q=house.frame.affine_inverse()*here
    if absf(q.x)>4.16 or q.z< -3.12 or q.z>5.:continue
    shelter=maxf(shelter,1.-smoothstep(3.,5.,q.z))
    factor=maxf(factor,1.-smoothstep(1.58,2.91,q.z))
   if room:factor=1.
   if here.x> -11.5 and here.x<1.5 and absf(here.z-23.)<6.35:
    shelter=maxf(shelter,(1.-smoothstep(3.6,6.3,absf(here.z-23.)))*(1.-smoothstep(4.1,10.15,here.x+11.)))
  if shelter>0. and not g.use_view:
   wanted=lerpf(wanted,minf(2.15,wanted),shelter)
   # Level out beneath the signboard, preserving the player's yaw.
   var rise=lerpf(g.pitch,minf(g.pitch,.052),shelter)
   f=Vector3(-sin(g.yaw)*cos(rise),-sin(rise),-cos(g.yaw)*cos(rise))
  if g.use_view:factor=1.
  # A steep upward look moves the eye forward instead of burying it.
  factor=maxf(factor,smoothstep(.01,.44,-g.pitch))
  pivot.y+=.137*size*factor
  wanted*=1.-factor
  if g.umbrellas.covered(g.hero) and factor<.8:
   pivot.y-=.17*size
   f=Vector3(f.x,clampf(f.y,-.21,1.),f.z).normalized()
  # Use the final pitch so even a steep look back from the step
  # keeps the lens on this side of the plaster.
  if frontage>0. and local.z< -2.45 and f.z< -.01:
   wanted=minf(wanted,(-2.48-local.z)/-f.z if local.z< -2.48 else 0.)
 if g.mode in ["bus","ride","jeep"] and g.board.is_empty():
  var vehicle=g.bus if g.mode=="bus" else (g.jeep if g.mode=="jeep" else g.ride.body)
  var rise=1.83 if g.mode=="bus" else (1.26 if g.mode=="jeep" else 1.05)
  var radius=4.95 if g.mode=="bus" else 2.42
  var anchor=vehicle.position+UP*rise
  if drive(g,anchor,f,wanted,dt,radius):
   g.hero.root.visible=false
   g.cam.position=g.seat_frame()*Vector3(0,.864,.04)
   g.cam.look_at(g.cam.position+f)
  return
 var clear=reach(g,pivot,-f,wanted,mask)
 var old=g.view_dist
 if snap:old=clear
 # Ease out after an obstruction instead of oscillating at corners.
 if clear<old-.025:held=.08
 else:held=maxf(0.,held-dt)
 var move=1.-exp(-dt*(6.6 if held<=0. else 1.7))
 g.view_dist=minf(clear,lerpf(old,clear,move))
 # Once the fascia clears, extend the boom at a bounded speed.
 # Retraction into a safe position must always remain immediate.
 if veranda and not snap:g.view_dist=minf(g.view_dist,old+dt*3.2)
 if walk and g.view_dist<.73*g.hero.profile.height/178.:
  g.hero.root.visible=false
  pivot.y=lerpf(pivot.y,here.y+1.567*g.hero.profile.height/178.,1.-smoothstep(.04,.69,g.view_dist))
 g.cam.position=pivot-f*g.view_dist
 g.cam.look_at(g.cam.position+f)

func drive(g,pivot:Vector3,f:Vector3,wanted:float,dt:float,radius:float)->bool:
 var mask=1|CAMERA
 var dir=-f
 var clear=reach(g,pivot,dir,wanted,mask)
 # Behind a parked car by a wall the old hard minimum chase distance
 # pushed the camera through the wall. Try a higher boom on the same bearing.
 if clear<radius+1.03:
  for pitch in [.59,.88,1.16]:
   var higher=Vector3(dir.x,0.,dir.z).normalized()*cos(pitch)+UP*sin(pitch)
   var room=reach(g,pivot,higher,wanted,mask)
   if room>clear:
    dir=higher
    clear=room
   if clear>radius+1.03:break
 if previous_boom.length()>.9 and previous_boom.dot(dir)>.6 and not cabin:
  var damped=previous_boom.slerp(dir,1.-exp(-dt*8.)).normalized()
  var old=reach(g,pivot,damped,wanted,mask)
  if old>=radius+.49:
   clear=old
   dir=damped
 previous_boom=dir
 cabin=clear<radius+(.93 if cabin else .43)
 if cabin:return true
 g.view_dist=clampf(lerpf(g.view_dist,clear,1.-exp(-dt*5.5)),radius+.39,clear)
 g.cam.position=pivot+dir*g.view_dist
 g.cam.look_at(pivot)
 return false
