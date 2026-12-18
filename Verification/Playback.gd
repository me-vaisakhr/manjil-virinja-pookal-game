extends SceneTree
class Trial extends "res://game.gd":
 func load_game(_path=SAVE):pass
 func save_game(_path=SAVE):pass
func _init():call_deferred("go")
var g
var failed=0
func verify(b,n):
 print("OK " if b else "FAIL ",n)
 if not b:failed+=1
func key(k,shift=false):
 var e=InputEventKey.new()
 e.keycode=k
 e.shift_pressed=shift
 e.pressed=true
 g._unhandled_input(e)
func go():
 g=Trial.new()
 root.add_child(g)
 g.jeep.freeze=true
 await physics_frame
 g.set_physics_process(false)
 g.muted=false
 g.frozen=false
 var r=g.loan.voice
 r.setup(g,true)
 var audio=g.playback
 audio.setup(g)
 var cap=AudioEffectCapture.new()
 cap.buffer_length=12.
 AudioServer.add_bus_effect(0,cap)
 for i in 42:await advance()
 verify(r.online and audio.online and not r.stopped and r.nearby.any(func(a):return a.p.playing),"village starts with live traffic")
 key(KEY_P)
 await advance()
 verify(g.frozen and r.stopped,"P pauses world")
 cap.clear_buffer()
 key(KEY_N,true)
 for i in 239:await advance()
 print("Test peak ",audio.last_peak," driver ",audio.driver)
 verify(g.frozen and audio.opened and audio.last_test and audio.last_peak> -33. and r.stopped,"stereo test produces a signal even during pause")
 verify(peak(cap)>.04,"test reaches Master")
 key(KEY_DOWN)
 verify(audio.gain==75,"volume change")
 key(KEY_UP)
 key(KEY_N)
 key(KEY_SPACE)
 verify(not g.muted and audio.phase>=0.,"explicit test reenables sound")
 key(KEY_N)
 for i in 12:await advance()
 cap.clear_buffer()
 for i in 9:await advance()
 verify(peak(cap)==0 and g.muted,"muted signal reaches zero")
 key(KEY_N)
 key(KEY_ESCAPE)
 key(KEY_P)
 for i in 24:await advance()
 verify(not g.frozen and not r.stopped and not audio.opened and r.beds.leaves.playing,"closed panel returns ambience")
 audio.focus(g,false)
 for i in 3:await advance()
 audio.focus(g,true)
 for i in 12:await advance()
 verify(not g.frozen and not r.stopped,"focus resumes on foot")
 key(KEY_P)
 audio.focus(g,false)
 audio.focus(g,true)
 verify(g.frozen,"explicit pause survives focusing")
 key(KEY_P)
 key(KEY_Y)
 for i in 12:await advance()
 key(KEY_I)
 for i in 24:await advance()
 verify(g.viewer!=null and r.stopped and audio.garage and audio.phase>0.,"garage engine available")
 key(KEY_B)
 await advance()
 verify(audio.samples[3].playing,"garage horn available")
 key(KEY_E)
 for i in 12:await advance()
 verify(not audio.garage and not r.stopped and g.loan.active and r.idle.playing,"driving resumes with running engine")
 audio.focus(g,false)
 audio.focus(g,true)
 verify(g.frozen,"does not resume vehicle automatically")
 key(KEY_P)
 for i in 11:await advance()
 cap.clear_buffer()
 key(KEY_B)
 for i in 35:await advance()
 verify(peak(cap)>.05,"horn in driver's seat")
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 for p in r.all:p.stop()
 audio.stop()
 g.queue_free()
 for i in 10:await process_frame
 print("ROUTE FAILURES ",failed)
 quit(failed)
func advance():
 g.playback.tick(g,1./60.)
 g.loan.voice.tick(g,g.loan,1./60.)
 g.hud.queue_redraw()
 await process_frame
func peak(cap):
 var n=cap.get_frames_available()
 var peak0=0.
 for f in cap.get_buffer(n):peak0=maxf(peak0,maxf(absf(f.x),absf(f.y)))
 return peak0
