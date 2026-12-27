extends SceneTree
# Isolate three locations along the loaded route. Move with the actual
# haul controller. Unrelated vehicles are hidden for the tracking camera.
const DT=1./48.
const SHOTS={"bridge":[97.,Vector3(3.65,1.79,6.98)],"school":[232.,Vector3(6.65,2.04,-3.18)],"south":[327.,Vector3(-5.55,1.45,4.58)]}
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()
func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 seed(4866)
 var g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.hud.hide()
 g.muted=true
 g.day=1
 g.mins=565.
 g.game_time=12.
 g.water_clock=12.
 g.raining=false
 g.update_sky()
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.cam.near=.05
 g.cam.far=55.
 g.actor.position=Vector3(6.,0.,-6.)
 g.market_beat.tick(g,DT)
 var h=g.market_beat.haul
 g.traffic_brain.space.clear()
 g.traffic_brain.by_body.clear()
 for c in g.traffic+g.traffic_brain.commuters:c.body.hide()
 for x in [g.bicycle,g.bus,g.hero.root]:x.hide()
 # Export world coordinates so the route comparison keeps the same scale.
 var routes={"yard":[],"road":[],"stops":[],"river":[],"lanes":[[],[]]}
 for i in 161:
  var k=i-80.
  var p=h.pose(2.*h.CROSS*i/160.).origin
  routes.yard.append([p.x,p.z])
  routes.river.append([g.bank_at(k,true),g.bank_at(k,false),k])
  routes.lanes[0].append([g.road(k),k])
  routes.lanes[1].append([k,g.path_z(k)])
 for i in 1101:
  var p=h.route.pose(g,h.route.length*i/1100.).origin
  routes.road.append([p.x,p.z])
 for stop in h.route.stops:
  var p=h.route.pose(g,stop[0]).origin
  routes.stops.append([p.x,p.z,stop[1]])
 var file=FileAccess.open(args[0].path_join("tracks.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(routes))
 file.close()
 for id in SHOTS:
  if "--only" in args and id not in args:continue
  h.journey=SHOTS[id][0]
  h.next_stop=0
  while h.next_stop<h.route.stops.size() and h.journey>h.route.stops[h.next_stop][0]:h.next_stop+=1
  h.speed=1.62
  h.cart.transform=h.route.pose(g,h.journey)
  g.actor.position=h.cart.position+Vector3(8.,0.,8.)
  for j in range(-18,144):
   h.roll(g,DT)
   if j<0 or j%2:continue
   var n=j/2
   if "--check" in args and n!=36:continue
   if "--preview" in args and n not in [0,36,71]:continue
   var aim=h.cart.position+Vector3.UP*1.02
   g.cam.position=aim+SHOTS[id][1]
   g.cam.look_at(aim)
   g.cam.fov=29.
   await process_frame
   await RenderingServer.frame_post_draw
   if root.get_texture().get_image().save_png(args[0].path_join("%s-%03d.png"%[id,n]))!=OK:quit(1);return
  print("CAPTURE ",id)
 quit()
