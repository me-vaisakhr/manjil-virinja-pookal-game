extends SceneTree

const Pass=preload("res://ferry_pass.gd")
var errors=[]
var g
var f

func _initialize():run.call_deferred()

func check(ok,reason):
 if not ok and reason not in errors:
  errors.append(reason)
  printerr("FAIL ",reason)

func leg(passage,bank,at,angle,clear_after=-1.):
 f.bank=bank
 var start=f.channel.sample(bank,at)
 g.canoe.transform=Transform3D(start.basis.rotated(Vector3.UP,angle),start.origin)
 var fixed=g.canoe.transform
 var context=str([bank,at,angle])
 var dt=1./15.
 var previous=f.channel.sample(bank,0.)
 var held=0.
 var peak=0.
 var elapsed=0.
 while elapsed<f.channel.duration:
  var time=minf(elapsed+dt,f.channel.duration)
  var progress=time/f.channel.duration
  var original=f.channel.sample(bank,progress)
  var pose=passage.next(g,f,progress,dt)
  if pose==null:
   held+=dt
   if clear_after>0. and held>clear_after:
    g.canoe.position=g.dock_point(0,true)
   if held>4.:
    check(false,"stuck "+context+" "+str(progress))
    return
   # Render-rate fluctuations must not continually reset the yield timer.
   dt=1./20. if dt>.06 else 1./15.
   continue
  elapsed=time
  var yaw=pose.basis.get_euler().y
  check(not f._overlap(pose.origin,yaw,g.canoe.position,g.canoe.rotation.y),"hull contact "+context)
  check(f.channel.clear_of_jetties(pose.origin,yaw),"jetty contact "+context)
  check(pose.origin.distance_to(previous.origin)<3.7*dt,"abrupt movement "+context)
  check(pose.basis.z.angle_to(previous.basis.z)<1.5*dt,"abrupt turn "+context)
  check(is_equal_approx(pose.origin.y,original.origin.y),"water level "+context)
  var offset=pose.origin.distance_to(original.origin)
  if offset>.001:check(g.can_float(pose.origin,yaw,true),"shallow detour "+context)
  peak=maxf(peak,offset)
  previous=pose
 check(previous.is_equal_approx(f.channel.sample(bank,1.)),"rejoins lane "+context)
 if clear_after>0.:
  check(peak<.001 and held>clear_after and held<=clear_after+.067,"resume when clear "+context)
 else:
  check(held>=Pass.YIELD_SECONDS-.067 and peak>1.55,"yield before passing "+context)
  check(g.canoe.transform==fixed,"personal canoe not moved "+context)
 print("Ferry pass ",context," wait ",held," offset ",peak)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 f=g.shuttle
 var passage=Pass.new()
 for bank in 2:
  leg(passage,bank,.50,0.)
  leg(passage,bank,.50,PI*.5)
  leg(passage,bank,.33,PI*.25)
  leg(passage,bank,.67,-PI*.25)
  leg(passage,bank,.5,0.,.6)
  # A blocked destination or a broadside obstruction beside the Kadavu
  # landing must not force the ferry into the bank. Resume when clear.
  leg(passage,bank,1.,0.,3.)
  leg(passage,bank,.15 if bank==0 else .85,PI*.5,3.)
  if "--sweep" in OS.get_cmdline_user_args():
   for i in range(4,17):
    for angle in [0.,PI*.25,PI*.5,-PI*.25]:
     leg(passage,bank,float(i)/20.,angle)
 print("Ferry passing ",errors.size()," failures")
 quit(int(not errors.is_empty()))
