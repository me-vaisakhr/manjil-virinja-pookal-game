extends RefCounted
static func run(g):
 if not g.test:return
 g.rescue()
 g.home_view=false
 g.use_view=false
 var previous=[g.pos,g.yaw,g.pitch,g.dist,g.view_dist,g.in_house]
 var errors=0
 var max_jump=0.
 var count=0
 var space=g.get_world_3d().direct_space_state
 var check=PhysicsPointQueryParameters3D.new()
 check.collision_mask=32
 for room in g.rooms:
  var offset=2.81 if room.kind in ["CHAYA","STORES"] else 0.
  for angle in [0.,PI]:
   g.yaw=room.rot.get_euler().y+angle
   g.pitch=.34
   g.dist=5.05
   var last=Vector3.ZERO
   for i in range(165):
    var z=.6+float(i)*.045
    var pt=room.center+room.rot*Vector3(offset,0.,z)
    pt.y=g.surface_height(pt.x,pt.z)+.017
    g.pos=pt
    g.actor.position=pt
    g.hero.root.position=pt
    g.in_house=g.room_for(pt)!=""
    g.hero.root.visible=true
    g.update_camera(.016 if i else 1.)
    var point=g.cam.position
    check.position=point
    if not point.is_finite() or not space.intersect_point(check,1).is_empty():errors+=1
    if i>0 and room.kind=="POST OFFICE" and angle==PI:max_jump=maxf(max_jump,last.distance_to(point))
    count+=1
    last=point
 print("CAMERA   ",count," samples   intrusions ",errors," post office peak ",max_jump)
 g.check(errors==0 and count>=1200,"lens clears eaves, fascia and signs in both directions at all four public entrances")
 g.check(max_jump<.16,"post office camera clears the threshold without jumping between views")
 g.pitch=-1.15
 g.update_camera(.016)
 g.check(-g.cam.global_basis.z.y>.89 and g.cam.position.y>g.pos.y+.8,"look up at clouds and stars without lowering the camera through the ground")
 var before=Vector3(0,0,.63)
 var v=Vector3(.52,-.2,-6.3)
 var result=g.presence.slide(before,v,Vector3.ZERO,.608,1./60.)
 var away=g.presence.slide(Vector3(0.,0.,.29),-v,Vector3.ZERO,.608,1./60.)
 g.check((before+result/60.).length()>=.60799 and result.x==v.x and result.y==v.y and away==-v,"pedestrian contact stops a running approach, allows sidestepping and retreat")
 g.actor.position=previous[0]
 g.pos=previous[0]
 g.yaw=previous[1]
 g.pitch=previous[2]
 g.dist=previous[3]
 g.view_dist=previous[4]
 g.in_house=previous[5]
 g.hero.root.position=g.pos
 g.hero.root.visible=true
 g.update_camera(1.)
