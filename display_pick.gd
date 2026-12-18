extends RefCounted
# Called after the player's normal grounded pose. All times are elapsed
# seconds, so a slow frame cannot accumulate drift in the lid or stalk.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var stock
var lid
var tier
var cord
var initial:Transform3D
var shut:Transform3D
var opened=false
var replaced=false
var grip_error=0.

func reset():
 if is_instance_valid(stock):stock.transform=initial
 if is_instance_valid(lid):lid.transform=shut
 if is_instance_valid(tier):tier.visible=true
 if is_instance_valid(cord):cord.queue_free()
 stock=null
 lid=null
 tier=null
 cord=null
 opened=false
 replaced=false

func _start(d):
 reset()
 grip_error=0.
 stock=d.node
 initial=stock.transform
 lid=stock.get_node_or_null("Lid_"+d.id)
 if is_instance_valid(lid):shut=lid.transform
 for layer in stock.get_children():
  if not layer.visible or not layer.has_meta("stock"):continue
  if tier==null or layer.get_meta("stock")>tier.get_meta("stock"):tier=layer

func _hand(g,m,i,wrist,tilt,w):
 if w<.001:return
 var r=m.root.global_basis.orthonormalized()
 var s=m.root.global_basis.get_scale().x
 var upper=m.arms[i]
 var fore=m.fore[i]
 var hand=m.hands[i]
 var side=i*2.-1.
 # Lift clear of the shelf while reaching out and dropping the arm.
 var target=hand.global_position.lerp(wrist,w)
 target+=U*.18*s*sin(w*PI)
 var delta=target-upper.global_position
 upper.global_position+=delta.normalized()*clampf(delta.length()-.513*s,0.,.087*s)*w
 var pole=r*Vector3(side*1.08,-1.,.36)
 var elbow=g.limb_joint(upper.global_position,target,pole,.284*s,.23*s)
 g.aim_down(upper,elbow-upper.global_position,s)
 g.aim_down(fore,target-elbow,s)
 var fingers=-r.z*cos(tilt)+U*sin(tilt)
 var x=side*(-r.z*sin(tilt)-U*cos(tilt))
 var palm=Basis(x,-fingers,x.cross(-fingers))
 hand.basis=hand.basis.slerp(fore.global_basis.orthonormalized().inverse()*palm,w)
 if w>.999:grip_error=maxf(grip_error,hand.global_position.distance_to(wrist))

func _lower(amount):
 if amount<=.0001:return
 if not is_instance_valid(cord):
  var mesh=CylinderMesh.new()
  mesh.top_radius=.009
  mesh.bottom_radius=.009
  mesh.height=1.
  mesh.radial_segments=8
  mesh.material=StandardMaterial3D.new()
  mesh.material.albedo_color=Color("9e774b")
  cord=MeshInstance3D.new()
  cord.mesh=mesh
  stock.add_child(cord)
 stock.position=initial.origin-U*amount
 cord.scale.y=amount
 cord.position=U*amount*.5

func animate(g,d,model,end:Vector3,time:float)->bool:
 if stock!=d.node:_start(d)
 var m=g.hero
 var s=m.root.global_basis.get_scale().x
 var r=m.root.global_basis.orthonormalized()
 var fruit=d.id=="banana"
 var k=tier.get_meta("stock") if is_instance_valid(tier) else 0
 var t=time
 var reach=smoothstep(.02,.47,t)-smoothstep(1.92,2.36,t)
 var lift=smoothstep(.485,.72,t)-smoothstep(1.73,1.935,t)
 var aside=smoothstep(.56,.87,t)-smoothstep(1.50,1.81,t)
 var take=smoothstep(1.08,1.34,t)
 var move=smoothstep(1.31,1.73,t)
 var settle=smoothstep(1.68,1.97,t)
 var contact=smoothstep(.47,.96,t)-smoothstep(1.98,2.37,t)
 var high=0.
 if fruit:
  var y=initial.origin.y+stock.get_parent().global_position.y-.251-k*.105-m.root.global_position.y
  var drop=clampf(y-1.62*s,0.,.404 if d.inside else .225)
  _lower(drop*(smoothstep(.0,.62,t)-smoothstep(1.61,2.22,t)))
  high=smoothstep(1.11,1.57,(y-drop)/s)
 var pitch=reach*((.39+.016*high) if fruit else (.57 if d.inside else .64))
 var pivot=m.hips.position
 var stretch=(1.-smoothstep(.70,1.,s))*(smoothstep(.48,.95,t)-smoothstep(1.34,1.65,t))
 var rot=Basis(X,-pitch)*Basis(U,.34*stretch)*Basis(Z,(.38 if fruit else .175)*stretch)
 var shift=Transform3D(rot,pivot-rot*pivot)
 m.body.transform*=shift
 for leg in m.legs:leg.transform=shift.inverse()*leg.transform
 g.finish_clothes(m)
 m.head.rotation.x=lerpf(m.head.rotation.x,.22+.33*high,reach)
 if is_instance_valid(lid):
  lid.transform=shut
  lid.global_position+=r*Vector3(-.189*aside,.043*lift,.161*aside-.085*aside*smoothstep(.76,1.04,s))
  var knob=lid.to_global(U*.324)
  _hand(g,m,0,knob+r*Vector3(-.027,.002,.097)*s,-.055,reach)
  if t>=.5 and not opened:
   opened=true
   g.contacts.emit(g,"glass",knob,-17.)
  if t>=1.92 and not replaced:
   replaced=true
   g.contacts.emit(g,"glass",knob,-13.)
 else:
  _hand(g,m,0,end+r*Vector3(-.31,.043,.081),-.32,reach)
 var pick=stock.global_position
 if fruit:
  pick+=r*Vector3(.042,-.251-.105*k,.19-.006*k)
  pick+=r*Vector3(.066,-.036,.067)*take
 else:
  # Reach vertically into the opening before lifting past the lip.
  var dip=smoothstep(.90,1.08,t)-take
  pick+=U*lerpf(.308,.016+.0395*k,dip)+r.z*.018*take
 var p=pick.lerp(end,move)
 p.y=lerpf(pick.y,end.y,settle if not fruit else smoothstep(1.35,1.97,t))
 model.visible=t>=1.08
 if is_instance_valid(tier):tier.visible=not model.visible
 model.global_transform=Transform3D(r*Basis(U,PI if fruit else 0.),p)
 var tilt=lerpf((-1.34+.35*take if not fruit else high*.90),-.93,move)
 var grip=p+U*(.01 if fruit else .027)+r*Vector3(.012,-.09*sin(tilt),.09*cos(tilt))*s
 _hand(g,m,1,grip,tilt,contact)
 if t>=2.37:
  reset()
  return true
 return false
