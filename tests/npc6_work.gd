extends SceneTree
# Verify the final IK contacts, not just the authored prop paths.
const Work=preload("res://family_work.gd")
const Identity=preload("res://identity.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const DT=1./60.
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 func surface_height(_x,_z):return 0.

var failures=0
var samples=0
func check(ok,msg):
 if not ok:
  failures+=1
  if failures<12:printerr("FAIL ",msg)

func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=487
 var work=Work.new()
 for id in [7,1,11,5,16]:
  var p=Identity.preset(id)
  var m=g.person(Vector3(3.27,0.,-7.42),p.shirt,p.cloth,p.hair,p.female,id*.36,p)
  m.pedestrian=true
  var a={"m":m,"task":"Working","trip":{},"seed":0.,"greet":0.}
  for job in ["Market assistant","Plantain grower","Road worker","Mill worker"]:
   a.trip.job=job
   var high=-INF
   var low=INF
   var bend=0.
   var drift=0.
   var foot_slide=0.
   var clearance=INF
   var top=-INF
   var feet=[]
   var stream_frames=0
   var stream_error=0.
   var head_clearance=INF
   for j in 264:
    samples+=1
    var t=j*DT
    var clock=t if job=="Road worker" else (t-fposmod(p.seed,61.)*.174)/(.96+.018*(p.seed%7))
    g.pose(m,DT,0.)
    work.pose(g,a,DT,clock)
    g.finish_clothes(m)
    var hip=m.root.to_local(m.hips.global_position)
    high=maxf(high,hip.y)
    low=minf(low,hip.y)
    bend=maxf(bend,-m.body.rotation.x)
    var tool=m.work_props[0]
    var anchors=[X*-.176+U*.011,X*.176+U*.011]
    if job=="Road worker":
     anchors=[Vector3.ZERO,-U*Work.PICK_GRIP]
     # The rear handle has to pass the face during the wind-up.
     for station in [.13,.085,.04,0.,-.05,-.10,-.15]:
      var shaft=m.body.to_local(tool.to_global(U*station))
      head_clearance=minf(head_clearance,shaft.distance_to(Vector3(0.,1.49,-.052)))
     var cut=tool.to_global(Work.PICK_EDGE)
     clearance=minf(clearance,cut.y)
     top=maxf(top,cut.y)
    elif job=="Plantain grower":
     anchors=[-X*.061+U*.211,X*.126+U*.016]
     if m.work_count>1:
      var flow=m.work_props[1]
      stream_frames+=1
      stream_error=maxf(stream_error,flow.global_position.distance_to(tool.to_global(Vector3(0.,.138,-.369))))
      clearance=minf(clearance,flow.to_global(Vector3.DOWN).y)
      top=maxf(top,flow.global_position.y)
    else:
     clearance=minf(clearance,tool.to_global(-U*.103).y)
     top=maxf(top,tool.global_position.y)
    for i in 2:
     if j==0:feet.append(m.feet[i].global_position)
     foot_slide=maxf(foot_slide,m.feet[i].global_position.distance_to(feet[i]))
     var hand=m.hands[i].to_global(Work.PALM)
     var grip=tool.to_global(anchors[i])
     drift=maxf(drift,hand.distance_to(grip))
   var label=job+" "+str(id)
   if job=="Plantain grower":check(stream_frames>22 and stream_error<.0001,label+" stream detached")
   if job=="Road worker":check(top>1.68 and head_clearance>.20,label+" pick lift and clearance")
   var squat=job in ["Market assistant","Mill worker"]
   check(high-low>(.34 if squat else .13) and bend>(1. if squat else .6),label+" leg and trunk action")
   check(foot_slide<.0002,label+" feet shift")
   check(drift<.00025,label+" lost contact "+str(drift))
   check(absf(clearance)<.001 and top>.15,label+" missing ground contact")
   work.hide_tools(a)
   g.pose(m,DT,0.)
   check(not m.has("work_squat") and not m.work_props[0].visible,label+" tool and wrap reset")
  m.root.free()
 g.free()
 print("H6 work ",samples," frames, ",failures," failures")
 quit(int(failures>0))
