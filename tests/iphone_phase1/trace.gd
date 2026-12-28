extends SceneTree
# godot --headless --script tests/iphone_phase1/trace.gd
const Trace=preload("res://phase_lab.gd")

class Receiver:
 var rows=[]
 func sample(payload):
  rows.append(JSON.parse_string(payload))

class MockGame extends Node:
 var ready_to_play=false
 var game_time=0.
 var mins=940.
 var distance_lod={"tier":0}
 var cam
 var school={"people":{"people":[]}}
 var households={"lab_pupil_count":0,"lab_pupil_builds":0,"lab_rig_builds":0}

func _initialize():run.call_deferred()
func run():
 var game=MockGame.new()
 root.add_child(game)
 var receiver=Receiver.new()
 var meter=Trace.new()
 meter.output=receiver
 game.add_child(meter)
 assert(receiver.rows.size()==1 and receiver.rows[0].event=="boot" and not receiver.rows[0].ready)
 meter.capture(1000)
 meter.capture(251000)
 var first=receiver.rows.back()
 assert(first.event=="window" and first.frames==1 and first.fps==4 and first.peak==250)
 game.ready_to_play=true
 game.cam=Camera3D.new()
 game.add_child(game.cam)
 game.cam.far=24.
 game.school.people.people.resize(45)
 game.households.lab_pupil_count=8
 game.households.lab_pupil_builds=9
 game.households.lab_rig_builds=2
 meter.village_ready()
 assert(receiver.rows.back().event=="ready")
 meter.capture(951000)
 meter.capture(1051000)
 meter.school_us=1250
 meter.households_us=2400
 meter.capture(1201000)
 var item=receiver.rows.back()
 assert(item.ready and item.dt==250 and item.frames==2 and item.fps==8 and item.peak==150)
 assert(item.far==24 and item.campus==45 and item.pupils==8 and item.pupilBuilds==9 and item.rigBuilds==2)
 assert(is_equal_approx(item.schoolMs,1.25) and is_equal_approx(item.householdsMs,2.4))
 game.game_time=15.25
 meter.begin_save()
 assert(receiver.rows.back().event=="save-start" and receiver.rows.back().sim==15.25)
 meter.end_save(true)
 assert(receiver.rows.back().event=="save-end" and receiver.rows.back().saves==1)
 meter.begin_save()
 meter.end_save(false)
 assert(not receiver.rows.back().saveOk and receiver.rows.back().saves==1)
 var count=receiver.rows.size()
 meter.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 meter.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 meter.capture(9000000)
 assert(receiver.rows.size()==count)
 meter.capture(9250000)
 assert(receiver.rows.back().peak==250 and receiver.rows.back().schoolMs==0)
 game.free()
 print("PASS lab telemetry boot, 250 ms windows, resource context, save events, foreground reset")
 quit()
