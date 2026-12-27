# Offline capture. Use with the existing web pack, a graphics device
# and a square viewport. The running game never renders a probe camera.
extends SceneTree
const DIRS=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.UP,Vector3.DOWN]
const EDGE=256
const HEIGHT=128
const PAD=4
var g
var uv_map=[]
func _initialize():run.call_deferred()

func build_uv(side):
 # A shared map of pixel centres plus wrapped gutters. Latitude goes
 # from down to up. The meridian is the camera looking along -Z.
 var bases=[]
 for direction in DIRS:
  bases.append(Basis.looking_at(direction,Vector3.FORWARD if direction.y else Vector3.UP))
 for y in HEIGHT:
  var latitude=PI*(clampf((y+.5-PAD)/(HEIGHT-2*PAD),.0,1.)-.5)
  for x in EDGE:
   var a=TAU*((x+.5-PAD)/(EDGE-2*PAD)-.5)
   var ray=Vector3(sin(a)*cos(latitude),sin(latitude),-cos(a)*cos(latitude))
   var f=0
   for k in range(1,6):
    if ray.dot(DIRS[k])>ray.dot(DIRS[f]):f=k
   var r=ray*bases[f]
   var at=Vector2(r.x,-r.y)/-r.z*.5+Vector2(.5,.5)
   uv_map.append(Vector3i(f,clampi(int(at.x*side),0,side-1),clampi(int(at.y*side),0,side-1)))
 return bases

func run():
 var args=OS.get_cmdline_user_args()
 var out=args[0]
 root.transparent_bg=false
 root.msaa_3d=Viewport.MSAA_DISABLED
 g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.muted=true
 g.hud.hide()
 g.day=1
 g.mins=640.
 g.update_sky()
 g.sun.shadow_enabled=false
 g.rain.emitting=false
 g.hero.root.hide()
 for vehicle in g.traffic:vehicle.body.hide()
 for person in g.cast:
  if is_instance_valid(person.root):person.root.hide()
 g.bus_art.hide()
 # Alpha marks open sky, so the same captures work at night and in rain.
 g.env.background_mode=Environment.BG_COLOR
 g.env.background_color=Color(1.,0.,1.,1.)
 g.env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 g.env.ambient_light_color=Color(.88,.92,1.)
 g.env.fog_enabled=false
 g.cam.fov=90.
 g.cam.near=.06
 root.scaling_3d_scale=.999
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.cam.current=true
 g.cam.far=72.
 await RenderingServer.frame_post_draw
 var side=root.get_texture().get_image().get_width()
 assert(root.get_texture().get_image().get_height()==side)
 var bases=build_uv(side)
 var atlas=Image.create_empty(EDGE*8,HEIGHT*8,false,Image.FORMAT_RGBA8)
 var points=load(args[1]).sites(g)
 assert(points.size()==64)
 for i in points.size():
  var loc=points[i]
  var level=g.tyre_height(loc.x,loc.y)
  g.cam.position=Vector3(loc.x,maxf(.0,level)+1.5,loc.y)
  var images=[]
  for f in 6:
   g.cam.basis=bases[f]
   await RenderingServer.frame_post_draw
   images.append(root.get_texture().get_image())
   if i==0:
    print("Camera ",g.cam.position, " dir ",-g.cam.basis.z, " viewport ",side, " texture ",root.get_texture().get_width(), " size ",images[f].get_size())
    images[f].save_png(out+str(f)+".png")
  var tile=Image.create_empty(EDGE,HEIGHT,false,Image.FORMAT_RGBA8)
  var idx=0
  for y in HEIGHT:
   for x in EDGE:
    var a=uv_map[idx]
    var c=images[a.x].get_pixel(a.y,a.z)
    if c.r-c.g>.047 and c.b-c.g>.047 and c.b>c.r*.62 and c.r>c.b*.62:c=Color(0,0,0,0)
    tile.set_pixel(x,y,c)
    idx+=1
  tile.fix_alpha_edges()
  atlas.blit_rect(tile,Rect2i(0,0,EDGE,HEIGHT),Vector2i(i%8*EDGE,i/8*HEIGHT))
  if i<2 or i%8==7:
   print("Probe ",i," ",g.cam.position," sky ",tile.get_pixel(125,120))
   atlas.save_png(out+".png")
 var file=FileAccess.open(out+".webp",FileAccess.WRITE)
 file.store_buffer(atlas.save_webp_to_buffer(false))
 file.close()
 quit()
