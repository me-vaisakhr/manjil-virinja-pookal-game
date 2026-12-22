extends SceneTree

const Mix=preload("res://road_voice.gd")
const Football=preload("res://school_football.gd")
const Cricket=preload("res://school_cricket.gd")

class World extends Node3D:
 const CHANNEL_LIMIT=950.
 var actor=Node3D.new()
 var contacts={"emitters":[],"bank":{}}
 var audio
 var in_house=false
 var travel_view=false
 var muted=false
 var frozen=false
 var show_map=false
 var help=false
 var viewer
 var wardrobe
 var weather_amount=0.
 var mins=799.
 var water_clock=0.
 var groves={"nearby":[]}
 var rain_cover=preload("res://rain_cover.gd").new()
 var school={"nearby":false,"ready":true,"stage":"Closed","people":{"people":[]},"pitch":{"ground":Node3D.new()},"assembling":false,"playing":false,"sim":null}
 func bank_at(z,left):
  return (15. if left else 36.)+sin(z*.05)

func _initialize():run.call_deferred()

func run():
 var g=World.new()
 root.add_child(g)
 g.add_child(g.actor)
 var s=g.school
 g.add_child(s.pitch.ground)
 var mixer=Mix.new()
 var start=Time.get_ticks_usec()
 mixer.setup(g,true)
 print("Mixer startup ms ",(Time.get_ticks_usec()-start)*.001)
 var campus=mixer.campus
 for key in campus.bank:
  var clip=campus.bank[key]
  assert(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and clip.get_length()>.13)
  var high=0
  var data=clip.data
  for i in range(0,data.size(),2):high=maxi(high,absi(data.decode_s16(i)))
  assert(high>3000 and high<31900)
 for x in [-60.,-2.,5.,45.,900.]:
  g.actor.position.x=x
  mixer.environment(g,.1)
  assert(mixer.beds.water.volume_db<=-79. and mixer.beds.leaves.volume_db<=-79.)
 g.actor.position.x=14.
 mixer.environment(g,.4)
 assert(mixer.beds.water.global_position.x==15. and mixer.beds.water.volume_db>-33.)
 g.actor.position.z=983.
 mixer.environment(g,.4)
 assert(mixer.beds.water.volume_db<=-79.)
 g.actor.position=Vector3.ZERO
 g.rain_cover.add_box(Transform3D.IDENTITY,Vector3.UP,Vector3(2,2,2))
 assert(Mix.under_cover(g.rain_cover,g.actor.position))
 assert(not Mix.under_cover(g.rain_cover,Vector3(3,1,0)))
 print("PASS river stays by bank, channel ends silent, roof shelter")
 var point=Vector3(1,2,0)
 g.muted=true
 mixer.school_bell(g,point)
 assert(not campus.bell.playing)
 g.muted=false
 mixer.school_bell(g,point)
 assert(campus.bell.playing and campus.bell.global_position==point)
 var db=campus.bell.volume_db
 g.actor.position.x=20.
 mixer.environment(g,.1)
 assert(campus.bell.volume_db<db-10.)
 g.actor.position.x=52.
 mixer.environment(g,.1)
 assert(not campus.bell.playing)
 g.actor.position=Vector3.ZERO
 var m={"root":Node3D.new(),"school_pose":"chalk"}
 g.add_child(m.root)
 s.people.people.append(m)
 s.nearby=true
 mixer.environment(g,.1)
 assert(not campus.voices[0].playing)
 s.stage="Lessons"
 mixer.environment(g,.1)
 assert(campus.voices[0].stream==campus.bank.slate)
 campus.stop()
 s.stage="Lunch"
 m.school_pose="eat"
 mixer.environment(g,.1)
 assert(campus.voices[0].stream==campus.bank.tiffin)
 print("PASS bell mute and dropoff, school quiet when closed, chalk and lunch")
 campus.stop()
 s.stage="Games"
 m.root.hide()
 s.pitch.field="Football"
 s.sim=Football.new()
 s.sim.start(true,false,9)
 mixer.environment(g,.01)
 s.sim.tick(.016,Vector2.UP,true,false)
 mixer.environment(g,.01)
 mixer.environment(g,.01)
 assert(campus.voices[0].stream==campus.bank.kick and not campus.voices[1].playing)
 campus.stop()
 s.pitch.field="Cricket"
 s.sim=Cricket.new()
 s.sim.start(true,false,9)
 s.sim.phase="delivery"
 mixer.environment(g,.01)
 s.sim.phase="live"
 mixer.environment(g,.01)
 assert(campus.voices[0].stream==campus.bank.bat)
 g.muted=true
 mixer.tick(g,null,.1)
 assert(not campus.voices[0].playing)
 print("PASS match contacts fire once and stop on mute")
 for p in mixer.all:p.stop()
 g.queue_free()
 for i in 8:await physics_frame
 quit()
