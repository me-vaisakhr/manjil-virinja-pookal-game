# Replay the WARM district/112 build, then exercise a closer approach.
# Synthetic draws test scheduling and rig integrity, not device frame time.
extends SceneTree
const DT=1./24.
const REPORT=Vector3(11.3,0.,-40.1)
var g
var d
var w
var ok=true
var actors
var walkers
var body_rng

func _initialize():run.call_deferred()

func check(condition,message):
 if not condition:
  ok=false
  push_error(message)

func tick(p,new_draw=true,off_duty=false):
 g.pos=Vector3(p.x,g.surface_height(p.x,p.z),p.z)
 g.actor.position=g.pos
 g.cam.global_position=g.pos+Vector3(0.,1.6,2.)
 g.game_time=d.now+DT
 g.mins=w.end+1. if off_duty else 940.+g.game_time*.24
 var state=g.rng.state
 var builder=g.b
 if new_draw:d.body_frame=-1
 d.tick(g,DT)
 check(g.rng.state==state and g.b==builder,"District work changed the village RNG or builder")

func check_hidden():
 check(not w.active and not w.has("m") and d.present.is_empty() and d.pool.is_empty(),"Partial body published")
 check(g.cast.size()==actors and g.walker.size()==walkers,"Partial body registered")
 check(d.lab_builds==0 and d.body_rng==body_rng,"Incomplete build committed")
 if d.pending.has("m"):check(not d.pending.m.root.visible,"Unfinished body visible")

func check_body(point):
 check(w.active and d.lab_builds==1 and d.lab_last_id==w.social_id,"Expected one completed district/112 body")
 if not w.active:return
 var m=w.m
 check(m.root.visible and m.root.position.distance_to(point)<.5,"Missing body at scheduled position")
 check(g.cast.has(m) and g.walker.has(w) and d.present.has(w),"Completed body unregistered")
 check(w.slot==10 and m.profile.seed==417+10*2741+4127,"Changed regional identity")
 check(m.has("face_anim") and m.head.has_node("Portrait") and m.umbrella.node==w.shade,"Missing portrait or umbrella")
 for key in ["arms","fore","hands","legs","knees","feet"]:
  check(m[key].size()==2,"Incomplete "+key)
 # The original person() consumes one phase draw. Abandoned stages must
 # leave the same sequence for this body and the next district resident.
 var expected=RandomNumberGenerator.new()
 expected.state=body_rng
 expected.randf_range(0.,6.)
 check(d.body_rng==expected.state,"Changed district RNG sequence")

func approach(point):
 var close=point+Vector3.BACK*30.
 var initial=w.phase-w.stamp
 for off_duty in [false,true]:
  var parts=d.lab_parts
  var cancels=d.lab_cancels
  d.timer=0.
  tick(close)
  check(d.pending.has("m") and d.lab_parts==parts+1,"Expected one new stage")
  if not d.pending.has("m"):return
  var partial=d.pending.m.root
  check_hidden()
  tick(close,false)
  check(d.lab_parts==parts+1,"Catch-up tick built a second stage")
  check_hidden()
  # Interrupt one job between pose pairs on a dupatta. It must release
  # the unfinished panel without publishing geometry or consuming a phase.
  if d.cut and off_duty:
   for j in 4:
    tick(close)
    check_hidden()
   check(d.pending.tailor.active_panel.shapes.size()==2,"No unfinished cloth poses")
   parts+=4
  # Changing duty must invalidate the job before the next periodic scan.
  tick(close if off_duty else REPORT,true,off_duty)
  check(d.pending.is_empty() and d.lab_cancels==cancels+1 and d.lab_parts==parts+1,"Stale build continued")
  check(not is_instance_valid(partial) or partial.is_queued_for_deletion(),"Abandoned rig leaked")
  check_hidden()
 d.timer=0.
 var start=d.lab_parts
 for i in 20:
  tick(close)
  check(d.lab_parts==start+i+1,"Expected one stage per draw")
  if w.active:break
  check_hidden()
 check(d.lab_parts>start+1 and d.pending.is_empty() and d.lab_last_distance<31.,"Invalid staged completion")
 check(d.lab_parts-start==(19 if d.cut else 8),"Unexpected number of steps")
 check(d.lab_torso_us>0 and d.lab_torso_us<=d.lab_part_us,"Missing torso timing")
 check_body(w.path.sample_baked(d.progress(w,initial+d.now)))
 if not w.active:return
 check(absf(d.lab_camera_distance-g.cam.global_position.distance_to(w.m.root.position))<.2,"Wrong camera range")
 if d.cut:
  check(w.m.floating_cloth.size()==2,"Missing dupatta")
  for node in w.m.floating_cloth:
   check(node.mesh.get_blend_shape_count()==6,"Incomplete dupatta animation")
 check(is_equal_approx(w.phase,fposmod(initial+d.now+DT,w.period)),"Lost timetable progress while deferred")
 var body=w.m.root
 var shade=w.shade
 var parts=d.lab_parts
 var state=d.body_rng
 tick(point+Vector3.BACK*58.)
 check(w.active and w.m.root==body,"Lost body in retirement margin")
 var distant=point+Vector3.BACK*90.
 body.set_meta(&"road_injury",true)
 tick(distant)
 check(w.active and body.visible,"Recycled injured resident")
 body.remove_meta(&"road_injury")
 g.journal.target.node=body
 d.timer=0.
 tick(distant)
 check(w.active and body.visible,"Recycled tracked resident")
 g.journal.target.erase("node")
 d.timer=0.
 tick(distant)
 check(not w.active and not body.visible and d.pool.has(10),"Failed to retire distant resident")
 check(g.cast.size()==actors and g.walker.size()==walkers,"Retired body still registered")
 tick(close)
 check(w.active and w.m.root==body and w.shade==shade and body.visible,"Failed to reuse body and umbrella")
 check(d.lab_builds==1 and d.lab_parts==parts and d.body_rng==state,"Re-entry triggered a cold build")
 print("Near approach completed in ",parts-start," draws, cancellations ",d.lab_cancels,", builds ",d.lab_builds)

func replay():
 var args=OS.get_cmdline_user_args()
 var district=args.has("--lab-district") and args.has("--iphone-start")
 var staged=district and args.has("--lab-near")
 check(d.cut==(staged and args.has("--lab-cut")),"Wrong tailoring gate")
 check(d.staged==staged and d.nearby_only==district,"Wrong experiment gate")
 check(d.deferred_bodies and d.present.is_empty() and d.pool.is_empty(),"Expected a cold district pool")
 actors=g.cast.size()
 walkers=g.walker.size()
 body_rng=d.body_rng
 w=d.records[112]
 d.now=181.633-DT
 var point=w.path.sample_baked(d.progress(w,w.phase+181.633-w.stamp))
 tick(REPORT)
 check(w.social_id=="district/112" and absf(point.distance_to(g.pos)-63.7)<.1,"Changed WARM crossing")
 print("district/112 at 181.633 s, radius ",d.arrival_radius," m, builds ",d.lab_builds,", parts ",d.lab_parts)
 if not staged:
  check(d.arrival_radius==(64. if district else 116.) and d.lab_parts==0,"Control changed")
  check_body(point)
  return
 check(g.cam.fov==61. and d.arrival_radius==50. and d.retirement_radius==66.,"Wrong near radius")
 check(d.lab_deferred.has(w.social_id) and d.pending.is_empty() and d.lab_parts==0,"Started a distant rig")
 check_hidden()
 g.distance_lod.outdoor_far=32.
 check(d._near_radius(g)==64.,"Wider view lost far corners")
 g.distance_lod.outdoor_far=24.
 g.cam.global_position=point+Vector3.BACK*48.
 check(d._range_squared(g,point,g.pos)<50.*50.,"Ignored closer camera")
 approach(point)

func run():
 root.size=Vector2i(725,331)
 g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 l.phone=false
 l.safe=true
 l.preferences={"mode":"smooth","scale":60,"distance":32,"shadows":false,"adaptive":true,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.lab_trace.set_physics_process(false)
 l.outdoor_far=24.
 g.cam.far=24.
 d=g.district_life
 check(d.records.size()==176,"The district timetable changed")
 if ok:replay()
 print("Near replay passed=",ok)
 g.free()
 quit(0 if ok else 1)
