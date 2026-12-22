extends SceneTree

const Cricket=preload("res://school_cricket.gd")
var calls={}

func play_over(seed_value,wet,mode,hz):
 var game=Cricket.new()
 game.start(mode!="auto",wet,seed_value)
 var points=0
 var outs=0
 var deliveries=0
 for frame in range(hz*90):
  var hit=mode in ["drive","loft"] and game.phase=="delivery" and game.flight_at_bat-game.elapsed<=.15
  var run=mode=="drive" and game.phase=="live" and not game.running and game.taken==0
  game.tick(1./hz,Vector2.RIGHT if mode=="loft" else Vector2.ZERO,hit,run)
  assert(game.controlled==(-1 if mode=="auto" else game.striker))
  assert(game.ball.is_finite() and game.ball.y>=.047)
  assert(game.pos[0].distance_to(game.pos[1])>.5)
  if game.balls>deliveries:
   deliveries+=1
   var call_text=game.verdict.get_slice("   ",0)
   calls[call_text]=true
   match call_text:
    "Four!":points+=4
    "Six!":points+=6
    "Bowled","Caught!","Run out":
     outs+=1
     points-=2
    "1 run":points+=1
    "Dot ball","Missed":pass
    _:assert(false,game.verdict)
   assert(points==game.runs and outs==game.wickets)
  if game.finished:break
 assert(game.finished and deliveries==6 and not game.result.is_empty(),str([seed_value,wet,mode,game.phase]))
 if mode=="leave":assert(points<=0)
 if mode=="loft":assert(points>=game.target)

func _initialize():
 for wet in [false,true]:
  for mode in ["auto","leave","drive","loft"]:
   for k in [0,1,3,9,12,31,63]:
    play_over(k,wet,mode,30 if k%2 else 60)
 for outcome in ["Four!","Six!","Bowled","Caught!","Run out","1 run","Dot ball"]:
  assert(calls.has(outcome),outcome)
 print("School cricket passed 56 overs on dry and wet pitches")
 quit(0)
