extends SceneTree
const Traffic=preload("res://foot_traffic.gd")
var traffic=Traffic.new()
var errors=0

func check(ok,msg):
 if ok:return
 if errors<12:printerr("FAIL ",msg)
 errors+=1

func rig(parent,dist=0.):
 var node=Node3D.new()
 parent.add_child(node)
 node.position=Vector3.RIGHT*dist
 return {"root":node}

func run():
 var village=Node3D.new()
 root.add_child(village)
 village.position=Vector3(300.,0.,-50.)
 var g={"actor":village}
 check(traffic.collect(g).is_empty(),"empty village")
 var old=rig(village)
 g.cast=[old]
 var hidden=Node3D.new()
 village.add_child(hidden)
 hidden.hide()
 var commuter={"m":rig(village),"walking":true,"child":true,"commuting":{"state":"to_stop"}}
 var guest={"m":rig(village),"walking":false}
 var field={"m":rig(village),"task":"Working"}
 var runner={"m":rig(village),"task":"Working","sand_role":1,"sand_action":"carry"}
 g.households={"visible":[commuter,guest,field,runner,{"m":old},{"m":rig(hidden)},{"m":rig(village,55.01)},
  {"m":rig(village),"task":"Sleeping"},{"m":rig(village),"on_bus":true},
  {"m":rig(village),"task":"Working","sand_role":2,"sand_action":"unload"},
  {"m":rig(village),"errand":{"state":"ride"}},{"m":null}]}
 var parcel=rig(village,55.)
 g.post={"rounds":{"m":parcel,"walking":true}}
 g.events={"guests":{"present":[guest]}}
 var child=rig(village)
 child.school_pose="walk"
 var desk=rig(village)
 var school=[child,desk]
 school.resize(Traffic.PUPILS)
 var teacher=rig(village)
 teacher.school_pose="walk"
 school.append(teacher)
 g.school={"nearby":true,"people":{"people":school}}
 var crossing=rig(village)
 var waiting=rig(village)
 g.shuttle={"riders":[{"m":crossing},{"m":waiting}],"active":0,"phase":"cross"}
 var prayer=rig(village)
 var scooter=rig(village)
 scooter.ride_active=true
 g.feast={"prayers":{"people":[prayer,scooter],"leaders":[null]}}
 var walking=rig(village)
 g.river_visits={"visitors":[{"m":walking,"phase":"wade","distance":-.34},{"m":rig(village),"phase":"swim","distance":4.}]}
 var clerk=rig(village)
 var keeper=rig(village)
 g.cafe={"stall":{"keeper":clerk}}
 g.bazaar={"sites":{"fruit":{"keeper":keeper}}}
 var rows=traffic.collect(g)
 var moving=[commuter.m.root,runner.m.root,parcel.root,child.root,teacher.root,walking.root]
 var fixed=[guest.m.root,field.m.root,desk.root,waiting.root,prayer.root,clerk.root,keeper.root]
 var seen=[]
 for row in rows:
  check(row.root not in seen,"duplicate")
  seen.append(row.root)
  check(row.root in (moving if row.mobile else fixed),"wrong steering")
  check(row.child==(row.root in [commuter.m.root,child.root,desk.root]),"wrong size")
 check(seen.size()==moving.size()+fixed.size(),"missing NPCs")
 var station=rows.filter(func(r):return r.root==waiting.root)
 check(station.size()==1 and station[0].get("standing",false),"ferry queue can yield")
 for r in rows:
  if r.root in [desk.root,clerk.root,keeper.root]:check(not r.get("standing",false),"counter or desk detached")
 g.shuttle.phase="walk"
 commuter.commuting.state="enter"
 parcel.root.queue_free()
 var next=traffic.collect(g).map(func(r):return r.root)
 check(crossing.root in next and commuter.m.root not in next and parcel.root not in next,"landing, boarding or removal")
 # Runtime market and school trips store numeric IDs on the resident.
 commuter.commuting=1
 field.errand=2
 field.walking=true
 var walking_now=traffic.collect(g).filter(func(r):return r.mobile).map(func(r):return r.root)
 check(commuter.m.root in walking_now and field.m.root in walking_now,"numeric trip IDs")
 var before=Time.get_ticks_usec()
 for i in 500:traffic.collect(g)
 print("Foot traffic failures ",errors,", average fixture usec ",(Time.get_ticks_usec()-before)/500.)
 quit(int(errors>0))

func _initialize():run.call_deferred()
