extends SceneTree
# One weekday in the actual village at whole-minute resolution. Advance the
# clock directly. This tests shifts and schedules, not real-time motion or FPS.
# From the game directory, with PACK pointing at the release under test:
# godot --headless --main-pack "$PACK" --script "$PWD/tests/npc12_day.gd" -- --stream-terrain --phone
# Use an empty HOME so saved positions and active errands cannot affect the run.
const Day=preload("res://family_day.gd")
const Needs=preload("res://family_needs.gd")
const Hours=preload("res://school_hours.gd")
const DT=.04
var g
var errors=0
var residents=0
var samples=0
var gates=0
var crossings=0
var cooks=0
var meals=0
var transitions=0
var shifts=0
var school_minutes=0
var previous={}
var onsite={}
var workers={}
var pupils={}

func _initialize():run.call_deferred()

func check(ok,msg,who=""):
 if ok:return
 if errors<16:printerr("FAIL day ",g.day," minute ",g.mins," ",msg," ",who)
 errors+=1

func services():
 var t=g.mins
 g.shops.tick(g)
 g.routines.tick(g)
 g.market_beat.tick(g,DT)
 check(g.village_clock.minute==int(t),"village clock")
 for r in g.shops.sites:
  var open=g.shops.is_open(r.kind,t)
  check(r.locked!=open and r.shutter.visible!=open,"shutter",r.kind)
  check(r.shutter.collision_layer==(0 if open else 33),"door collision",r.kind)
 for i in [1,5,6]:
  var kind={1:"CHAYA",5:"STORES",6:"POST OFFICE"}[i]
  check(g.cast[i].root.visible==g.shops.is_open(kind,t),"staff shift",kind)
 var b=g.market_beat
 var duty=t>=360. and t<1080.
 check(b.working==duty,"market shift")
 if b.purse:
  check(b.people.porter.root.visible==duty and b.people.officer.root.visible==duty,"market crew")
  check(b.haul.cart.visible==duty and b.haul.collider.collision_layer==(4 if duty else 0),"market cart")
 shifts+=1

func campus(count):
 var s=g.school
 s.tick(g,DT)
 check(s.slot==Hours.at(g.day,g.mins),"school bell",s.slot)
 for i in Hours.ROLL:
  var expected=g.mins>=Hours.arrival(g.day,i) and g.mins<Hours.dismissal(g.day,i)
  var here=s.on_campus(i)
  check(here==expected,"pupil visibility",i)
  if count:
   if here!=onsite.get(i,false):crossings+=1
   if here:school_minutes+=1
   onsite[i]=here
  gates+=1

# Evaluate the same plan and needs functions that households._update uses
# for each streamed resident. Do this for the entire district independently
# of camera position. The school, shops, cast and market use their live ticks.
func homes():
 var t=g.mins
 for h in g.households.families:
  var cooking=0
  var eating=0
  for a in h.family:
   var planned=Day.update(h,a,g.day,t)
   var task=Needs.choose(g,h,a,planned)
   samples+=1
   check(a.needs.levels.is_finite(),"needs",a.id)
   if planned not in Needs.FLEX:check(task==planned,"interrupted schedule",a.id)
   if t>=1345. or t<=300.:check(task=="Sleeping","bedtime",a.id)
   if task in Day.OUT:check(a.world.is_finite() and is_finite(a.yaw),"journey",a.id)
   if task==Day.COOK:cooking+=1
   if task=="Eating":eating+=1
   if a.pupil>=0:check((task=="At school")==onsite[a.pupil],"home/campus disagreement",a.id)
   if task!=previous.get(a.id,"Sleeping"):
    previous[a.id]=task
    transitions+=1
    if task=="Working":workers[a.id]=true
    if task=="At school":pupils[a.id]=true
  if t in [365.,711.,1140.]:
   check(cooking==1,"kitchen",h.serial)
   cooks+=1
  # Four minutes into breakfast and supper, even in the latest households.
  var seed=posmod(17*h.serial+g.day*7,113)
  if t==391.+seed%25 or t==1171.+seed%41:
   check(eating==h.family.size(),"shared meal",h.serial)
   meals+=1

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 # Move the camera as well as the player. Without this the simulated
 # school day leaves the observer at the tea shop, holding Rajan in view.
 g.leave_vehicle(g.school.ENTRANCE)
 g.update_camera(1.)
 var campus_camera=g.cam.global_transform
 g.raining=false
 g.weather_amount=0.
 var ids={}
 for h in g.households.families:
  g.households._prepare(g,h)
  for a in h.family:
   check(not ids.has(a.id),"duplicate resident",a.id)
   ids[a.id]=true
   residents+=1
 check(g.households.families.size()==190 and g.households.pupils.size()==40,"roster")
 check(g.shops.sites.size()==4,"shop count")
 print("Roster ",residents," people, ",g.households.families.size()," households")
 # Monday 05:00 to Tuesday 05:00 inclusive, including the tea shop reopening.
 for stamp in range(300,1741):
  g.day=1+stamp/1440
  g.mins=float(stamp%1440)
  services()
  campus(true)
  homes()
  if stamp%60==0:print("Day ",g.day," minute ",g.mins,", bell ",g.school.slot,", transitions ",transitions,", errors ",errors)
 check(samples==residents*1441 and crossings==Hours.ROLL*2,"incomplete day")
 # Rewind from morning, jump between shifts, unload and revisit at midday.
 for t in [540.,935.,1052.,1080.,1200.,299.,300.,750.]:
  g.mins=t
  services()
  campus(false)
 g.leave_vehicle(Vector3.ZERO)
 g.school.tick(g,DT)
 for i in Hours.ROLL:check(not g.school.on_campus(i),"campus stream out",i)
 g.leave_vehicle(g.school.ENTRANCE)
 campus(false)
 # Repeat the tea shop closing from the counter. The business closes
 # on time, but a player looking at the host should not see him vanish.
 var host=g.cast[1].root
 g.cam.position=host.position+Vector3(0.,1.45,2.75)
 g.cam.look_at(host.position+Vector3.UP)
 g.mins=1199.
 services()
 g.mins=1200.
 g.shops.tick(g)
 g.routines.tick(g)
 check(host.visible,"host retained in view at closing")
 g.active="Rajan"
 check(g.routines.block(g) and g.active=="Closed","service closed at scheduled hour")
 g.cam.global_transform=campus_camera
 g.mins=1201.
 services()
 check(not host.visible,"host retired out of view")
 print("Household samples ",samples,", transitions ",transitions,", workers ",workers.size(),", students ",pupils.size(),", shared meals ",meals,", cooks ",cooks)
 print("School visibility checks ",gates,", crossings ",crossings,", pupil minutes on site ",school_minutes,", shift checks ",shifts)
 print("NPC12 day errors ",errors)
 quit(int(errors>0))
