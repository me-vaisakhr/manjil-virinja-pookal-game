extends RefCounted
# Rajan has one pair of hands. A customer takes possession only once the
# tray is on the wood and the server's fingers have cleared its edge.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const STEEL=Color("c3ccc9")
const BRASS=Color("d99b48")
const TRAY_HEIGHT=.007
const RADIUS=.173
const LIFT=.95
const SET_DOWN=1.19
var kitchen=preload("res://kitchen.gd").new()
var state="idle"
var elapsed=0.
var blocked=0.
var display_id=""
var dish_id=""
var display={}
var lid:Node3D
var produce:Vector3
var fruit=false
var moving=0.
var seat=-1
var item:Node3D
var tray:Node3D
var served=[]
var cloth:Node3D
var ladle:Node3D
var pot:Vector3
var start:Vector3
var end:Vector3
var rot:Basis
var base:Vector3
var home:Vector3
var counter_angle:float
var kitchen_angle:float
var heading:float
var aim:float
var legs=[]
var passed=[]
var gait={}
var grip_error=0.
var steps=0
var station="counter"
var destination="counter"
var pickup=""
var since_cloth=8.
var warned=false

func _at(u,v,h=0.):
 return base+rot*Vector3(u,h,v)

func setup(g):
 var q=g.cafe_layout
 rot=q.rot
 base=q.center+U*.34
 home=_at(0.,2.53)
 counter_angle=atan2(-rot.z.x,-rot.z.z)
 kitchen_angle=atan2(-rot.x.x,-rot.x.z)
 # The original actor's hips were only 115 mm from the counter. Shift
 # his stance back and keep the same height relative to the chaya board.
 var m=g.cast[1]
 m.root.position=home
 m.root.rotation.y=counter_angle
 m.rest_yaw=counter_angle
 heading=counter_angle
 if g.chaya.board:
  g.chaya.board.position=home
  for p in g.chaya.rest.size():
   g.chaya.rest[p].y=.86+(.006 if p==1 else 0.)
  g.chaya.tray.position=g.chaya.rest[1]-U*.006
  for j in 2:g.chaya.cups[j].node.position=g.chaya.rest[j]
 _make_tools(g)
 kitchen.setup(g)

func _make_tools(g):
 var b=Craft.new()
 # Folded cotton kitchen towel with woven border.
 b.box(U*.008,Vector3(.162,.014,.114),Color("ede1bb"))
 b.box(U*.017,Vector3(.142,.006,.105),Color("fff0c6"))
 for s in [-1,1]:
  for k in 2:b.box(X*s*(.056-k*.008)+U*.0202,Vector3(.003,.001,.105),Color("aa4029"))
 cloth=b.flush(g)
 cloth.name="Counter cloth"
 cloth.hide()
 # The idle ladle and cooking rig share the same sambar vessel.
 pot=g.cafe_layout.shell.to_global(kitchen.Art.POT.idli)-U*.114
 b=Craft.new()
 b.material.metallic=.53
 b.material.roughness=.29
 b.anatomical=true
 b.egg(Vector3.ZERO,Vector3(.038,.015,.037),STEEL)
 b.rod(Vector3.ZERO,U*.27,.006,STEEL,.008,10)
 b.rod(U*.202,U*.28,.013,Color("643322"),.011,10)
 b.ring(U*.286,X,U,.011,.002,STEEL,12)
 ladle=b.flush(g)
 ladle.name="Serving ladle"
 _stir(null,null,0.)

var tray_mesh:Mesh
func _platter(g):
 if tray_mesh:
  var copy=MeshInstance3D.new()
  copy.mesh=tray_mesh
  copy.name="Steel service tray"
  g.add_child(copy)
  return copy
 var b=Craft.new()
 b.material.metallic=.53
 b.material.roughness=.24
 b.anatomical=true
 b.rod(Vector3.ZERO,U*TRAY_HEIGHT,RADIUS-.003,STEEL,RADIUS,48)
 b.ring(U*.009,X,Z,RADIUS,.004,STEEL,40)
 b.ring(U*.008,X,Z,RADIUS-.009,.0016,BRASS,40)
 for i in 2:b.ring(U*.0074,X,Z,.096+i*.006,.00055,Color("909d9e"),36)
 var mesh=b.flush(g)
 mesh.name="Steel service tray"
 tray_mesh=mesh.mesh
 return mesh

func restore_plate(g,model,point):
 var base=_platter(g)
 base.global_position=point
 model.global_transform=Transform3D(rot,point+U*TRAY_HEIGHT)
 served.append([model,base])
 kitchen.steam_plate(model)

func _change(next:String):
 state=next
 elapsed=0.
 blocked=0.
 warned=false

func describe():
 if blocked>.1:return {"current":"Waiting for a clear aisle","next":"Continue serving"}
 match state:
  "fetch":return {"current":"Walk to the hanging fruit" if fruit else "Walk to the jars","next":"Choose a ripe banana" if fruit else "Open the jar"}
  "choosing","stock","transfer":return {"current":"Pluck a banana" if fruit else "Take a snack from the jar","next":"Bring the order"}
  "approach":return {"current":"Walk over to the bench","next":"Take an order"}
  "asking":return {"current":"Listen to the order","next":"Prepare the order"}
  "prep_walk":return {"current":"Walk to the kitchen","next":"Prepare the food"}
  "kitchen":
   if kitchen.active:return {"current":kitchen.caption,"next":"Serve the plate"}
   if dish_id=="simmer":return {"current":"Stir the sambar","next":"Return to the kettle"}
   return {"current":"Prepare a banana fritter" if dish_id=="pazhampori" else "Stir the sambar and plate the order","next":"Bring it over"}
  "picking":return {"current":"Pick up the tray","next":"Bring the order"}
  "carry":return {"current":"Carry an order to the counter" if seat<0 else "Carry an order to the table","next":"Set the tray down"}
  "placing","arrived":return {"current":"Serve the customer","next":"Return to the kettle"}
  "return":return {"current":"Walk back to the kettle","next":"Prepare tea or take orders"}
 return {"current":"Wipe the counter" if cloth.visible else "Waiting for tea orders","next":"Take an order"}

func _table(g,index):
 return g.cafe_layout.seats[index]

func _outside():
 # Back of the veranda, then curve into the door opening before turning.
 return [_at(.25,2.354),_at(1.13,2.30),_at(2.27,2.22),_at(2.64,1.931),_at(2.64,1.13)]

func _table_path(g,index):
 var table=_table(g,index)
 # Both runs share the gap at the right of each desk. The waiter
 # approaches from the doorway, including when the guest faces the road.
 return [_at(2.55,.78),g.cafe_layout.seats[table.desk].sideApproach,table.serve]

func _kitchen_path(g,index):
 var q=g.cafe_layout
 if index<0:return [_at(2.72,.21),q.kitchen]
 var table=q.seats[index]
 if table.desk==2:return [q.kitchen]
 # Carry the tray along the aisle between the rear benches and the jars.
 return [q.seats[table.desk+3].sideApproach,q.kitchen]

func _reversed(points):
 points.reverse()
 return points

func _depart(g,points:Array,yaw:float,task:String,where:String):
 legs=points
 passed=[g.cast[1].root.position]
 destination=where
 aim=yaw
 _change(task)

func call_table(g,index:int):
 if state!="idle" or g.chaya.busy or not g.cast[1].root.visible:return false
 seat=index
 var s=_table(g,index)
 var look=s.pos-s.serve
 _depart(g,_outside()+_table_path(g,index),atan2(-look.x,-look.z),"approach","table")
 return true

func prepare(g,id="meals"):
 if state not in ["asking","idle","arrived"] or g.chaya.busy:return false
 dish_id=id
 var from_table=station=="table"
 var points=[] if from_table else _outside()
 points.append_array(_kitchen_path(g,seat if from_table else -1))
 _depart(g,points,kitchen_angle,"prep_walk","kitchen")
 return true

func select_display(g,id):
 if state!="idle" or g.chaya.busy or not g.cast[1].root.visible:return false
 for d in g.cafe_layout.displays:
  if d.id!=id or d.inside:continue
  display=d
  display_id=id
  fruit=id=="banana"
  lid=null if fruit else d.node.get_node_or_null("Lid_"+id)
  var p=rot.transposed()*(d.node.global_position-base)
  var u=p.x+(.183 if fruit else .085)
  var y=p.y+.27
  if fruit:
   var tier=0
   for child in d.node.get_children():
    if child.visible:tier=maxi(tier,child.get_meta("stock",0))
   y=p.y-(.226+.105*tier)
  produce=_at(p.x,p.z-(.164 if fruit else .004),y)
  start=_at(p.x+.013,2.881) if id=="murukku" else _at(p.x+.221,2.966)
  start.y=base.y+.86
  _depart(g,[_at(-.205,2.416),_at(u,2.495)],counter_angle,"fetch","stock")
  return true
 return false

func _shut():
 if is_instance_valid(lid):lid.transform=Transform3D.IDENTITY
 display={}
 display_id=""
 lid=null

func _draw_stock(g,m):
 var t=elapsed if state=="choosing" else 1.
 var u=elapsed if state=="transfer" else 0.
 var take=smoothstep(.04,.67,u)
 var w=smoothstep(.11,.43,t)-smoothstep(.58,.91,u)
 var lift=smoothstep(.42,.71,t)-smoothstep(.45,.73,u)
 var side=smoothstep(.48,.83,t)-smoothstep(.32,.61,u)
 # Palm rises over the rim before crossing from the jar to the tray.
 var p=produce+U*(.101*lift if not fruit else .0)
 p=p.lerp(start+U*TRAY_HEIGHT,take)+U*.054*sin(take*PI)
 if is_instance_valid(item):
  item.global_position=p
  item.show()
 var forward=smoothstep(.0,.46,t)-smoothstep(.52,.96,u)
 var height=smoothstep(1.14,1.65,produce.y-base.y) if fruit else 0.
 var angle=.516 if not fruit else .31+.068*height
 _bend(g,m,angle*forward)
 m.head.rotation.x=lerpf(0.,.14 if not fruit else -.188+.92*(produce.y-base.y-1.24),forward)
 var r=m.root.global_basis.orthonormalized()
 if is_instance_valid(lid):
  lid.position=Vector3(.212*side,.088*lift,-.063*side)
  var knob=lid.to_global(U*.331)
  _hand(g,m,0,knob+r*Vector3(-.029,.016,.065),-r.z,-r.y,w)
 else:
  _hand(g,m,0,start+r*Vector3(-.204,.028,.055),-r.z,-r.y,w)
 var extend=smoothstep(.51,.97,t)-smoothstep(.675,.955,u)
 # The last bananas hang higher. Curl the wrist underneath those tiers
 # and lower it with the fruit, instead of reaching over the bunch.
 var tilt=height*(1.-take)*1.27
 var fingers=-r.z*cos(tilt)+r.y*sin(tilt)
 var h=p+r*Vector3(.019,.056-.056*height*(1.-take),.069)-U*.081*sin(tilt)
 _hand(g,m,1,h,fingers,r.y*cos(tilt)+r.z*sin(tilt),extend)
 if state=="choosing" and elapsed>=1.:_change("stock")
 if state=="transfer" and elapsed>=.96:
  _shut()
  _change("picking")

func _pick(g,index,model,target):
 if state not in ["kitchen","idle","stock"] or g.chaya.busy or not is_instance_valid(model):return false
 seat=index
 pickup=station
 tray=_platter(g)
 item=model
 end=target
 if station=="stock":
  tray.global_position=start
  item.global_transform=Transform3D(rot,produce)
  _change("transfer")
  return true
 # For tea, begin exactly at the freshly poured glass and saucer.
 start=g.cafe_layout.kitchenTop if station=="kitchen" else g.chaya.board.to_global(g.chaya.rest[1])-U*.006
 _place(start)
 item.show()
 grip_error=0.
 _change("picking")
 return true

func serve(g,index:int,model:Node3D):
 return _pick(g,index,model,_table(g,index).plate)

func counter(g,model:Node3D,target:Vector3):
 return _pick(g,-1,model,target)

func _start_delivery(g):
 var from_kitchen=pickup=="kitchen"
 var pts=[]
 if seat<0:
  if pickup=="stock":pts=[_at(-.205,2.416),home]
  if from_kitchen:pts=_reversed(_outside()+_kitchen_path(g,-1))+[home]
  _depart(g,pts,counter_angle,"carry","counter")
 else:
  var s=_table(g,seat)
  if from_kitchen:pts=_reversed(_kitchen_path(g,seat))+[s.serve]
  else:pts=([_at(-.205,2.416)] if pickup=="stock" else [])+_outside()+_table_path(g,seat)
  _depart(g,pts,s.serveYaw,"carry","table")

func _release():
 kitchen.finish()
 _shut()
 _stir(null,null,0.)
 if is_instance_valid(tray):tray.queue_free()
 tray=null
 item=null

func go_back(g):
 if state in ["idle","return"]:return
 _release()
 var points=[]
 # A cancelled order retraces the visited vertices, never a shortcut
 # through the wall or across a bench.
 if state in ["approach","prep_walk","fetch","carry"]:
  points=_reversed(passed.duplicate())
 if station=="table":points.append_array(_reversed(_outside()+_table_path(g,seat)))
 elif station=="kitchen":points.append_array(_reversed(_outside()+_kitchen_path(g,-1)))
 points.append(home)
 _depart(g,points,counter_angle,"return","counter")

func reset(g):
 _release()
 var m=g.cast[1]
 m.root.position=home
 m.root.rotation.y=counter_angle
 heading=counter_angle
 m.pedestrian=false
 m.replying=false
 for hand in m.hands:hand.show()
 moving=0.
 legs=[]
 passed=[]
 gait.clear()
 station="counter"
 cloth.hide()
 _stir(null,null,0.)
 _change("idle")

func _move(g,m,dt):
 var pos=m.root.position
 while legs and pos.distance_squared_to(legs[0])<.00004:
  passed.append(legs.pop_front())
 var travel=0.
 var direction=aim
 var distance=0.
 if legs:
  var v=legs[0]-pos
  distance=v.length()
  direction=atan2(-v.x,-v.z)
  if legs.size()>1:
   var d=legs[1]-legs[0]
   direction=lerp_angle(direction,atan2(-d.x,-d.z),.48*(1.-smoothstep(.01,.3,distance)))
  var arrive=smoothstep(.04,.48,distance) if legs.size()==1 else 1.
  travel=(1.42 if state=="carry" else 1.58)*(.28+.72*arrive)
 var delta=absf(angle_difference(heading,direction))
 heading=rotate_toward(heading,direction,dt*(4.46 if state=="carry" else 5.84))
 m.root.rotation.y=heading
 travel*=1.-smoothstep(.42,1.38,delta)
 moving=move_toward(moving,travel,dt*6.8)
 if not legs:
  moving=0.
  m.root.position=passed[-1]
  if delta<.05:
   heading=aim
   m.root.rotation.y=heading
   station=destination
   match state:
    "fetch":_change("choosing")
    "approach":_change("asking")
    "prep_walk":_change("kitchen")
    "carry":_change("placing")
    "return":_change("idle")
  return 0.
 var step=pos.move_toward(legs[0],dt*moving)
 # Seated guests are clear of the approach lane. The standing player has
 # right of way. Never move the waiter through someone blocking the door.
 var person=g.hero.root.global_position
 person.y=step.y
 var in_way=step.distance_squared_to(person)<.539*.539 and step.distance_squared_to(person)<pos.distance_squared_to(person)
 if in_way:
  blocked+=dt
  if blocked>.65 and not warned:
   warned=true
   g.message("Rajan needs a little room to pass.",2.1)
  moving=0.
  return 0.
 blocked=0.
 warned=false
 m.root.position=step
 return step.distance_to(pos)/maxf(dt,.0001)

func _bend(g,m,pitch,roll=0.):
 # Rotate the upper body about the hip sockets. Preserve planted legs.
 var pivot=m.hips.position
 var r=Basis(Z,roll)*Basis(X,-pitch)
 var shift=Transform3D(r,pivot-r*pivot)
 m.body.transform*=shift
 for leg in m.legs:leg.transform=shift.inverse()*leg.transform
 g.finish_clothes(m)

func _hand(g,m,j,wrist,digits,side,weight):
 if weight<.001:return
 var factor=m.root.global_basis.get_scale().x
 var arm=m.arms[j]
 var fore=m.fore[j]
 var axis=m.root.global_basis.orthonormalized()
 var pole=axis*Vector3((j*2.-1.)*1.1,-1.,.33)
 var elbow=g.limb_joint(arm.global_position,wrist,pole,.284*factor,.23*factor)
 g.aim_down(arm,elbow-arm.global_position,factor,weight)
 g.aim_down(fore,wrist-elbow,factor,weight)
 var x=side.normalized()
 var z=x.cross(-digits).normalized()
 var palm=Basis(x,z.cross(x),z)
 var rel=fore.global_basis.orthonormalized().inverse()*palm
 m.hands[j].basis=m.hands[j].basis.slerp(rel,weight)
 if weight>.999:grip_error=maxf(grip_error,m.hands[j].global_position.distance_to(wrist))

func _place(p:Vector3):
 tray.global_position=p
 item.global_transform=Transform3D(rot,p+U*TRAY_HEIGHT)

func _carry(g,m):
 # Both hands support the rolled edge. As the tray reaches the counter
 # the fingers slide around towards the near rim to push it the last bit.
 var r=m.root.global_basis.orthonormalized()
 var lift=smoothstep(.32,LIFT,elapsed) if state=="picking" else 1.
 var lower=smoothstep(.08,.81,elapsed) if state=="placing" else 0.
 var hold=1.
 if state=="picking":hold=smoothstep(.01,.315,elapsed)
 elif state=="placing":hold=1.-smoothstep(.83,SET_DOWN,elapsed)
 var resting=start if state=="picking" else end
 var carry=m.root.position+r*Vector3(0.,.998+.008*sin(m.phase*TAU*2.),-.357)
 # Back off by half a step before turning through the gap beside the
 # middle veranda post. This keeps the tray clear during the turn.
 if state=="picking" and pickup=="stock":
  var q=rot.transposed()*(m.root.position-base)
  m.root.position=_at(q.x,2.495-.141*lift)
  carry=m.root.position+r*Vector3(0.,.998,-.342)
 var reach=(1.-lift)+lower
 var p=carry.lerp(resting,reach)
 p.y+=.034*sin(PI*reach)
 var local=r.transposed()*(p-m.root.position)
 var slide=smoothstep(.58,.86,-local.z)
 var pitch=.035+.48*reach+.33*slide
 var bend=1.-smoothstep(.82,SET_DOWN,elapsed) if state=="placing" else 1.
 if state=="picking":bend=smoothstep(.0,.33,elapsed)
 _bend(g,m,pitch*bend,-local.x*1.42*bend)
 m.head.rotation.x=lerpf(-.23,.18,reach)*bend
 _place(p)
 for j in 2:
  var side=j*2.-1.
  var turn=slide*.58
  var radial=r*Vector3(side*cos(turn),0.,sin(turn))
  var tangent=r*Vector3(side*sin(turn),0.,-cos(turn))
  var wrist=p+radial*.194+U*(.025+.017*reach)-tangent*.083
  _hand(g,m,j,wrist,tangent,radial*side,hold)

func _stir(g,m,weight):
 # Sambar ladle stays in the pot even after he lets go of it.
 var spin=elapsed*5.
 var p=pot+U*.114+rot*(X*cos(spin)+Z*sin(spin))*.044*weight
 var handle=(rot*Vector3(-.68+.12*sin(spin)*weight,.76,.018)).normalized()
 ladle.global_transform=Transform3D(Basis(Quaternion(U,handle)),p)
 if weight<=0.:return
 _bend(g,m,.24*weight)
 var right=p+handle*.224
 var r=m.root.global_basis.orthonormalized()
 _hand(g,m,1,right+r*Vector3(.031,.013,.051),-r.z,r.x,weight)
 var left=g.cafe_layout.kitchenTop+rot*Vector3(-.106,.027,-.139)
 _hand(g,m,0,left,-r.z,-r.y,weight)
 m.head.rotation.x=lerpf(m.head.rotation.x,-.326,weight)

func _plate_snack(g,m):
 var w=smoothstep(.0,.28,elapsed)
 var t=sin(elapsed*5.)
 _bend(g,m,.384*w)
 var r=m.root.global_basis.orthonormalized()
 for i in 2:
  var palm=g.cafe_layout.kitchenTop+r*Vector3((i*2-1)*(.128+.022*t),.033+.071*(1.-t),.063)
  _hand(g,m,i,palm,-r.z,r.y*(2*i-1),w)
 m.head.rotation.x=lerpf(m.head.rotation.x,-.25,w)

func _attend(g,m):
 var t=elapsed
 var w=smoothstep(.01,.31,t)
 var nod=smoothstep(.1,.34,t)-smoothstep(.34,.69,t)
 var palm=smoothstep(.0,.36,t)-smoothstep(.72,1.35,t)
 _bend(g,m,.083*w)
 m.head.rotation.x=lerpf(m.head.rotation.x,-.29-.12*nod,w)
 m.replying=t<1.
 var r=m.root.global_basis.orthonormalized()
 var wrist=m.root.position+r*Vector3(.196,.98,-.29)
 _hand(g,m,1,wrist,-r.z,r.y,palm)

func _wipe(g,m,dt):
 since_cloth+=dt
 if g.chaya.busy or g.chaya.served>0. or not m.root.visible:
  since_cloth=0.
  return
 if since_cloth>13.47:since_cloth=0.
 if since_cloth<9.86:return
 var t=since_cloth-9.86
 var w=smoothstep(0.,.4,t)-smoothstep(3.08,3.57,t)
 var stroke=smoothstep(.34,.72,t)-smoothstep(2.76,3.21,t)
 var cloth_pos=_at(-.164-.176*stroke*sin(t*5.37),2.986+.083*stroke*cos(t*5.37),.861)
 cloth.global_transform=Transform3D(rot*Basis(U,.22*sin(t*5.37)),cloth_pos)
 cloth.visible=w>.24
 var r=m.root.global_basis.orthonormalized()
 _bend(g,m,.397*w)
 _hand(g,m,1,cloth_pos+r*Vector3(.014,.048,.061),-r.z,r.y,w)
 _hand(g,m,0,_at(.293,2.887,.89),-r.z,-r.y,w)
 m.head.rotation.x=lerpf(m.head.rotation.x,-.2,w)

func _clean_up():
 for i in range(served.size()-1,-1,-1):
  var pair=served[i]
  if not is_instance_valid(pair[0]) or not pair[0].visible or pair[0].is_queued_for_deletion():
   if is_instance_valid(pair[1]):pair[1].queue_free()
   served.remove_at(i)

func tick(g,dt):
 var m=g.cast[1]
 _clean_up()
 cloth.hide()
 m.replying=false
 if not m.root.visible:
  if state!="idle":reset(g)
  return
 if state=="idle":
  heading=counter_angle
  gait.clear()
  m.pedestrian=false
  _wipe(g,m,dt)
  return
 if state=="arrived":return
 since_cloth=0.
 elapsed+=dt
 var speed=0.
 if state in ["approach","prep_walk","fetch","carry","return"]:
  speed=_move(g,m,dt)
 elif state=="kitchen" and kitchen.active:speed=kitchen.step(dt)
 m.root.rotation.y=heading
 # The public cast pass also poses shopkeepers before this tick. Preserve
 # this worker's distance-driven stride across those ordinary idle poses.
 m.pedestrian=true
 for key in gait:m[key]=gait[key]
 g.pose(m,dt,speed)
 for key in ["pace","stride","phase","grounded"]:gait[key]=m[key]
 if m.get("heels",false):
  g.contacts.emit(g,"shoe",m.root.position,-16.)
  steps+=1
 g.finish_clothes(m)
 match state:
  "choosing","stock","transfer":_draw_stock(g,m)
  "kitchen":
   if kitchen.active:kitchen.animate(g,dt)
   elif dish_id=="simmer":
    _stir(g,m,smoothstep(0.,.39,elapsed)-smoothstep(3.6,4.,elapsed))
    if elapsed>=4.:go_back(g)
   elif dish_id=="pazhampori":_plate_snack(g,m)
   else:_stir(g,m,smoothstep(.0,.28,elapsed))
  "asking":_attend(g,m)
  "picking","carry","placing":
   if not is_instance_valid(item):
    go_back(g)
    return
   if state=="picking" and pickup=="kitchen":_stir(null,null,0.)
   _carry(g,m)
   if state=="picking" and elapsed>=LIFT:
    _start_delivery(g)
   elif state=="placing":
    if elapsed>=.81 and elapsed-dt<.81:g.contacts.emit(g,"glass",end,-11.)
    if elapsed>=SET_DOWN:
     served.append([item,tray])
     item=null
     tray=null
     _change("arrived")
