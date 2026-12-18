extends SceneTree
# Focused regression check. Run godot --headless --path . --script res://paddy_checks.gd
const Beds=preload("res://paddy_beds.gd")

class Brain:
 func cross_safe(_a,_b):return true
class Trial:
 extends "res://cast.gd"
 var villagers_home=[]
 var farm_level=.04
 var hand_anim=0.
 var paddy=preload("res://paddy.gd").new()
 var actor=Node3D.new()
 var hero
 var day=1
 var mins=400.
 var stamina=100.
 var mode="foot"
 var cash=0
 var active=""
 var board={}
 var jobs={}
 var markers={}
 var jobs_done=["Leela","Mani","Gopi"]
 var traffic_brain=Brain.new()
 var raining=false
 var prompt=""
 var last=""
 func finished(t):last=t
 func message(t):last=t
class Terrain:
 extends "res://survey.gd"
 func chunk(_g,_k,_i,_j):pass

var failures=0
func check(ok,label):
 if not ok:
  failures+=1
  push_error(label)
 else:print("OK ",label)

func _initialize():
 call_deferred("run")

func run():
 var g=Trial.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.grade()
 g.floor_forms=StaticBody3D.new()
 g.add_child(g.floor_forms)
 g.survey=Terrain.new()
 g.survey.build(g)
 g.environment()
 var field=g.paddy
 var t=Time.get_ticks_usec()
 field.setup(g)
 print("Paddy startup ms ",(Time.get_ticks_usec()-t)*.001)
 check(field.rows.size()==59 and g.floodbeds.size()==11,"59 crop strips and eleven new pooled beds")
 check(g.floodbeds.front().material_override==g.floodbeds.back().material_override and g.floodbeds.front().material_override!=g.water_mat,"shared pond ripples, separate river shader")
 var area=0.
 var plants=0
 var low=1.
 var high=-1.
 var shore=999.
 var road=999.
 var clear=true
 for row in field.rows:
  area+=row.area.get_area()
  plants+=row.node.multimesh.instance_count
 print("Planted area ",area," square metres, ",plants," instanced clumps")
 check(plants>9500 and area>1450.,"expanded crop area")
 for bed in Beds.BEDS:
  var r=bed.grow(Beds.TOE)
  for i in 35:
   for j in 35:
    var v=r.position+r.size*Vector2(i,j)/34.
    var x=v.x
    var z=v.y
    var h=g.tyre_height(x,z)
    low=minf(h,low)
    high=maxf(h,high)
    shore=minf(shore,g.bank_at(z,true)-x)
    road=minf(road,g.road_distance(x,z))
    if g.in_turnout(x,z):clear=false
    for site in g.VILLAGE_PLAN:
     var d=(v-Vector2(site[0],site[1])).abs()-g.plot_radius(site[2]%2!=0)
     if maxf(d.x,d.y)<1.:clear=false
  var c=bed.get_center()
  if not field.contains(Vector3(c.x,0.,c.y)):clear=false
  if absf(g.surface_height(bed.position.x,c.y)-Beds.RIDGE)>.0001:clear=false
 print("Ground [",low,",",high,"], bank ",shore,", nearest road ",road)
 check(low>-.001 and high<.001 and shore>.9 and road>8. and clear,"banks, turnouts, foundations, road and foot placement")
 g.actor.position=Vector3(8.8,0.,17.55)
 g.hero=g.person(g.actor.position,Color.WHITE,Color.WHITE)
 g.hero.avatar=true
 check(field.prompt(g) and "Harvest" in g.prompt,"ripe rice on arrival")
 field.interact(g)
 field.tick(g,.23)
 g.actor.position.x+=.8
 field.tick(g,1.1)
 check(g.cash==0 and field.action.is_empty(),"leave early without receiving money")
 g.actor.position.x-=.8
 var row=field._nearest(g.actor.position)
 field.interact(g)
 var good=true
 var held=0
 var slip=0.
 for i in 120:
  field.tick(g,1./60.)
  g.pose(g.hero,1./60.,0.)
  var feet=[g.hero.feet[0].global_position,g.hero.feet[1].global_position]
  field.animate(g,1./60.)
  for k in 2:
   slip=maxf(slip,feet[k].distance_to(g.hero.feet[k].global_position))
   if not g.hero.hands[k].global_position.is_finite():good=false
  if field.tools.sickle.visible:
   held+=1
   if field.tools.sickle.global_position.distance_to(g.hero.hands[1].global_position)>.08:good=false
 print("Ankle slip ",slip)
 check(good and held>60 and slip<.003,"articulated cut, sickle grip and stable feet")
 check(g.cash==3 and row.stage==0 and field.harvested==1,"single harvest pays and leaves stubble")
 g.farm_level=.094
 field.interact(g)
 check(field.action.is_empty() and "sluice" in g.last,"flooded plot refuses transplant")
 g.farm_level=.04
 field.interact(g)
 field.tick(g,2.)
 check(row.stage==1,"transplant")
 var stamp=row.sown
 field.interact(g)
 field.tick(g,2.)
 field.interact(g)
 field.tick(g,2.)
 check(row.weeded and row.sown==stamp-90 and "harvest" in g.last,"weeding bonus only once, then inspect")
 var state=JSON.parse_string(JSON.stringify(field.snapshot()))
 var stages=[]
 for delta in [100.,205.,158.,167.]:
  g.mins+=delta
  field.tick(g,.016)
  stages.append(row.stage)
 check(stages==[2,3,4,5],"tillers, panicles, ripening, harvest")
 field.interact(g)
 field.tick(g,2.)
 field.restore(state)
 g.mins=400.
 field.tick(g,.01)
 check(field.harvested==1 and row.weeded and row.stage==1,"JSON crop state restored")
 g.day=2
 field.tick(g,.01)
 check(row.stage==5,"growth through sleep")
 field.restore({})
 var stage_before=field.rows[1].stage
 g.day+=3
 field.tick(g,.016)
 check(field.prompt(g) and field.rows[1].stage==stage_before,"legacy save without crop data")
 g.person(Vector3.ZERO,Color.WHITE,Color.WHITE)
 var leela=g.person(Vector3(13.,.005,11.49),Color.WHITE,Color.WHITE)
 g.villagers_home=[Vector3.ZERO,leela.root.position]
 var staff=preload("res://staff_jobs.gd").new()
 var s={"step":0,"elapsed":0.,"walking":false,"tea":0.,"given":false,"props":[],"ready":false,"round":0}
 staff.workers[2]=s
 staff._tools(leela,s,2)
 var seen={}
 var visits={}
 var turn=0.
 for i in 1840:
  staff.move_worker(g,2,.05,false)
  staff.tick(g,.05)
  turn=maxf(turn,absf(leela.head.rotation.y))
  seen[staff.describe(g,2).current]=true
  visits[field.nursery[0].stage]=true
 print("Leela ",seen.keys(),", nursery ",visits.keys())
 check(turn<.50,"inspection gaze remains within 29 degrees")
 check(visits.has(0) and visits.has(1) and seen.has("Pull weeds") and seen.has("Tie a sheaf"),"Leela’s jobs change her own rows")
 g.free()
 print("Paddy failures ",failures)
 quit(1 if failures else 0)
