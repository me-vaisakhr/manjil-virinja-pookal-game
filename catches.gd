extends RefCounted

# Player and shoreline stay put. Only the rig and the selected bird are
# controlled here. All inventory changes go through the village save.
const U=Vector3.UP
const C=preload("res://craft.gd")
const Nuance=preload("res://nuance.gd")
var stage=""
var timer=0.
var elapsed=0.
var rig=0
var target=Vector3.ZERO
var origin=Vector3.ZERO
var line
var prize
var fin
var tension=.2
var progress=0.
var pulling=false
var bird=-1
# Distances in this small patch of yard are in avatar lengths. Local
# X follows screen right, Y is depth along the player's initial gaze.
const LIMIT=.86
const SCOOP_TIME=1.12
const FLINCH=.62
var heading=0.
var frame=Basis.IDENTITY
var held={}
var stride=0.
var pace=0.
var lane=0.
var path_from=Vector2.ZERO
var hen_at=Vector2.ZERO
var goal=Vector2.ZERO
var dart_height=0.
var dart_time=0.
var dart_length=0.
var linger=0.
var fake_out=false
var cooldown=0.
var misses=0
var ready=false
var grasp_from=Vector3.ZERO
var window=0.
var fed=false
var camera_yaw=0.
var camera_pitch=0.
var camera_distance=0.
var casting_from=Vector3.ZERO
const FLIGHT=.68
const LAND_TIME=2.6
var rod_tip
var line_end
var afloat=Vector3.ZERO
var landing=0.
var course=0.
var breach=false
var swing=0.
var reeling_time=8.

func busy():
 return stage!=""

func branch_near(g):
 if g.stock.get("branch",0)>0 or g.stock.get("rod",0)>0:return false
 for tree in g.groves.orchards:
  if tree.center.distance_squared_to(g.pos)<3.8*3.8:return true
 return false

func nearest_hen(g):
 var best=2.47
 var found=-1
 for i in g.fowl.size():
  var h=g.fowl[i]
  if not h.body.visible or h.spooked>0. or int(g.flags.get("hen_%d"%i,-1))==g.day:continue
  var d=h.body.position.distance_to(g.pos)
  if d<best:
   best=d
   found=i
 return found

# Use the surveyed river bed, not the rectangle of the water shader.
func cast_point(g):
 var p=g.pos
 if absf(p.x-28.75)>42. or absf(p.z)>g.CHANNEL_LIMIT or g.swimming.wet:return null
 if absf(p.z-g.closest_span(p.z))<4.1:return null
 for west in [true,false]:
  var x=g.bank_at(p.z,west)
  var sign_x=1. if west else -1.
  var reach=(x-p.x)*sign_x
  if reach< -2.2 or reach>3.45:continue
  # Fan away from the canoe and bridge. The camera can aim upstream
  # or downstream, but a player looking inland can still cast straight out.
  var aim=-cos(g.yaw)*smoothstep(.05,.77,-sin(g.yaw)*sign_x)
  var length0=[3.8,4.9,6.2][clampi(int(g.stock.get("rod",0)),0,2)]
  for off in [aim*2.75,0.,-2.7,2.7,-4.2,4.2]:
   var z=p.z+off
   if absf(z)>g.CHANNEL_LIMIT or absf(z-g.closest_span(z))<4.25:continue
   var at=Vector3(g.bank_at(z,west)+sign_x*clampf(length0-reach,2.75,6.6),-.21,z)
   var boat=g.canoe.to_local(at)
   if absf(boat.x)<1.2 and absf(boat.z)<3.9:continue
   if g.river_depth(at.x,at.z)>.29:return at
 return null

func prompt(g):
 if g.mode!="foot" or g.active not in ["","Fishing"] or g.groves.holding:return false
 if not g.fauna.handling.is_empty() or not g.paddy.action.is_empty():return false
 if nearest_hen(g)>=0:
  g.active="CatchHen"
  g.prompt="Catch a hen" if g.feeding_time<=0. else "Catch a distracted hen"
  return true
 if cast_point(g)!=null:
  g.active="Fishing"
  if g.stock.get("rod",0)>0:g.prompt="Cast a line"
  elif g.stock.get("thread",0)>0 and g.stock.get("branch",0)>0:g.prompt="Tie branch to thread and cast"
  else:g.prompt="Cast with Mani’s rod"
  return true
 if branch_near(g):
  g.active="Branch"
  g.prompt="Take a fallen branch"
  return true
 return false

func _gather(g):
 if not branch_near(g):return
 g.stock["branch"]=1
 g.hand_anim=1.
 g.finished("A stout mango branch! Buy thread, then press E on either riverbank." if g.stock.get("thread",0)<1 else "Branch and thread ready. Press E by the river to tie a rod.")

func interact(g):
 if g.mode!="foot":return false
 match g.active:
  "Branch":_gather(g)
  "CatchHen":chase(g)
  "Fishing":cast(g)
  _:return false
 return true

func handle(g,e):
 if g.frozen or g.help or g.show_map or g.dialogue!="" or g.viewer!=null or g.wardrobe!=null or g.playback.opened:return false
 if not busy():
  if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_B and g.mode=="foot" and g.active in ["Branch","Grove"] and not g.groves.holding and branch_near(g):
   _gather(g)
   return true
  return false
 if e is InputEventKey:
  if bird>=0 and e.keycode in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
   if e.pressed:held[e.keycode]=true
   else:held.erase(e.keycode)
   return true
  if e.keycode==KEY_P:
   pulling=false
   held.clear()
  if e.keycode in [KEY_P,KEY_F]:return false
  if not e.pressed and e.keycode==KEY_E:pulling=false
  elif e.pressed and not e.echo:
   if e.keycode==KEY_ESCAPE:
    stop(g)
    g.message("Back on your feet.",1.5)
   else:press(g,e.keycode)
 return true

func _begin(g,mode,look):
 camera_yaw=g.yaw
 camera_pitch=g.pitch
 camera_distance=g.dist
 origin=g.actor.position
 g.mode=mode
 g.speed=0.
 g.actor.velocity=Vector3.ZERO
 g.yaw=atan2(origin.x-look.x,origin.z-look.z)
 g.hero.root.position=origin
 g.hero.root.rotation.y=g.yaw
 # Look past the shoulder so the avatar never hides the bird or float.
 g.yaw+=.32 if mode=="hen" else .34
 g.pitch=.88 if mode=="hen" else .25
 g.dist=3.95 if mode=="hen" else 4.15
 g.active=""
 g.prompt=""
 g.left=0.
 elapsed=0.
 timer=0.
 progress=0.
 pulling=false

func cast(g):
 if busy() or g.mode!="foot":return
 var at=cast_point(g)
 if at==null:
  g.message("Step onto a clear bank beside the river.")
  return
 rig=clampi(int(g.stock.get("rod",0)),0,2)
 if rig==0 and g.stock.get("thread",0)>0 and g.stock.get("branch",0)>0:
  g.stock["thread"]-=1
  g.stock["branch"]-=1
  g.stock["rod"]=1
  rig=1
  g.save_game()
 afloat=at
 landing=0.
 breach=false
 target=at
 _begin(g,"fish",target)
 course=g.hero.root.rotation.y
 stage="wait"
 g.bite=-1.
 g.cast_time=g.rr(1.95,4.05)
 casting_from=g.hero.root.to_global(Vector3(.17,1.47,-.68))
 g.fish_float.position=casting_from
 g.fish_float.visible=true
 tension=.2
 _make_rig(g)
 pose(g)

func _splash(g):
 var p=g.fish_float.position
 g.fishing_wave=0.
 var tug=stage in ["reel","land"]
 g.disturbance.disturb(g,p,Vector3.ZERO,.23 if tug else .09)
 if tug:
  g.contacts.emit(g,"splash",p,-11.)

func _make_rig(g):
 var b=C.new()
 var wood=Color("a97142") if rig==1 else Color("404743")
 b.rod(-U*.23,U*.94,.033,wood,.022)
 if rig==1:b.rod(U*.91,U*1.13+Vector3(.08,0,.043),.017,wood,.005)
 for at in [-.18,.14,.93]:
  var r=.036 if at<.9 else (.025 if at<1. else .014)
  b.rod(U*at,U*(at+.05),r,Color("efc265"))
 g.rodmesh=b.flush(g)
 b.rod(Vector3.ZERO,U*1.34,.022,wood.lightened(.14),.009)
 b.rod(U*1.25,U*1.3,.015,Color("efc265"))
 rod_tip=b.flush(g.rodmesh,U*.94)
 b.rod(Vector3.ZERO,U,.009,Color("fff5dd"),.005,5)
 line=b.flush(g)
 line_end=line.duplicate()
 g.add_child(line_end)
 # Olive pearlspot with barred flanks, copper fins and a forked tail.
 b.egg(Vector3.ZERO,Vector3(.07,.128,.218),Color("77a487"))
 for k in [-1.,1.]:
  for j in range(-2,3):
   var z=.051*j
   b.egg(Vector3(k*(.068-.002*j*j),0,z),Vector3(.009,.093,.014),Color("365644"))
   b.egg(Vector3(k*(.076-.002*j*j),.033,z),Vector3.ONE*.011,Color("ffc777"))
  b.egg(Vector3(k*.048,.037,-.15),Vector3.ONE*.019,Color("172117"))
  b.face(Vector3(k*.046,.03,-.1),Vector3(k*.13,-.045,-.01),Vector3(k*.124,-.04,.063),Vector3(k*.057,0,0),Color("c18346"))
 for j in 10:
  var z=-.131+.026*j
  var top=.166-.56*absf(z)
  b.face(Vector3(0,.065,z),Vector3(0,top,z),Vector3(0,top-.008,z+.025),Vector3(0,.065,z+.026),Color("bd8845"))
 prize=b.flush(g)
 fin=preload("res://river_fish.gd").tail(prize)
 prize.visible=false

func _band():
 var center=.52+.107*sin(elapsed*2.37)
 var width=.205 if rig>=2 else .151
 return Vector2(center-width,center+width)

func _green():
 var zone=_band()
 return tension>=zone.x and tension<=zone.y

func chase(g):
 if busy() or g.mode!="foot":return
 bird=nearest_hen(g)
 if bird<0:return
 var h=g.fowl[bird]
 h.chasing=true
 target=h.body.position
 _begin(g,"hen",target)
 heading=g.hero.root.rotation.y
 frame=Basis(U,heading).scaled(Vector3.ONE*(g.hero.profile.height/178.))
 var local=frame.inverse()*(target-origin)
 hen_at=Vector2(local.x,-local.z)
 stage="chase"
 held.clear()
 lane=0.
 stride=0.
 pace=0.
 cooldown=0.
 misses=0
 ready=false
 swing=0.
 fed=g.feeding_time>0. and target.distance_to(g.feeding_point)<6.
 window=14. if fed else 10.
 timer=window
 _dart(g)

func _dart(g,flushed=false):
 # A bird pressed on one side breaks into the open. Occasionally it
 # doubles back before committing. It must stop to peck between dashes.
 var edge=-signf(lane) if absf(lane)>.23 else -signf(hen_at.x)
 if edge==0. or g.rr(0.,1.)<.16:edge=1. if g.rr(0.,1.)>.5 else -1.
 path_from=hen_at
 goal=Vector2(edge*g.rr(.46,.81),g.rr(.55,.65))
 fake_out=not flushed and not fed and elapsed>0. and g.rr(0.,1.)<.42
 dart_time=0.
 dart_height=.95 if flushed else .76
 dart_length=.47+.28*goal.distance_to(hen_at)+(.27 if fake_out else 0.)+(.19 if fed else 0.)
 linger=g.rr(.58,.87)+(.66 if fed else 0.)+minf(.29,.095*misses)
 if flushed:dart_length=maxf(.91,dart_length)

func reach():
 return .26+(.065 if fed else 0.)

func in_reach():
 return stage=="chase" and elapsed>.35 and cooldown<=0. and hen_at.y<=.76 and absf(hen_at.x-lane)<=reach()

func press(g,key):
 if stage=="chase":
  if key!=KEY_E or cooldown>0.:return
  if in_reach():
   stage="scoop"
   Nuance.feel(g.hero,"joy",SCOOP_TIME+.7,.87)
   grasp_from=g.fowl[bird].body.position
   timer=SCOOP_TIME
   held.clear()
   g.sound(524,.16,1.15)
  else:
   misses+=1
   cooldown=FLINCH
   ready=false
   _dart(g,true)
   g.sound(281,.16,.64)
  return
 if key!=KEY_E:return
 match stage:
  "wait":_miss(g,"You caught a ripple. Wait until the float dives!")
  "bite":
   if rig==0:
    _lift(g)
    return
   stage="reel"
   Nuance.feel(g.hero,"resolve",2.45,.87)
   elapsed=0.
   timer=reeling_time
   pulling=true
   g.sound(452,.22,1.63)
  "reel":pulling=true

func _lift(g):
 stage="land"
 Nuance.feel(g.hero,"joy",LAND_TIME)
 timer=LAND_TIME
 target=g.fish_float.position
 g.fish_float.hide()
 prize.visible=true
 _bring_in(g,0.)
 _splash(g)

func _bring_in(g,t):
 landing=t
 var side=g.hero.root.global_basis.x.normalized()
 var pull=smoothstep(.0,.73,t)
 var lift=smoothstep(.24,.66,t)
 var grab=smoothstep(.59,.8,t)
 var dart=sin(15.*t)*(1.-smoothstep(.24,.69,t))
 var palm=g.hero.root.to_global(Vector3(-.32,1.28,-.371))
 var mouth=target.lerp(palm,pull)+side*(.43*dart-.17*sin(PI*pull))
 mouth.y=lerpf(target.y+.16*absf(dart),palm.y,lift)+.34*sin(PI*lift)
 g.fish_float.position=mouth
 var shake=(1.-.74*grab)*sin(t*57.)
 prize.rotation=Vector3(lerpf(.13,1.38,lift)+.12*shake,course+PI+.57*dart+.36*shake,.37*shake)
 prize.position=mouth+prize.basis.z*.203
 fin.rotation.y=.86*sin(76.*t+.68*dart)*(1.-.76*grab)
 if t>=.285 and not breach:
  breach=true
  _splash(g)
 # Orbit to the receiving hand as it rises. Keep the fish clear of the back.
 var focus=smoothstep(.08,.8,t)
 g.yaw=course+.34-1.58*focus
 g.pitch=.31-.21*focus
 g.dist=4.15-2.05*focus

func tick(g,dt):
 if not busy():return
 elapsed+=dt
 timer-=dt
 match stage:
  "wait":
   g.cast_time-=dt
   var flight=clampf(elapsed/FLIGHT,0.,1.)
   g.fish_float.position=casting_from.lerp(target,flight)+U*4.905*FLIGHT*FLIGHT*flight*(1.-flight)
   if elapsed>=FLIGHT:
    var drift=g.current_at(afloat)*minf(dt,elapsed-FLIGHT)
    var next=afloat+drift
    var local=g.canoe.to_local(next)
    if (absf(local.x)>1.05 or absf(local.z)>3.7) and g.river_depth(next.x,next.z)>.2 and absf(next.z-g.closest_span(next.z))>4.:
     afloat=next
    g.fish_float.position=afloat
    g.fish_float.position.y=g.wave_height(afloat,g.water_clock)+.008
    if elapsed-dt<FLIGHT:
     _splash(g)
     if g.cast_time>0.:Nuance.feel(g.hero,"peace",g.cast_time,.76)
     g.sound(159,.18,1.89,.15)
   if g.cast_time<=0.:
    target=afloat
    stage="bite"
    g.bite=1.56
    Nuance.feel(g.hero,"wonder",g.bite,.94)
    g.fish_float.position.y=-.46
    _splash(g)
    g.sound(310,.32,2.69)
  "bite":
   g.bite-=dt
   if g.bite<=0.:_miss(g,"The bait was delicious. The fish sends its thanks!")
  "reel":
   tension=clampf(tension+dt*((.65 if pulling else -.44)+.11*sin(elapsed*4.6)),0.,1.)
   if _green():progress=minf(1.,progress+dt/1.74)
   var surge=sin(elapsed*3.4+.7*sin(elapsed*2.3))
   var run=target.lerp(origin,.32*progress)
   run.y=-.26+.047*sin(elapsed*9.)
   run.z+=surge*(.76-.49*progress)
   g.fish_float.position=g.fish_float.position.lerp(run,1.-exp(-dt*9.))
   prize.visible=true
   prize.rotation=Vector3(.22,course+PI+surge*.62,.23*surge)
   prize.position=g.fish_float.position+prize.basis.z*.203
   fin.rotation.y=.74*sin(22.*elapsed+surge)
   if absf(surge)>.94 and g.fishing_wave>.52:_splash(g)
   if tension>=1.:_miss(g,"Too tight! The hook slipped. Release E sooner.")
   elif timer<=0.:_miss(g,"It wriggled free. Stay in the green longer.")
   elif progress>=1.:
    _lift(g)
  "land":
   _bring_in(g,clampf(1.-timer/LAND_TIME,0.,1.))
   if timer<=0.:_land(g)
  "chase","scoop":
   _bird_motion(g,dt)
   if timer<=0.:
    if stage=="scoop":
     g.flags["hen_%d"%bird]=g.day
     g.flock_presence(bird,false)
     g.stock["chicken"]=int(g.stock.get("chicken",0))+1
     stop(g)
     g.finished("One very opinionated chicken! Sell it at the market.")
    else:_miss(g,"She slipped away! Walk up and press E to try again.")

func _ground(g,x,z):
 var p=origin+frame*Vector3(x,0.,-z)
 p.y=g.surface_height(p.x,p.z)
 return p

func _bird_motion(g,dt):
 var h=g.fowl[bird]
 # The global look controls also use arrow keys. Keep the chase frame
 # fixed for the whole attempt, then return the original camera on exit.
 g.yaw=heading+.32
 g.pitch=.88
 var motion=0.
 var alarm=false
 var lift=0.
 if stage=="chase":
  cooldown=maxf(0.,cooldown-dt)
  var axis=int(held.has(KEY_D) or held.has(KEY_RIGHT))-int(held.has(KEY_A) or held.has(KEY_LEFT))
  pace=move_toward(pace,axis*1.62 if cooldown<.28 else 0.,dt*14.)
  var old=lane
  lane=clampf(lane+pace*dt,-LIMIT,LIMIT)
  stride+=(lane-old)*PI/.29
  if lane==old:pace=0.
  dart_time+=dt
  var t=clampf(dart_time/dart_length,0.,1.)
  var q=smoothstep(.26 if fake_out else 0.,1.,t)
  var before=hen_at
  hen_at=path_from.lerp(goal,q)
  # Bow away during a crossing, then come back within arm's length.
  hen_at.y+=sin(PI*t)*dart_height
  if fake_out and t<.49:hen_at.x-=signf(goal.x)*.205*pow(sin(PI*t/.49),2.)
  var delta=hen_at-before
  motion=delta.length()/maxf(dt,.0001)
  alarm=motion>2.1 or cooldown>0.
  var face=atan2(-delta.x,delta.y) if motion>.09 else PI+.38*signf(hen_at.x)
  h.body.rotation.y=lerp_angle(h.body.rotation.y,heading+face,1.-exp(-dt*13.))
  h.body.position=_ground(g,hen_at.x,hen_at.y)
  if dart_time>=dart_length+linger:_dart(g)
  var aligned=in_reach()
  if aligned and not ready:g.sound(719,.12,.61,.12)
  ready=aligned
 else:
  swing=clampf(1.-timer/SCOOP_TIME,0.,1.)
  lift=smoothstep(.33,.84,swing)
  var cradle=origin+frame*Vector3(lane,.807,-.376)
  h.body.position=grasp_from.lerp(cradle,lift)
  h.body.rotation.y=lerp_angle(h.body.rotation.y,heading+PI,1.-exp(-dt*9.))
  alarm=swing<.28
 preload("res://hens.gd").animate(h,dt,motion,fed,alarm,lift)

func pose(g):
 var h=g.hero
 if bird>=0:
  h.root.rotation.y=heading
  h.root.position=_ground(g,lane,0.)
  var lift=smoothstep(.33,.84,swing)
  var grab=smoothstep(0.,.29,swing)
  var lunge=sin(PI*cooldown/FLINCH)
  var step_weight=clampf(absf(pace)/1.62,0.,1.)*(1.-grab)
  var crouch=lerpf(.28+.49*lunge+.04*step_weight*absf(sin(stride)),.87,grab)
  preload("res://mango_drape.gd").bend(g,h,lerpf(crouch,.04,lift))
  var chest=g.fowl[bird].body.position+U*.224
  var watch=clampf(hen_at.x-lane,-.59,.59)
  h.head.rotation.y=-watch*.71*(1.-lift)
  for k in 2:
   var sign_x=k*2.-1.
   if step_weight>.001:
    var phase=stride+PI*k
    var foot=h.root.to_global(Vector3(sign_x*.13-.08*cos(phase)*step_weight,0.,0.))
    foot.y=g.surface_height(foot.x,foot.z)+frame.x.length()*(.061+.078*step_weight*maxf(0.,sin(phase)))
    g.plant(h,k,foot,-frame.z)
   var wait_at=h.root.to_global(Vector3(sign_x*(.38-.19*lunge)+watch*.24,.77-.47*lunge,-.48-.19*lunge))
   var wing=chest+frame.x.normalized()*sign_x*.134
   g.reach_hand(h,k,wait_at.lerp(wing,grab))
  if h.has_wrap and step_weight>.001:g.finish_clothes(h)
 elif busy():
  h.root.rotation.y=course
  var load=(tension if stage=="reel" else 0.)
  var pump=sin(elapsed*5.)*load
  var catch_up=smoothstep(.18,.63,landing)
  var brace=.085+.11*load+.17*sin(PI*smoothstep(0.,.48,landing))
  preload("res://mango_drape.gd").bend(g,h,brace)
  h.head.rotation=Vector3(-.18+.09*catch_up,.54*catch_up,0.)
  var grip=h.root.to_global(Vector3(.152,1.16+.18*catch_up+.08*pump,-.38))
  var angle=.34+.04*sin(elapsed*4.)+.39*load+.12*pump+.96*catch_up
  if stage=="wait":angle+=1.12*(1.-smoothstep(.06,.42,elapsed))
  var pole=-h.root.global_basis.z.normalized()*cos(angle)+U*sin(angle)
  g.reach_hand(h,1,grip)
  var hand=grip-pole*.12
  hand=hand.lerp(h.root.to_global(Vector3(-.31,1.13,-.49)),smoothstep(.27,.57,landing))
  hand=hand.lerp(g.fish_float.position,smoothstep(.56,.76,landing))
  g.reach_hand(h,0,hand)
  g.rodmesh.transform=Transform3D(Basis(Quaternion(U,pole)),grip)
  var end=g.fish_float.position+U*(0. if stage=="land" else .135)
  var bend=.07+.26*load+.23*sin(PI*catch_up)
  var upper=pole.lerp((end-rod_tip.global_position).normalized(),bend).normalized()
  rod_tip.global_basis=Basis(Quaternion(U,upper))
  var tip=rod_tip.global_position+upper*1.34
  var middle=tip.lerp(end,.5)-U*(.18 if stage=="wait" else .025)
  _segment(line,tip,middle)
  _segment(line_end,middle,end)

func _segment(node,a,b):
 var delta=b-a
 node.transform=Transform3D(Basis(Quaternion(U,delta.normalized())).scaled_local(Vector3(1,delta.length(),1)),a)

func _miss(g,text):
 Nuance.feel(g.hero,"sorrow",1.48,.72)
 if bird>=0:g.fowl[bird].spooked=1.2
 elif stage!="wait" or elapsed>=FLIGHT:_splash(g)
 stop(g)
 g.sound(332,.37,.34)
 g.message(text)

func _land(g):
 g.fish+=1
 stop(g)
 g.trails.stamp(g,"Village life",0,"Karimeen")
 g.finished("Karimeen caught! Sell it at the market or cook it at home.")

func stop(g):
 if bird>=0:
  var h=g.fowl[bird]
  h.chasing=false
  held.clear()
  g.hero.root.position=g.actor.position
  if h.body.visible:
   # Cancelling during the lift puts her down at the point of capture.
   if stage=="scoop":h.body.position=grasp_from
   g.paws[bird].position=h.body.position
   g.paws[bird].velocity=Vector3.ZERO
  h.body.rotation.z=0.
  h.body.rotation.x=0.
  preload("res://hens.gd").animate(h,0.,0.,false,false)
  bird=-1
 g.fish_float.visible=false
 for obj in [g.rodmesh,line,line_end,prize]:
  if is_instance_valid(obj):
   obj.visible=false
   obj.queue_free()
 g.rodmesh=null
 line=null
 prize=null
 if busy():
  g.yaw=camera_yaw
  g.pitch=camera_pitch
  g.dist=camera_distance
 g.mode="foot"
 g.bite=-1.
 pulling=false
 stage=""

func _yard(h):
 var x=h.size.x*.5
 var y=h.size.y-96.
 var caught=stage=="scoop"
 var color=Color("80e4a6") if ready or caught else h.gold
 var call="Hold A or D to line up"
 if caught:call="Got her!"
 elif cooldown>0.:call="Almost! Try again"
 elif ready:call="E    Scoop now!"
 elif absf(hen_at.x-lane)<=reach():call="Wait for her to come closer"
 var at=h.g.fowl[bird].body.position+U*.62
 if not caught and not h.g.cam.is_position_behind(at):
  var p=h.g.cam.unproject_position(at)
  if Rect2(26,143,h.size.x-52,y-237).has_point(p):
   if ready:
    h.draw_circle(p,19,h.ink)
    h.draw_arc(p,19,0.,TAU,40,color,3.,true)
    h.line_text(p.x,p.y+7,"E",20,color,null,true)
   else:h.diamond(p,10,color)
 h.box(Rect2(x-264,y-69,528,141),h.ink,19)
 h.line_text(x-238,y-42,"BANANA BONUS" if fed else "HEN CHASE",15,h.gold)
 h.line_text(x+238-90,y-42,"Esc   Leave",15,h.mint)
 h.line_text(x,y-42,"%.1f s"%maxf(timer,0.) if not caught else "CAUGHT",16,color,null,true)
 h.line_text(x,y-10,call,23,h.white,h.title,true)
 if caught:
  h.line_text(x,y+31,"Take her to the market",18,h.mint,null,true)
  return
 # Gold tracks the real hen. The moving band is the player's reach.
 h.box(Rect2(x-191,y+14,382,7),Color("47635a"),3)
 var center=x+lane*165.
 var radius=reach()*165.
 h.box(Rect2(center-radius,y+6,2*radius,23),Color("2b9464") if ready else Color("617f77"),8)
 h.draw_line(Vector2(center,y+7),Vector2(center,y+28),h.white,2.)
 var dot=Vector2(x+hen_at.x*165.,y+17.)
 h.draw_circle(dot,10,h.ink)
 h.draw_circle(dot,7,h.gold)
 h.line_text(x-221,y+24,"A",18,h.white,null,true)
 h.line_text(x+221,y+24,"D",18,h.white,null,true)
 h.line_text(x,y+54,"Track the gold dot    ·    E to scoop on green",16,h.mint,null,true)

func draw(h):
 if bird>=0:
  _yard(h)
  return
 var g=h.g
 var x=h.size.x*.5
 var y=h.size.y-104.
 var title=["MANI’S ROD","MANGO BRANCH","SHOP ROD"][clampi(rig,0,2)]
 var text=""
 var detail=""
 var fraction=1.
 var accent=h.gold
 var at=g.fish_float.position+U*.45
 if stage=="wait":
  text="Watch for the float to dip"
  detail="E on the splash    ·    Esc to move along the bank"
  fraction=.5+.5*sin(elapsed*3.4)
  accent=h.mint
 elif stage=="bite":
  text="E    Strike now!"
  detail="A bite! Hook it before it gets away."
  fraction=clampf(g.bite/1.56,0.,1.)
 elif stage=="reel":
  title+="    /    %d%%    /    %.1f s"%[roundi(progress*100.),timer]
  detail="Hold E to pull, release to ease off. Stay in green."
  fraction=progress
 elif stage=="land":
  text="Karimeen!"
  detail="Bringing it in…" if landing<.7 else "Caught at the riverbank"
 if stage in ["bite","wait"] and not g.cam.is_position_behind(at):
  var p=g.cam.unproject_position(at)
  if Rect2(45,170,h.size.x-90,y-290).has_point(p):
   if stage=="wait":
    h.diamond(p,10,h.gold)
   else:
    var key="E"
    h.draw_circle(p,22,h.ink)
    h.draw_arc(p,22,-PI*.5,-PI*.5+TAU*fraction,45,h.gold,4.,true)
    h.line_text(p.x,p.y+7,key,20,h.white,null,true)
 h.box(Rect2(x-267,y-76,534,152),h.ink,20)
 h.line_text(x-239,y-46,title,15,h.gold)
 h.line_text(x+128,y-46,"Esc    Cancel",15,h.mint)
 if stage=="reel":
  var zone=_band()
  h.box(Rect2(x-238,y-19,476,17),Color("435450"),8)
  h.box(Rect2(x+174,y-19,64,17),Color("bf5944"),8)
  h.box(Rect2(x-238+476*zone.x,y-19,476*(zone.y-zone.x),17),Color("5cb888"),7)
  var p=Vector2(x-238+476*tension,y-10)
  h.draw_circle(p,13,h.ink)
  h.draw_circle(p,9,h.gold if _green() else h.white)
 else:h.line_text(x,y-1,text,27,h.white,h.title,true)
 h.line_text(x,y+31,detail,18,h.mint,null,true)
 h.box(Rect2(x-238,y+50,476,6),Color("385448"),3)
 if fraction>.01:h.box(Rect2(x-238,y+50,476*fraction,6),accent,3)
