extends SceneTree
# Run against the actual web pack. Pass --capture-kitchen=/tmp/directory
# to a graphical Godot run to also capture the same service beats.
var g
var c
var k
var steps
var folder=""
const BEATS={"dosa":[1.28,2.66,4.22,4.76,5.97,7.08,8.34,9.4],"appam":[2.33,3.48,4.8],"idli":[.89,1.85,2.21,3.94,7.08],"puttu":[.7,2.97,3.70,4.83,7.18]}
func _initialize():go.call_deferred()
func go():
 for flag in OS.get_cmdline_user_args():
  if flag.begins_with("--capture-kitchen="):folder=flag.get_slice("=",1)
 g=load("res://village.tscn").instantiate()
 if "phone" in g.distance_lod:
  g.distance_lod.web=true
  g.distance_lod.phone=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.mode="foot"
 g.help=false
 g.frozen=false
 g.show_map=false
 g.dialogue=""
 g.wardrobe=null
 g.playback.opened=false
 g.board={}
 g.hailed=null
 g.passengers.chosen=null
 g.day=40
 g.mins=485.
 g.stamina=10.
 g.cash=44
 g.jobs={}
 g.flags={}
 for w in g.routines.regulars:w.service=""
 g.tea_service.customer=null
 g.cast[1].root.show()
 g.shops.tick(g)
 g.chaya.cancel(g)
 g.waiter.reset(g)
 c=g.cafe
 k=g.waiter.kitchen
 steps=load("res://cafe_checks.gd").new()
 steps.g=g
 steps.c=c
 g.leave_vehicle(g.markers.Rajan)
 g.update_prompt()
 c.sync_stock(g)
 if folder:
  g.update_camera(1.)
  k._frame(Vector3(3.63,1.03,-1.58),Vector3(-1.34,.83,.345))
  k.shot(g.cam)
  await picture("worktop")
  k._frame(Vector3(-.6,1.18,3.4),Vector3(-.48,.21,4.4))
  k.shot(g.cam)
  await picture("front")
 var hiss=g.contacts.make_sample("sizzle").data
 var peak=0.
 for j in range(0,hiss.size(),24):peak=maxf(peak,absf(hiss.decode_s16(j)))
 g.check(peak>1000 and peak<32767 and hiss.decode_s16(hiss.size()-2)==0,"Hot iron effect is audible and fades to silence")
 k.until_stir=.1
 steps.watch(.25)
 g.check(g.waiter.dish_id=="simmer" and g.waiter.state=="prep_walk","Idle Rajan walks to the stove")
 for i in 300:
  steps.frame()
  if g.waiter.state=="kitchen":break
 steps.watch(.65)
 var p=g.waiter.ladle.global_position
 steps.watch(.5)
 g.check(g.waiter.state=="kitchen" and g.waiter.ladle.global_position.distance_to(p)>.04,"Simmering sambar gets stirred")
 for id in BEATS:
  if not await order(id,false):break
  if not await order(id,true):break
 if start("puttu"):
  steps.watch(2.5)
  var cash=g.cash
  steps.key(KEY_ESCAPE)
  steps.watch(.3)
  g.check(not k.active and not c.locked() and g.cash==cash and k.parts.cap.visible,"Cancel clears the stove without a charge")
 # A villager can order from the same kitchen without taking the player’s camera.
 for j in 250:
  if g.waiter.state=="idle":break
  steps.frame()
 var guest=g.cast[2]
 guest.root.show()
 var old_view=g.cam.global_transform
 var wallet=g.cash
 var started=c.request_npc(g,guest,"appam")
 for j in 480:
  steps.frame()
  if k.active:break
 g.check(started and k.active and not c.watching(g) and old_view.is_equal_approx(g.cam.global_transform),"Visitor’s appam cooks without a camera cut")
 c.cancel_npc(g,guest)
 g.check(not k.active and c.guest.is_empty() and g.cash==wallet,"Interrupted visitor releases the stove without charging the player")
 g.mins=730.
 g.check(c.available(g,"meals") and c.available(g,"dosa") and not c.available(g,"appam"),"Lunch specials")
 g.mins=960.
 g.check(c.available(g,"puttu") and c.available(g,"idli") and c.available(g,"appam"),"Evening menu")
 g.mins=1220.
 steps.watch(.3)
 g.check(not k.parts.fire.visible and not k.steam[1].visible,"Kitchen closes with the shop")
 quit(1 if g.failures else 0)

func picture(label):
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join(label+".png"))

func start(id):
 c.open_menu(g)
 steps.select(id)
 for j in 720:
  steps.frame()
  if c.watching(g):return true
 g.check(false,"Failed to start "+id+" "+c.phase+" "+g.waiter.state)
 return false

func order(id,skip):
 if not start(id):return false
 var wallet=g.cash
 var plate=k.platter
 var shot=0
 var clearance=INF
 var held=false
 if skip:
  steps.watch(.55)
  steps.key(KEY_SPACE)
  g.check(not k.active and g.waiter.state=="picking" and c.course.stage=="deliver",id+" skip goes directly to the tray")
 else:
  for i in 240:
   if not k.active:break
   steps.frame()
   if k.active:
    var chin=k.shell.to_local(g.cast[1].head.global_position)
    clearance=minf(clearance,chin.distance_to(Geometry3D.get_closest_point_to_segment(chin,k.eye,k.focus)))
    held=held or k.grips[0].visible or k.grips[1].visible
   if shot<BEATS[id].size() and k.elapsed>=BEATS[id][shot]:
    if folder:await picture(id+str(shot))
    shot+=1
  g.check(clearance>.16,id+" camera clears the cook’s head")
  g.check(held and k.hands[0].visible and k.hands[1].visible,id+" grips a utensil and releases it")
  g.check(shot==BEATS[id].size() and not k.active and not k.parts.spoon.visible,id+" preparation completes")
 if not steps.until("served"):
  g.check(false,"Failed to deliver "+id)
  return false
 g.check(c.customer.model==plate and plate.get_node("Curries").visible and g.cash==wallet,id+" and its side dish arrive on the same plate")
 var full=true
 for child in plate.get_children():
  if child.has_meta("piece"):full=full and child.visible and child.transform.is_equal_approx(Transform3D.IDENTITY)
 g.check(full and (k.steam[2].visible or k.steam[3].visible),id+" complete, hot serving")
 if folder and not skip:await picture(id+"-served")
 steps.key(KEY_E)
 if not steps.until("more"):
  g.check(false,"Failed to eat "+id)
  return false
 g.check(g.cash==wallet-c.ITEMS[id][2],id+" payment once after eating")
 steps.key(KEY_ESCAPE)
 steps.watch(.2)
 return true
