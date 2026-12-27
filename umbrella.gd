extends RefCounted

# Local metres at the adult rig’s reference height. The grip frame is shared
# by the shaft, wrapped fingers and wrist socket, including during deployment.
const Craft=preload("res://craft.gd")
const HandForm=preload("res://hand_form.gd")
const U=Vector3.UP
const WRIST=Vector3(.044,-.025,.075)
const CROWN=.973
const SPAN=.598
const DROP=.218
const RIBS=8
const METAL=Color("8e918f")
const DARK=Color("343638")
const WOOD=Color("5c3d2a")
const BRASS=Color("b99255")
const COLOURS=["202737","29332f","30242f","242229","2c3444"]
var requested=false
var cache={}

func _new_mesh(parent,key):
 var node=MeshInstance3D.new()
 node.mesh=cache[key]
 parent.add_child(node)
 return node

func _pole(parent):
 if cache.has("pole"):return _new_mesh(parent,"pole")
 var b=Craft.new()
 b.anatomical=true
 b.rod(U*.061,U*CROWN,.0068,METAL,.0059,10)
 b.rod(U*(CROWN-.036),U*(CROWN+.074),.009,DARK,.006,10)
 b.rod(U*(CROWN-.022),U*(CROWN+.011),.024,DARK,.018,12)
 b.rod(U*(CROWN+.012),U*(CROWN+.022),.014,METAL,.009,10)
 b.egg(U*(CROWN+.074),Vector3.ONE*.006,DARK,8,5)
 b.rod(U*(-.105),U*.087,.0168,WOOD,.0176,14)
 for h in [-.099,.069,.081]:
  b.rod(U*h,U*(h+.005),.0188,BRASS,.0188,14)
 b.rod(U*.086,U*.094,.017,DARK,.007,12)
 # A short J handle curves towards the outside of the palm.
 var last=U*(-.104)
 var radial=Vector3(.71,0.,-.704).normalized()
 var lateral=radial.cross(U)
 var prior=[]
 var prior_normals=[]
 for j in 23:
  var angle=j*PI/22.
  var away=-radial*cos(angle)-U*sin(angle)
  last=U*(-.104)+radial*.041+away*.041
  var row=[]
  var ns=[]
  for k in 15:
   var a=k*TAU/14.
   var normal=away*cos(a)+lateral*sin(a)
   ns.append(normal)
   row.append(last+.016*normal)
   if j and k:
    var first=b.normals.size()
    b.face(prior[k-1],prior[k],row[k],row[k-1],WOOD)
    b.normals[first]=prior_normals[k-1]
    b.normals[first+1]=prior_normals[k]
    b.normals[first+2]=normal
    b.normals[first+3]=ns[k-1]
  prior=row
  prior_normals=ns
 b.rod(last,last+U*.028,.0159,WOOD,.0148,10)
 b.rod(last+U*.022,last+U*.028,.0158,BRASS,.0158,10)
 b.egg(last+U*.03,Vector3(.015,.008,.015),WOOD,10,6)
 var pole=b.flush(parent)
 cache["pole"]=pole.mesh
 return pole

func _hand(parent,skin:Color):
 var key="hand"+skin.to_html(false)
 if cache.has(key):return _new_mesh(parent,key)
 var b=Craft.new()
 b.anatomical=true
 # Turn the longest fingers underneath the opposing thumb. The little
 # finger sits lower and has a shorter arc around the 35 mm handle.
 var knuckles=[]
 for i in 4:
  var y=[.030,.010,-.008,-.025][i]
  var pad=[.010,.0104,.0097,.0085][i]
  var a=[2.43,2.86,2.73,2.22][i]
  var base=Vector3(.036,y,[-.004,-.009,-.006,.004][i])
  var end=Vector3(cos(a),0.,-sin(a))
  var rise=[.005,.001,.000,.002][i]
  var tip=end*(.0166+pad)+U*(y+rise)
  knuckles.append(base)
  var first=Vector3([.015,.013,.015,.020][i],y+rise*.4,-.026)
  var last=Vector3([-.007,-.010,-.009,-.003][i],y+rise*.8,-.028)
  HandForm.digit(b,[base,first,last,tip],skin,pad,end)
 HandForm.palm(b,WRIST,knuckles,skin,Vector3.RIGHT,.019)
 HandForm.digit(b,[Vector3(.035,.011,.049),Vector3(.008,.029,.037),
  Vector3(-.021,.039,.027),Vector3(-.0295,.036,.003)],
  skin,.014,Vector3(-.91,.38,.16),true)
 var palm=b.flush(parent)
 palm.name="CurledFingers"
 cache[key]=palm.mesh
 return palm

func _rim(k,t,seam=0.):
 var angle=k*TAU/RIBS
 var radius=SPAN*t*(1.-seam*.043*t)
 var sag=DROP*(.157*t+.843*t*t)
 return Vector3(sin(angle)*radius,-sag+.008*seam*t*t,cos(angle)*radius)

func _cloth(parent,variant):
 if cache.has(variant):return _new_mesh(parent,variant)
 var b=Craft.new()
 var dye=Color(COLOURS[variant])
 var bands=[.008,.15,.31,.49,.63,.76,.87,.942,.967,.986,1.]
 for i in RIBS:
  for j in 6:
   var u=j/6.
   var v=(j+1)/6.
   var a=sin(u*PI)
   var c=sin(v*PI)
   for k in range(1,bands.size()):
    var l=bands[k-1]
    var h=bands[k]
    var yarn=dye*(.96+.06*(i%2)+.087*sin((i+u)*5.))
    if k==9:yarn=dye.lerp(Color("a6a099"),.247)
    if k==10:yarn=dye*.68
    b.face(_rim(i+u,l,a),_rim(i+u,h,a),_rim(i+v,h,c),_rim(i+v,l,c),yarn)
  var previous=_rim(i,0.)-U*.007
  for k in range(1,11):
   var edge=_rim(i,k*.1)-U*.007
   b.rod(previous,edge,.0037,METAL,.0033,5)
   previous=edge
  b.egg(previous,Vector3(.006,.009,.006),METAL,7,5)
 var cloth=b.flush(parent)
 cloth.name="EightPanelCanopy"
 cache[variant]=cloth.mesh
 return cloth

func _links(parent):
 if cache.has("struts"):return _new_mesh(parent,"struts")
 var b=Craft.new()
 for k in RIBS:
  var link=_rim(k,.413)
  link.y=.2
  b.rod(Vector3.ZERO,link,.0035,METAL,.003,5)
 b.rod(U*(-.033),U*.014,.012,DARK,.012,10)
 b.rod(U*.003,U*.009,.014,METAL,.014,10)
 var links=b.flush(parent)
 cache["struts"]=links.mesh
 return links

func _build(m):
 if m.has("umbrella"):return m.umbrella
 var node=Node3D.new()
 node.name="Umbrella"
 node.visible=false
 m.root.add_child(node)
 _pole(node)
 _hand(node,m.profile.skin)
 var cloth=_cloth(node,posmod(m.profile.seed,COLOURS.size()))
 cloth.position=U*CROWN
 var links=_links(node)
 var state={"node":node,"cloth":cloth,"links":links,"lift":0.,"wind":Vector3.ZERO,"open":0.,"owned":false}
 # Stagger the crowd independently of the game RNG or simulation rate.
 state.raise_delay=.04+.235*fposmod(float(m.profile.seed)*.61803399,1.)
 state.stow_delay=.012+.112*fposmod(float(m.profile.seed)*.41421356,1.)
 state.request=false
 state.delay=0.
 m.umbrella=state
 return state

# Regular and regional walkers already own their gear. Also equip the
# workers whose jobs allow them to step out, before weather can change.
func prepare_workers(g):
 for i in range(1,5):_build(g.cast[i])

func prepare(w):
 w.m.regular_walker=true
 var a=_build(w.m)
 w["shade"]=a.node

func _under_roof(g,point):
 if g.get("events") and g.events.site.sheltered(point):return true
 if g.inside(point) or g.room_for(point)!="":return true
 # The front veranda extends beyond the interior trigger.
 for i in g.house_sites.size():
  var d=point-g.house_sites[i]
  if absf(d.x)>5. or absf(d.z)>5.:continue
  var half=g.house_radii[i]
  if absf(d.x)<half.x+.25 and absf(d.z)<half.y+.25:return true
 return false

func tick_walker(g,w,dt):
 if not w.m.has("umbrella") or not w.has("shade"):prepare(w)
 var m=w.m
 if not m.root.visible:return
 var state=m.umbrella
 if not g.raining and state.lift==0. and not state.request:return
 var outside=not _under_roof(g,m.root.global_position) and w.get("service","") not in ["CHAYA","BREW","DRINK","DONE"]
 _react(m,dt,g.raining and outside,not outside)
 # finish_people solves the wrist after gait, greetings and idle gestures.

func toggle(g):
 requested=not requested
 if not requested:g.message("Umbrella put away")
 elif _under_roof(g,g.actor.position):g.message("Umbrella ready for when you step outside")
 elif g.tea:g.message("Umbrella ready after the tea delivery")
 else:g.message("Umbrella open     4   Put away")

func covered(m):
 return m.has("umbrella") and m.umbrella.open>.8 and m.umbrella.node.visible

# NPCs notice rain at slightly different times. The player and interruptions
# (taking a cup, stepping indoors) must still respond immediately.
func _react(m,dt,up,interrupt):
 var a=m.umbrella
 if interrupt:
  a.request=false
  a.delay=0.
 elif up!=a.request:
  a.request=up
  a.delay=a.raise_delay if up else (a.stow_delay if a.lift>0. else 0.)
 if a.delay>0.:
  var wait=minf(dt,a.delay)
  a.delay-=wait
  dt-=wait
  if dt<=0.:return
 _step(m,dt,up,interrupt)

func _step(m,dt,up,interrupt):
 var a=m.umbrella
 a.lift=0. if interrupt else move_toward(a.lift,float(up),dt*(1.46 if up else 1.99))
 a.node.visible=a.lift>0.
 if not a.node.visible:
  a.open=0.
  if a.owned and not m.get("ride_active",false):m.hands[1].visible=true
  a.owned=false

func apply(g,m,dt):
 if m.root==g.hero.root:
  if not requested and not m.has("umbrella"):return
  if not m.has("umbrella"):_build(m)
  var busy=(g.get("village_dog")!=null and g.village_dog.petting) or (g.get("well")!=null and g.well.busy) or (g.get("fauna")!=null and not g.fauna.handling.is_empty()) or (g.get("paddy")!=null and not g.paddy.action.is_empty()) or (g.get("cafe")!=null and g.cafe.locked()) or g.mode!="foot" or g.swimming.blend>.02 or g.swimming.get("air") or not g.board.is_empty() or g.tea or g.hand_anim>0. or g.call_gesture>0.
  if g.get("events") and (g.events.motion.action or g.events.rhythm):busy=true
  var roof=not busy and _under_roof(g,m.root.global_position)
  _step(m,dt,requested and not busy and not roof,busy or (roof and g.inside(m.root.global_position)))
 elif m.get("pedestrian",false) and not m.get("passenger",false) and not m.get("regular_walker",false):
  # Villagers carrying tea may leave the counter to go home. Free the
  # hand for their cup and keep the canopy stowed under the shop roof.
  if not g.raining and not m.has("umbrella"):return
  if not m.has("umbrella"):_build(m)
  var occupied=m.get("holding_cup",false) or m.lap_mix>.2 or m.get("ride_active",false)
  var inside=occupied or _under_roof(g,m.root.global_position)
  _react(m,dt,g.raining and not inside,inside)
 if m.has("umbrella") and m.umbrella.lift>0.:
  _place(g,m,m.umbrella,dt)

func _place(g,m,a,dt):
 var root=m.root
 var amount=smoothstep(.01,.51,a.lift)
 var unfolded=smoothstep(.49,.96,a.lift)
 var t=g.game_time+.007*m.profile.seed
 var moving=m.get("stride",0.)
 var gait=m.phase*TAU
 a.wind=a.wind.lerp(m.get("breeze",Vector3.ZERO),1.-exp(-dt*3.4))
 var lean=Vector3(-.127+a.wind.x*.074+.015*sin(t*1.28)+.013*moving*cos(gait),1.,.171+a.wind.z*.055+.019*moving*sin(gait))
 # Spread the ribs out in front first. A half-open canopy must clear
 # the face before the shaft can tilt back over the carrier.
 var over_head=smoothstep(.77,.997,a.lift)
 var lift_axis=Vector3(.45,.82,-.47).lerp(Vector3(.091,.988,-.13),amount)
 var axis=lift_axis.lerp(lean,over_head).normalized()
 var side=axis.cross(Vector3.BACK).normalized()
 var basis=Basis(side,axis,side.cross(axis))
 var shoulder=root.to_local(m.arms[1].global_position)
 var wrist=m.hands[1].global_position
 var sway=.01*moving*sin(gait)+.008*sin(1.83*t)
 var centre=Vector3(.244+.014*sin(gait)*moving,shoulder.y-.112+sway,minf(-.312,shoulder.z-.277))
 centre+=Vector3(.061,.129,-.114)*(1.-over_head)
 # A runner leans far forward and can turn to look at the player.
 # Slide the grip away from the moving head before solving the elbow.
 var skull=root.to_local(m.head.get_node("Portrait").to_global(Vector3(0.,.16,-.005)))
 var gap=(skull-centre).slide(axis)
 if gap.length()<.24:centre-=gap.normalized()*(.24-gap.length())
 var goal=centre+basis*WRIST
 var reach=root.to_local(wrist).lerp(goal,amount)
 reach.x+=.115*sin(amount*PI)
 var factor=root.global_basis.x.length()
 var arm=m.arms[1]
 var fore=m.fore[1]
 var elbow=g.limb_joint(arm.global_position,root.to_global(reach),root.global_basis*Vector3(.54,-1.,.43),.284*factor,.23*factor)
 g.aim_down(arm,elbow-arm.global_position,factor)
 g.aim_down(fore,root.to_global(reach)-elbow,factor)
 if m.has("nuance"):
  # Conversation pauses gait. Let the pre-gesture pose restore next
  # tick, including shirt and shoulder offsets on this IK arm.
  for history in m.nuance.rest:
   if history[0]==arm or history[0]==fore:history[2]=history[0].transform
 m.hands[1].visible=false
 a.owned=true
 # Use the wrist AFTER solving. At the limits of reach the handle always
 # follows the hand, even if the target itself cannot be reached.
 a.node.transform=Transform3D(basis,root.to_local(m.hands[1].global_position)-basis*WRIST)
 if a.open!=unfolded or unfolded==0.:
  var spread=lerpf(.057,1.,unfolded)
  var drop=sqrt(SPAN*SPAN*(1.-spread*spread)+DROP*DROP)
  a.cloth.scale=Vector3(spread,drop/DROP,spread)
  var link=_rim(0,.413)
  var rise=sqrt(.307*.307-link.z*link.z*spread*spread)
  a.links.position=U*(CROWN+link.y*drop/DROP-.007-rise)
  a.links.scale=Vector3(spread,rise/.2,spread)
  a.open=unfolded

 if m.root==g.hero.root and g.get("cam")!=null:
  _camera_visibility(g.cam,m,a,dt)

func _camera_visibility(camera,m,a,dt):
 var from=a.node.to_local(camera.global_position)
 var focus=a.node.to_local(m.head.get_node("Portrait").to_global(U*.105))
 var alpha=0.
 if a.open>.12 and from.y>focus.y+.08:
  # Check the camera's line to the eyes against the sloping canopy.
  # Separate materials let us fade just this player's fabric on GL.
  var ray=from-focus
  for i in 6:
   var r=i*.2
   var plane=CROWN-r*r*DROP*a.cloth.scale.y
   var t=(plane-focus.y)/ray.y
   if t<=0. or t>=1.01:continue
   var point=focus+ray*t
   var distance=Vector2(point.x,point.z).length()-SPAN*r*a.cloth.scale.x
   alpha=maxf(alpha,.68*(1.-smoothstep(-.075,.095,distance)))
 a.fade=lerpf(a.get("fade",0.),alpha,1.-exp(-dt*13.))
 if a.fade<.009:
  if a.cloth.material_override:a.cloth.material_override=null
  return
 if not a.has("translucent"):
  a.translucent=a.cloth.mesh.surface_get_material(0).duplicate()
  a.translucent.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 a.translucent.albedo_color=Color(1.,1.,1.,1.-a.fade)
 a.cloth.material_override=a.translucent
