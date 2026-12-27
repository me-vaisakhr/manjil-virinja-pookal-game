extends SceneTree
# GPU regression for the tucked mundu on the meal mat. Use the desktop
# viewport at 640x480 or greater with the same game pack as the replay.
# Dye the existing meshes for segmentation. No shader inputs or internals
# are sampled, so this checks the actual vertex deformation on screen.
const Identity=preload("res://identity.gd")
const Guests=preload("res://event_guests.gd")
const DT=1./48.
const FRAMES=[22,24,26,27,28,29,30,31,32,33,34,35,36,38,40,48,62,68,71,74,77]
const SIZE=1.12
const CENTRE=.32
class Trial extends "res://cast.gd":
 var hero
 var mode="foot"
 var board={}
 func surface_height(_x,_z):return 0.
var args=OS.get_cmdline_user_args()
var g
var cam
var failures={}
var peak=0.
var peak_frame=-1
var opening=0.
var opening_frame=-1

func _initialize():run.call_deferred()

func check(ok,label):
 if not ok:failures[label]=true

func pose(m,n):
 var t=float(n)/96.
 var fold=smoothstep(.05,.47,t)-smoothstep(.57,.975,t)
 g.pose(m,DT,0.,2 if fold>0. else 0)
 Guests._sit(g,m,fold)
 g.finish_clothes(m)

func measure(m,n):
 var h=m.root.scale.y
 var target=Vector3.UP*CENTRE*h
 cam.position=target+Vector3.FORWARD*(2.*h)
 cam.look_at(target)
 cam.size=SIZE*h
 var a=m.root.to_local(m.knees[0].global_position)
 var b=m.root.to_local(m.knees[1].global_position)
 var seat=m.root.to_local(m.hips.global_position)
 var gap=0.
 var minx=INF
 var maxx=-INF
 for view in 2:
  # First pass includes skin and vest. In the second, isolate the cloth
  # so that wrists or knees cannot obscure the actual hem silhouette.
  cam.cull_mask=3 if view==0 else 2
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  var width=im.get_width()
  var height=im.get_height()
  var step=SIZE/height
  check(height>=450 and width*step>=1.35,"use a 640x480 or wider viewport")
  for x in range(width):
   # An observer in front of this character looks along local +Z.
   var x0=(width*.5-x)*step
   if view==0 and absf(x0-seat.x)>.135:continue
   var seen=false
   var hole=0
   for row in range(height):
    var c=im.get_pixel(x,row)
    if c.g>.06 and c.g>2.*c.r and c.g>2.*c.b:
     if view==1:
      minx=minf(minx,x0)
      maxx=maxf(maxx,x0)
      break
     # A blue interval bracketed vertically by green is a torn-looking
     # view through the lap, even if it is the vest poking through it.
     gap=maxf(gap,hole*step)
     seen=true
     hole=0
    elif seen and c.b>.06 and c.b>2.*c.r and c.b>2.*c.g:
     hole+=1
   # The rest of the torso and the visible legs are outside this test.
  if args.has("--images"):
   im.save_png(args[0].path_join("frame%d-%d.png"%[n,view]))
 var extra=maxf(a.x-minx,maxx-b.x)
 if extra>peak:
  peak=extra
  peak_frame=n
 if gap>opening:
  opening=gap
  opening_frame=n
 check(maxx-minx>.35 and minx<a.x+.02 and maxx>b.x-.02,"missing wrap or uncovered knee")
 # A kneecap radius is about 60 mm. Allow an additional 70 mm of
 # fabric and pleating outside it, but reject a shelf past that.
 check(extra<=.130,"hem flares beyond knee")
 check(gap<=.012,"vest visible through lap")
 print("Frame ",n," outer allowance mm ",snappedf(extra*1000.,.1)," lap opening mm ",snappedf(gap*1000.,.1))

func run():
 if DisplayServer.get_name()=="headless":
  printerr("This check requires a rendered viewport.")
  quit(2)
  return
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 root.msaa_3d=Viewport.MSAA_DISABLED
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color.BLACK
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color.WHITE
 env.ambient_light_energy=1.
 cam=Camera3D.new()
 g.add_child(cam)
 cam.environment=env
 cam.current=true
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 var p=Identity.preset(11)
 p.skin=Color.MAGENTA
 p.cloth=Color.GREEN
 p.trim=Color.GREEN
 p.shirt=Color.BLUE
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.pedestrian=true
 m.phase=.31
 g.hero=m
 m.wrap.layers=2
 for k in range(-6,FRAMES.back()*2+1):
  pose(m,k*.5)
  if k>=0 and k%2==0 and k/2 in FRAMES:await measure(m,k/2)
 print("Floor wrap ",FRAMES.size()," poses. Max lateral hem allowance ",snappedf(peak*1000.,.1)," mm at ",peak_frame,", largest interior vest opening ",snappedf(opening*1000.,.1)," mm",(" at %d"%opening_frame if opening_frame>=0 else ""))
 for item in failures:printerr("FAIL ",item)
 g.free()
 quit(int(not failures.is_empty()))
