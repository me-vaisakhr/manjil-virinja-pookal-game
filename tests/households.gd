extends SceneTree
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var problems=0
var probes=0
var visits=0
func _initialize():run.call_deferred()

func check(ok,detail):
 if not ok:
  problems+=1
  printerr(detail)

func corridor(g,h,points):
 var q=PhysicsShapeQueryParameters3D.new()
 q.shape=g.actor.get_child(0).shape
 q.collision_mask=1
 q.exclude=[g.actor.get_rid()]
 for j in range(1,points.size()):
  var start=points[j-1]
  var end=points[j]
  var n=ceili(start.distance_to(end)*5.)
  for k in n+1:
   var p=h.frame*start.lerp(end,float(k)/n)
   probes+=1
   q.transform=Transform3D(Basis.IDENTITY,p+U*1.233)
   for hit in g.get_world_3d().direct_space_state.intersect_shape(q):
    if hit.collider!=g.walls and not str(hit.collider.name).begins_with("Neighbour"):continue
    var piece=hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
    check(false,"House %d route %s blocked at %s by %s"%( [h.index,j,p,piece.position]))
    return

func walk_rooms(g,h):
 # Walk from the veranda into both rooms and back through the same
 # hinged doors. Leave out traffic, moving NPCs and player input.
 var start=g.actor.position
 var old=g.actor.collision_mask
 g.actor.collision_mask=1
 var hall=-Z*.34
 var targets=[hall]
 for side in [-1,1]:
  var through=hall+X*side*2.124
  targets.append_array([through,through-Z*.94,through,hall])
 targets.append(Z*2.65)
 var complete=true
 for target in targets:
  var point=h.frame*(target+U*.34)
  var reached=false
  for tick in 126:
   var delta=point-g.actor.position
   var gap=Vector3(delta.x,0.,delta.z)
   if gap.length()<.071 and absf(delta.y)<.05:
    reached=true
    break
   g.actor.velocity=gap.normalized()*2.55-U*.64
   g.actor.move_and_slide()
  if not reached:
   check(false,"Stopped in %d toward %s at %s"%[h.index,target,h.frame.affine_inverse()*g.actor.position])
   complete=false
   break
 if complete:visits+=1
 g.actor.position=start
 g.actor.velocity=Vector3.ZERO
 g.actor.collision_mask=old

func move(g,h,q):
 g.pos=h.frame*(q+U*.37)
 g.actor.position=g.pos
 g.update_prompt()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var roster=g.cast.size()
 var k=g.households
 check(k.houses.size()==14,"Wrong number of houses")
 var home=k.houses[0]
 check(home.player,"Player house missing")
 var clear=home.frame*Vector3(0.,.41,-.34)
 var wall=home.frame*Vector3(1.54,.41,-1.86)
 move(g,home,-Z*.34)
 check(g.clear_old_position(clear)==clear,"Moved a valid hall save")
 check(g.clear_old_position(wall)==clear,"Old player save trapped in a new partition")
 var moved=k.houses.filter(func(h):return h.index==12)[0]
 move(g,moved,Z*2.34)
 check(g.clear_old_position(moved.frame*Vector3(0.,.41,-3.05))==moved.frame*Vector3(0.,.41,-.34),"Rebuilt plot traps previous save")
 var mast=g.school.Yard.MAST
 check(g.clear_old_position(Vector3(mast.x,.51,mast.z))==g.school.COURT,"Stuck in new flag pillar")
 for spot in [[Vector3(-12.52,.36,20.86),"Kitchen"],[Vector3(-12.46,.36,24.96),"Bed"],[Vector3(-12.28,.36,23.28),"Radio"]]:
  g.pos=spot[0]
  g.actor.position=g.pos
  g.update_prompt()
  check(g.active==spot[1],"Own house prompt "+str(spot)+" overridden by "+g.prompt)
 var residents={}
 g.mins=711.
 g.mode="foot"
 for h in k.houses:
  if h.player:continue
  move(g,h,Z*2.65)
  for i in 8:k.tick(g,.1)
  g.update_prompt()
  check(g.active=="Household" and g.prompt.contains("front door"),"House %s door prompt %s %s"%[h.index,g.active,g.prompt])
  check(h.family[0].m and h.family[0].task=="Cooking","Missing cook at "+str(h.index))
  check(k.fire and k.steam.visible and k.fire.visible,"Cold hearth while cooking")
  residents[h.who]=true
  check(not h.doors[2].open,"Door open at start %d"%h.index)
  g.interact()
  for i in 10:k.tick(g,.07)
  check(h.doors[2].open and h.doors[2].fraction==1.,"Door did not open "+str(h.index))
  await physics_frame
  walk_rooms(g,h)
  corridor(g,h,[Z*3.28,-Z*.34,-Z*1.89])
  for side in [-1,1]:
   var inner=X*side*2.122
   corridor(g,h,[-Z*.34,inner-Z*.34,inner-Z*1.31])
  move(g,h,Z*1.5)
  g.interact()
  check(h.doors[2].open,"Door closed over player")
  move(g,h,X*1.09+Z*1.11)
  check(g.active=="Household" and g.prompt.contains("light"),"Missing switch %s"%g.prompt)
  g.interact()
  check(h.lamp.visible,"Lamp stayed off")
  move(g,h,-X*h.k*.63-Z*.34)
  check(g.prompt.contains("bedroom"),"Missing bedroom door %s"%g.prompt)
  g.interact()
  for i in 9:k.tick(g,.08)
  var doors=k.snapshot()
  check(not h.doors[0 if h.k==1 else 1].open,"Bedroom door didn't close")
  k.restore(g,doors)
  move(g,h,X*h.k*2.17-Z*.74)
  check(g.prompt.contains("Talk to"),"Greeting missing at "+str(h.index)+" "+g.prompt)
  g.interact()
  check(h.family[0].greet>0.,"Greeting failed")
  move(g,h,Z*3.2)
  g.mins=861.
  k.tick(g,.06)
  check(h.family[0].task=="Resting" and h.family[0].m.lap_mix>.9,"Missing rest")
  g.mins=1365.
  k.tick(g,.06)
  check(h.family[0].task=="Sleeping" and h.family[0].m.root.global_transform.is_finite(),"Missing sleep")
  check(not k.fire.visible and not k.steam.visible,"Stove left on overnight")
  g.mins=711.
  k.tick(g,.06)
 check(residents.size()==13 and g.cast.size()==roster,"Missing a resident or roster changed")
 var one=k.houses.back()
 g.mins=1280.-(one.index*17%46)+23.
 k.tick(g,.1)
 for i in 236:
  g.mins+=.1
  k.tick(g,.1)
 check(one.family[0].task=="Sleeping" and one.family[0].queue.is_empty(),"Walk to cot blocked")
 check(k.district.size()==177,"Missing regional homes")
 var sample=0
 for h in k.district.values():
  move(g,h,Z*2.65)
  for j in 5:k.tick(g,.03)
  check(not residents.has(h.who),"Repeated resident "+h.who)
  residents[h.who]=true
  check(k.loaded.has(h.key) and h.doors.size()==3 and not h.proxy.visible,"Room stream failed")
  check(g.active=="Household" and g.prompt.contains("front door"),"Regional prompt "+g.prompt)
  g.interact()
  for i in 8:k._doors(g,h,.08)
  await physics_frame
  walk_rooms(g,h)
  corridor(g,h,[Z*3.08,-Z*.34,-Z*1.89])
  for side in [-1,1]:
   var inner=X*side*2.122
   corridor(g,h,[-Z*.34,inner-Z*.34,inner-Z*1.31])
  if sample%25==0:
   for i in 5:k.tick(g,.07)
   check(h.family[0].m and h.family[0].m.root.visible,"Regional cook missing")
  sample+=1
 move(g,one,Z*3.18)
 check(k.loaded.is_empty(),"Room cleanup failed")
 var first=k.district.values()[0]
 move(g,first,Z*2.65)
 check(first.doors[2].open and not first.proxy.visible,"Return to an open house")
 print("Checked %d regional rooms, %d complete visits"%[sample,visits])
 check(visits==190,"Incomplete visits")
 print("Checked %d neighbours and %d path samples, problems %d"%[residents.size(),probes,problems])
 quit(int(problems>0))
