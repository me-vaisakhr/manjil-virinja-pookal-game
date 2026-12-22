extends SceneTree

const Football=preload("res://school_football.gd")
const STEP=1./60.

func _initialize():
 var f=Football.new()
 f.start(true,false,9)
 assert(f.controlled==0 and f._owner==0)
 f.tick(STEP,Vector2.UP,true,false)
 assert(f.kick[0]>.9 and f._flight.x>0. and f._flight.z<0. and f.ball.y>Football.RADIUS)
 f.start(true,false,9)
 f.tick(2.*STEP,Vector2.ZERO,false,true)
 assert(f.controlled==1 and f.kick[0]>0. and f._owner==-1)
 for frame in 50:f.tick(STEP,Vector2.ZERO,false,false)
 assert(f._owner==1)
 f.start(true,true,2)
 f.pos[3]=Vector2(.45,0.)
 f._claim(3)
 f.tick(STEP,Vector2.RIGHT,true,false)
 assert(f._owner==0 and f.kick[0]>0.)
 print("PASS football shooting, passing, switching and tackling")

 for height in [.25,2.1]:
  f.start(true,false,1)
  f._owner=-1
  f.ball=Vector3(13.96,height,.2)
  f._flight=Vector3(10.,0.,0.)
  f.tick(STEP,Vector2.ZERO,false,false)
  var goals=1 if height<1. else 0
  assert(f._goals==[goals,0] and f._restart==5)
  for frame in 240:f.tick(STEP,Vector2.ZERO,false,false)
  assert(f._goals==[goals,0] and f._restart==-1)
 f.start(true,false,1)
 f._owner=-1
 f.ball=Vector3(0.,.2,8.99)
 f._flight=Vector3(0.,0.,7.)
 f.tick(STEP,Vector2.ZERO,false,false)
 assert(f._restart in [3,4] and f.hint=="Kick-in")
 print("PASS goal height, restart and touchline")

 for wet in [false,true]:
  var fps=30 if wet else 60
  f.start(false,wet,1)
  var touched={}
  for frame in 90*fps:
   var last=f.pos.duplicate()
   f.tick(1./fps,Vector2.ZERO,false,false)
   assert(f.ball.is_finite() and f.ball.y>=Football.RADIUS-.001 and f.controlled==-1)
   if f._owner>=0:touched[f._owner]=true
   for i in 6:
    assert(absf(f.pos[i].x)<14. and absf(f.pos[i].y)<9.)
    assert(f.pos[i].distance_to(last[i])<.5 and f.facing[i].is_normalized())
  assert(f.finished and not f.result.is_empty() and f.score.ends_with("0:00"))
  assert(touched.size()>=4)
  var end=f.ball
  f.tick(STEP,Vector2.LEFT,true,true)
  assert(f.ball==end)
 print("PASS autonomous wet and dry matches, six players, bounded movement and full time")
 quit()
