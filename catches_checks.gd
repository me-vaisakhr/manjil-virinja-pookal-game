extends RefCounted
# Run inside the village test session. Restore inventory, random sequence,
# avatar and flock so legacy quest fixtures see their original world.
static func run(g):
 var c=g.catches
 var original=g.stock
 var original_flags=g.flags
 var point=g.actor.position
 var model=g.hero.root.transform
 var saved=[g.fish,g.hand_anim,g.left,g.notice,g.rng.state,g.feeding_time,g.feeding_point]
 var bird_points=[]
 for i in g.fowl.size():
  bird_points.append([g.fowl[i].body.transform,g.paws[i].transform,g.paws[i].velocity,g.fowl[i].spooked])
 g.stock={}
 g.flags={}
 g.fish=0
 var home=g.groves.orchards[0].center+Vector3(.9,.02,.8)
 g.leave_vehicle(home)
 g.active="Grove"
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=KEY_B
 g.check(c.handle(g,e) and g.stock.get("branch",0)==1,"B takes a fallen branch at a mango tree")
 c.handle(g,e)
 g.check(g.stock.branch==1,"only one branch needed for a reusable rod")
 var spot=Vector3(g.bank_at(92.,false)+.65,.04,92.)
 g.leave_vehicle(spot)
 c.cast(g)
 g.check(c.busy() and c.rig==0 and g.stock.branch==1,"Mani’s loan works on the opposite bank without consuming an untied branch")
 c.stop(g)
 g.stock["thread"]=1
 g.active=""
 g.check(c.prompt(g) and g.active=="Fishing","cast prompt on the far bank away from the village")
 c.interact(g)
 g.check(g.stock.get("rod",0)==1 and g.stock.branch==0 and g.stock.thread==0,"tie one branch and one spool into a reusable rod")
 g.check(g.mode=="fish" and g.actor.position==spot and g.fish_float.position.x<spot.x and g.fish_float.visible,"fishing from the east faces open water without teleporting")
 c.press(g,KEY_E)
 g.check(not c.busy() and g.fish==0 and not g.fish_float.visible,"early strike loses fish and retrieves rig")
 c.cast(g)
 c.tick(g,5.)
 c.tick(g,2.)
 g.check(g.fish==0 and not c.busy(),"idle angler loses the bait")
 c.cast(g)
 c.tick(g,5.)
 c.press(g,KEY_E)
 for i in 125:c.tick(g,.016)
 g.check(g.fish==0 and not c.busy(),"pulling continuously loses the fish")
 for rod in [1,2]:
  g.stock["rod"]=rod
  var west=rod==2
  var z=-105. if west else 92.
  var bank=Vector3(g.bank_at(z,west)+(-.65 if west else .65),.04,z)
  g.leave_vehicle(bank)
  c.cast(g)
  c.tick(g,5.)
  c.press(g,KEY_E)
  var landing=false
  for i in 400:
   if not c.busy():break
   e.keycode=KEY_E
   e.pressed=c.tension<.50
   c.handle(g,e)
   c.tick(g,1./60.)
   if c.stage=="land":landing=c.prize.visible
  g.check(g.fish==rod and landing and not c.busy() and g.stock.rod==rod and g.actor.position==bank,"balanced tension lands one fish on the %s bank"%("west" if west else "east"))
 g.leave_vehicle(g.fowl[0].body.position+Vector3(0,0,.81))
 g.active=""
 g.check(c.prompt(g) and g.active=="CatchHen","catch available without banana")
 c.interact(g)
 var first=c.bird
 var limit=c.window
 c.press(g,KEY_E)
 g.check(first>=0 and c.cooldown>0. and c.busy() and g.stock.get("chicken",0)==0,"premature scoop misses but gives a second chance")
 c.press(g,KEY_E)
 g.check(c.misses==1,"no scoop spamming through recovery")
 c.tick(g,.71)
 e.keycode=KEY_LEFT
 e.pressed=true
 c.handle(g,e)
 c.tick(g,.15)
 c.pose(g)
 var slid=c.lane
 e.pressed=false
 c.handle(g,e)
 c.tick(g,.16)
 g.check(slid<-.1 and c.pace==0. and g.hero.root.position.distance_to(c.origin)>.1,"held arrow sidesteps and release brakes")
 var angle=c.camera_yaw
 e.keycode=KEY_ESCAPE
 e.pressed=true
 c.handle(g,e)
 g.check(not c.busy() and not g.fowl[first].chasing and g.yaw==angle and g.hero.root.position==g.actor.position,"escape restores the camera, player and hen")
 g.leave_vehicle(g.fowl[first].body.position+Vector3(.81,0,0))
 g.feeding_point=g.pos
 g.feeding_time=12.
 c.chase(g)
 g.check(c.window>limit and c.fed and c.linger>1.,"feeding buys more time and longer pecking stops")
 var index=c.bird
 c.tick(g,c.window+.01)
 g.check(not c.busy() and g.fowl[index].spooked>0. and g.stock.get("chicken",0)==0,"timeout lets the hen escape")
 g.fowl[index].spooked=0.
 for fed in [false,true]:
  g.feeding_time=12. if fed else 0.
  g.leave_vehicle(g.fowl[index].body.position+Vector3(-1.4,0,0))
  g.feeding_point=g.pos
  c.chase(g)
  index=c.bird
  c.press(g,KEY_E)
  var aligned=false
  var airborne=false
  var grounded=true
  for i in 520:
   if not c.busy():break
   if c.stage=="chase":
    var gap=c.hen_at.x-c.lane
    for key in [KEY_A,KEY_D]:
     e.keycode=key
     e.pressed=gap<-.07 if key==KEY_A else gap>.07
     c.handle(g,e)
    if c.ready:
     aligned=c.in_reach()
     c.press(g,KEY_E)
   c.tick(g,1./60.)
   if not c.busy():break
   c.pose(g)
   var body=g.fowl[index].body.position
   if c.stage=="chase":
    grounded=grounded and absf(body.y-g.surface_height(body.x,body.z))<.001
   elif body.y-c.grasp_from.y>.24:
    airborne=true
    if not fed:
     c.stop(g)
     break
  g.check(grounded and airborne and aligned,"actual key tracking recovers from miss and lifts a grounded bird, fed=%s"%fed)
  if not fed:
   g.check(not c.busy() and g.stock.get("chicken",0)==0 and g.fowl[index].body.position==g.paws[index].position,"cancel during lift returns hen to ground without a reward")
 c.press(g,KEY_E)
 c.tick(g,2.)
 g.check(g.stock.get("chicken",0)==1 and not g.fowl[index].body.visible and g.paws[index].collision_layer==0,"one completed scoop adds exactly one hen and clears collision")
 g.check(int(g.flags.get("hen_%d"%index,-1))==g.day,"caught hen stays away until tomorrow")
 g.leave_vehicle(g.markers.Fishing)
 c.cast(g)
 e.keycode=KEY_ESCAPE
 e.pressed=true
 c.handle(g,e)
 g.check(not c.busy() and g.mode=="foot" and g.rodmesh==null and g.fish==2,"Esc cancels cleanly without a reward")
 if c.busy():c.stop(g)
 g.stock=original
 g.flags=original_flags
 g.fish=saved[0]
 g.hand_anim=saved[1]
 g.left=saved[2]
 g.notice=saved[3]
 g.rng.state=saved[4]
 g.feeding_time=saved[5]
 g.feeding_point=saved[6]
 for i in g.fowl.size():
  g.flock_presence(i,true)
  g.fowl[i].body.transform=bird_points[i][0]
  g.paws[i].transform=bird_points[i][1]
  g.paws[i].velocity=bird_points[i][2]
  g.fowl[i].spooked=bird_points[i][3]
 g.leave_vehicle(point)
 g.hero.root.transform=model
 g.update_prompt()
