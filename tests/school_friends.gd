extends SceneTree
const Hours=preload("res://school_hours.gd")

func _initialize():run.call_deferred()

func advance(g,steps):
 for j in steps:
  g.left=maxf(0.,g.left-.1)
  g.school.tick(g,.1)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var s=g.school
 var memory=g.social
 g.day=2
 g.atmosphere.rate=0
 g.weather_amount=0.
 g.raining=false
 memory.restore({})
 var a=memory.id_for_school(0)
 var b=memory.id_for_school(1)
 memory.contact(a,b,1,660.,"school")
 memory.remember(a,"tutored",2,590.)
 g.leave_vehicle(s._spot(0,"Break",false)-Vector3.BACK*.56)
 g.mins=658.
 g.left=0.
 advance(g,12)
 # A pupil turns to a familiar classmate. Interrupt before the reply.
 assert(s.chats.partner.has(0) and s.chats.partner.has(1))
 assert(s.describe(0).current=="Talking to Indu")
 assert(s.people.people[0].school_pose=="address")
 assert(s.people.people[1].school_pose=="notice")
 assert(memory.news(b,g.day).is_empty())
 g.raining=true
 advance(g,2)
 assert(s.chats.partner.is_empty() and memory.affinity(a,b)==1)
 assert(memory.news(b,g.day).is_empty())
 g.raining=false
 g.mins=662.
 advance(g,38)
 assert(s.describe(0).current=="Listening to Indu")
 assert(s.people.people[1].school_pose=="address")
 assert(memory.affinity(a,b)==2 and memory.news(b,g.day).source==a)
 g.leave_vehicle(s.walkers[1].p-Vector3.BACK*.56)
 s.use(g)
 assert(s.focus is Dictionary and s.focus.pupil==1)
 assert(g.notice.contains("helped Anil"))
 g.mins=666.
 advance(g,65)
 assert(memory.affinity(a,b)==2)
 g.mins=671.
 advance(g,1)
 assert(s.chats.partner.is_empty())
 # Friends choose neighbouring places at the match. Nobody loses a turn.
 var x=Hours.player(2,6)
 var y=Hours.player(2,8)
 memory.contact(memory.id_for_school(x),memory.id_for_school(y),1,950.,"school")
 g.leave_vehicle(s.TOUCHLINE)
 g.mins=944.
 advance(g,38)
 assert(s.lineup[6]==x and s.lineup[7]==y)
 for j in [0,1,2,3,4,5,10,11]:assert(s.lineup[j]==Hours.player(2,j))
 assert(s.chats.partner.has(x) and s.chats.partner.has(y))
 assert(memory.affinity(memory.id_for_school(x),memory.id_for_school(y))==2)
 g.leave_vehicle(Vector3.ZERO)
 advance(g,1)
 assert(s.chats.partner.is_empty())
 print("PASS school friends, interrupted conversation, shared news, daily limit and touchline companions")
 quit()
