extends SceneTree
const UP=Vector3.UP
const Talk=preload("res://family_talk.gd")
const Save="user://test_village_social.json"
var failures=0

func _initialize():run.call_deferred()

func check(ok,text):
 if not ok:
  printerr("FAIL ",text)
  failures+=1

func visit(g,p,t):
 g.leave_vehicle(p)
 g.mins=t
 for i in 3:g.households.tick(g,.07)
 g.update_prompt()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.raining=false
 g.weather_amount=0.
 var line=g.traffic_brain.service12
 g.bus_wait=0.
 var a=g.passengers.calls[1]
 a.m.root.show()
 visit(g,line.posts[0],540.)
 check(g.active=="Platform","Kadavu South sign still usable: "+g.prompt)
 var p=a.m.root.position
 var stand=p+(p-line.posts[0]).normalized()*.65
 print("Passenger ",a.who," ",p," post ",line.posts[0])
 visit(g,stand,540.)
 check(g.active=="Neighbour" and g.prompt.contains(a.who),"bus passenger unavailable: "+g.prompt)
 if g.active=="Neighbour":
  g.interact()
  if g.street.second:g.choose(0 if g.street.target==a else 1)
  check(g.dialogue.begins_with(a.who) and g.actions.size()==2,"passenger reply "+g.dialogue)
  g.choose(0)
  check(g.dialogue.contains("Kadavu South") and g.dialogue.contains("₹1"),"passenger timetable")
  g.choose(1)
  g.interact()
  if g.street.second:g.choose(0 if g.street.target==a else 1)
  check("Hello again" in g.dialogue,"passenger memory")
  g.choose(1)
 visit(g,p.direction_to(line.posts[0])*.76+p,540.)
 check(g.active=="Neighbour" and g.prompt.contains(a.who),"approach from sign "+g.prompt)
 g.dialogue=""
 g.actions=[]
 var k=g.households
 var h=k.families[0]
 # A chore parallel to the veranda must never re-open the front door.
 var front=h.doors[2]
 var path={"p":k.PORCH,"queue":[k.PORCH+Vector3.RIGHT*2.]}
 check(not k._crosses(path,front,1.18),"veranda walk requests door")
 path.queue=[k.CENTRE]
 check(k._crosses(path,front,1.18),"hall approach missed")
 var kid=h.family[2]
 var parent=h.family[0]
 # The study mat is behind the dinner spot. Approach the pupil from the
 # centre aisle so the open kitchen door isn't the nearest interaction.
 var mat=preload("res://family_home.gd").station(h,kid.slot,"Studying")
 visit(g,h.frame*(mat+Vector3(.42,.04,.32)),1128.)
 var dinner=kid.times[kid.tasks.rfind("Eating")]
 visit(g,g.pos,dinner+38.)
 await physics_frame
 g.update_prompt()
 check(g.active=="Household" and g.prompt.contains("homework"),"study prompt "+g.prompt)
 if g.active=="Household" and g.prompt.contains("homework"):
  g.interact()
  check(g.actions.size()==4 and g.dialogue.contains(kid.who),"homework options "+g.dialogue)
  g.choose(posmod(g.day+kid.seed,3))
  check(g.social.trust(kid.id)==2 and kid.mood=="grateful","help earned trust")
  check(not Talk.can_help(g,kid) and g.prompt.contains("Talk to"),"cannot repeat today's homework")
  Talk.speak(g,h,parent)
  check(g.social.trust(parent.id)==0,"news reached parent before breakfast")
  g.day=2
  visit(g,g.pos,415.)
  Talk.speak(g,h,parent)
  check(g.social.trust(parent.id)==1 and g.notice.contains(kid.who),"parent reaction at breakfast "+g.notice)
  Talk.speak(g,h,parent)
  check(g.social.trust(parent.id)==1,"duplicate parent credit")
  check(kid.id==g.social.id_for_school(kid.pupil),"pupil changed identity")
 var s=g.school
 g.leave_vehicle(s.Rooms.door(0))
 g.mins=590.
 for i in 8:s.tick(g,.1)
 var pupil=s.people.people[kid.pupil]
 g.leave_vehicle(pupil.root.position+Vector3.BACK*.36)
 await physics_frame
 g.update_prompt()
 check(g.active=="Campus" and g.prompt.contains(kid.who),"pupil conversation "+g.prompt)
 if g.active=="Campus":
  g.interact()
  check(g.notice.contains("mango"),"tutoring remembered in class "+g.notice)
 # Front door is operable from either side and stays shut on reload indoors.
 visit(g,Vector3(-8.28,.36,23.),630.)
 check(g.active=="Door","own door "+g.prompt)
 g.interact()
 g.update_life(.65)
 await physics_frame
 visit(g,Vector3(-10.64,.36,23.),630.)
 check(g.swing and g.active=="Door","close from indoors "+g.prompt)
 g.interact()
 g.update_life(.65)
 await physics_frame
 check(not g.swing and not g.door_block.disabled,"closed door blocking")
 visit(g,Vector3(-8.96,.36,25.48),631.)
 check(g.active=="Shutters","shutter vs lamp "+g.prompt)
 var id=g.home_windows.nearest(g.pos)
 g.interact()
 g.update_life(1.)
 check(id>=0 and not g.home_windows.is_open(id),"shutter failed to close")
 visit(g,Vector3(-11.32,.36,23.),632.)
 g.save_game(Save)
 g.social.records.clear()
 g.home_windows.restore([])
 g.swing=true
 g.load_game(Save)
 check(not g.swing and not g.home_windows.is_open(id),"door or shutter reopened on indoor reload")
 check(g.social.trust(kid.id)==2 and g.social.trust(parent.id)==1,"social history lost")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(Save))
 print("PASSENGERS, SCHOOL, FAMILY, DOORS AND SAVES: ",failures," failures")
 quit(int(failures>0))
