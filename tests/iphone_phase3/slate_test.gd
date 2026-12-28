extends SceneTree
const Board=preload("res://chalk_board.gd")
const Slates=preload("res://school_slates.gd")

func _initialize():run.call_deferred()

func run():
 var room=Node3D.new()
 root.add_child(room)
 var cam=Camera3D.new()
 room.add_child(cam)
 var slates=Slates.new()
 var g={"pos":Vector3(-2.4,.296,-32.7),"cam":cam,"day":1,"mins":950.}
 var at=Vector3(-13.743,2.234,-36.)
 var office=Board.new()
 office.mount(room,at,PI/2,Vector2(2.71,1.13),"School office")
 office.lesson("Problem of the day\n7 × 8 = ?")
 var classroom=Board.new()
 classroom.mount(room,Vector3(-30.,2.06,-52.64),0.,Vector2(4.41,1.54),"Standard III")
 slates.boards=[office,classroom]
 cam.position=g.pos+Vector3.UP
 cam.look_at(at)
 slates.tick(g)
 var ok=slates.lab_slate and slates.lab_creates==0
 # Facing away inside the old 12 m radius. Turn to read the board.
 g.pos=at+Vector3.RIGHT*6.
 cam.position=g.pos
 cam.look_at(at+Vector3.RIGHT*10.)
 slates.tick(g)
 ok=ok and slates.lab_shown==0 and slates.lab_creates==0
 cam.look_at(at)
 slates.tick(g)
 ok=ok and slates.lab_shown==1 and slates.lab_creates==1 and slates.lab_views==1
 var target=office.viewport
 ok=ok and target!=null and target.size==Vector2i(844,352)
 # Revisit a hidden board after its lesson and marks have changed.
 g.pos=at+Vector3.RIGHT*20.
 slates.tick(g)
 office.lesson("New lesson")
 var marks={"day":1,"marks":[["draw",0,[8,7,12,11]]]}
 office.restore(marks)
 ok=ok and office.dirty and office.snapshot()==marks and slates.lab_shown==0
 g.pos=at+Vector3.RIGHT*6.
 slates.tick(g)
 ok=ok and office.viewport==target and not office.dirty and slates.lab_views==2 and slates.lab_creates==1
 # A second board can be used, but only one unused target is retained.
 g.pos=classroom.face.global_position+Vector3.BACK
 slates.tick(g)
 ok=ok and slates.lab_shown==1 and slates.lab_creates==2 and slates.lab_last==1
 g.pos=Vector3.ZERO
 slates.tick(g)
 ok=ok and office.viewport==null and classroom.viewport!=null and office.snapshot()==marks
 # The baseline still uses 12 m activation and 16 m release.
 slates.lab_slate=false
 g.pos=Vector3(-2.4,.296,-32.7)
 slates.tick(g)
 ok=ok and office.viewport!=null and classroom.viewport==null
 g.pos=Vector3.ZERO
 slates.tick(g)
 ok=ok and office.viewport==null
 room.queue_free()
 await process_frame
 if ok:print("PASS office road, view gate, native resolution, warm revisit, marks, bounded cache and baseline")
 else:push_error("Slate checks failed")
 quit(0 if ok else 1)
