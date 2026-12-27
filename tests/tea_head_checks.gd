extends SceneTree

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.set_process(false)
 g.mode="foot"
 g.mins=600.
 var stall=g.cafe.stall
 var head=stall.keeper.head
 var turns=0.
 var pulls=0
 var pouring=false
 var max_angle=0.
 for seat in stall.seats:
  # Give him time for several idle glances and both directions of tea pull.
  for phase in ["idle","arrival","seated"]:
   g.cafe.seated=phase=="seated"
   g.cafe.table=seat if g.cafe.seated else {}
   g.actor.position=stall.point+Vector3.FORWARD*4. if phase=="idle" else seat.approach
   for i in (960 if phase=="idle" else 120):
    stall.tick(g,1./30.)
    var angle=head.basis.get_rotation_quaternion().get_angle()
    max_angle=maxf(max_angle,minf(angle,TAU-angle))
    if phase=="idle":turns=maxf(turns,absf(head.rotation.y))
    var pulling="pull" in stall and stall.pull and stall.pull.busy
    if pulling and not pouring:pulls+=1
    pouring=pulling
  g.check(head.rotation.x<-.1 and absf(head.rotation.y)<.02,"Balan looks down toward the seated guest")
 g.check(stall.keeper.root.visible and turns>.05,"Balan still glances around while waiting")
 g.check(max_angle<.75,"Head stays within range through idle, serving and greeting, peak %.2f degrees"%rad_to_deg(max_angle))
 if "pull" in stall:g.check(pulls>=4,"Repeated tea pulls exercised")
 quit(int(g.failures>0))
