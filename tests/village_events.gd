extends SceneTree
# Drive actual character interactions, the calendar menu and scene save file.
const Calendar=preload("res://village_calendar.gd")
const DT=1./30.
var g
var e
var errors=0
var count=0

func _initialize():run.call_deferred()

func check(ok,msg):
 count+=1
 if not ok:
  errors+=1
  if errors<16:printerr("FAIL ",msg)

func advance(seconds):
 for i in ceili(seconds/DT):
  g.pose(g.hero,DT,0.)
  e.tick(g,DT)

func stand(point):
 g.leave_vehicle(point)
 g.hero.root.position=point
 e.tick(g,DT)
 g.update_prompt()

func press(text):
 g.update_prompt()
 check(g.active=="Village event" and text in g.prompt,"expected "+text+", got "+g.active+" "+g.prompt)
 if g.active=="Village event":
  var key=InputEventKey.new()
  key.pressed=true
  key.keycode=KEY_E
  g._unhandled_input(key)

func reload_save():
 var path="user://test-village-events.json"
 g.save_game(path)
 e.restore({},g.day)
 g.load_game(path)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 e.tick(g,DT)

func run():
 for day in range(1,46):
  for kind in ["fair","wedding"]:
   var n=Calendar.next(day,1439,kind)
   check(n.kind==kind and n.day>day and n.day<=day+14,"search horizon")
 check(not Calendar.at(1,839.9) and not Calendar.at(1,1110.) and not Calendar.at(4,900.),"boundaries")
 check(Calendar.at(3,600).stage=="prepare" and Calendar.at(3,660).stage=="gather","wedding arrival")
 check(Calendar.at(3,690).stage=="main" and Calendar.at(3,760).stage=="meal" and Calendar.at(3,830).stage=="leave","wedding stages")
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 await process_frame
 g.test=true
 await physics_frame
 e=g.events
 g.day=1
 g.mins=940.
 g.cash=50
 e.restore({},1)
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_F8
 g._unhandled_input(key)
 check("Kadavu maidan" in g.dialogue and g.actions.size()==5,"calendar shortcut")
 g.choose(3)
 check(g.stalls.guided==Calendar.NAME,"map pin")
 e.open(g)
 g.choose(2)
 check(e.info.get("stage")=="main" and g.pos.distance_to(Calendar.ENTRY)<.2,"visit fair")
 check(e.site.host and not e.site.host.wedding and e.guests.present.size()>=4,"musicians and audience")
 if not e.site.host:
  quit(1)
  return
 check(g.umbrellas._under_roof(g,Calendar.FIELD),"put umbrella away in pandal")
 check(not e.site.sheltered(Calendar.ENTRY),"open approach")
 var cover=preload("res://rain_cover.gd").new()
 e.site.add_roofs(cover)
 check(cover.count==1,"rain occlusion during fair")
 for beat in 3:
  var sound=e.site.sample(beat)
  check(sound.mix_rate==24000 and sound.data.size()>12000 and sound.data.decode_s16(104)!=0,"drum audio")
 g.households.tick(g,DT)
 var a=e.guests.present[0]
 stand(a.world-Vector3.RIGHT*1.16)
 press("Talk")
 var who=a.id
 check(who in e.row.talked and g.social.recalled(who,"met",1),"named neighbour encounter")
 var carpet=Calendar.FIELD+Vector3.BACK*2.76
 stand(carpet)
 press("Lay")
 advance(.38)
 stand(Calendar.ENTRY)
 check(e.row.petals==0 and not e.motion.action,"walking cancels before contact")
 stand(carpet)
 for i in 3:
  press("Lay")
  advance(2.3)
  check(e.row.petals==i+1 and e.site.art.carpet[i].visible,"visible flowers")
 check(e.book.contributions==1 and e.site.water.level==1,"water stand")
 stand(Calendar.FIELD+Vector3(3.2,0.,6.62))
 g.stamina=44.
 press("Drink")
 advance(1.46)
 check(e.site.water.cup.position.y>1. and g.stamina==64.,"raise cup")
 advance(1.5)
 check(e.site.water.cup.position.is_equal_approx(e.site.water.CUP),"replace cup")
 stand(Calendar.FIELD)
 press("Clap")
 if e.rhythm:
  var start=e.rhythm.start
  for i in 8:
   while e.clock<start+i:advance(DT)
   press("Clap")
   press("Clap")
   check(e.rhythm.score==i+1,"one point per beat")
  advance(.6)
 check(not e.rhythm and e.row.score==8 and e.book.contributions==1,"full rhythm, no duplicate upgrade")
 press("Clap")
 stand(Calendar.ENTRY)
 check(not e.rhythm,"walk away from music")
 e.open(g)
 g.choose(0)
 g.choose(1)
 check(g.mins==940. and "Advance" in g.dialogue,"confirm first")
 g.choose(0)
 advance(1.4)
 check(g.mins==1000. and e.info.stage=="meal","wait for sadya")
 a=e.guests.present[0]
 stand(a.world-Vector3.RIGHT*1.16)
 press("Serve")
 advance(2.4)
 check(who in e.row.served and a.has_meal and a.m.event_leaf.visible and g.social.recalled(who,"helped",1),"serve one leaf")
 check("sadya" in e.book.memory(who,2) and e.book.memory(who,9)=="","memory expires")
 reload_save()
 check(e.row.petals==3 and e.row.score==8 and who in e.row.served and e.guests.present[0].has_meal,"reload dinner")
 e.open(g)
 g.choose(1)
 g.choose(1)
 check(e.book.invited==3,"remember next wedding")
 reload_save()
 check(e.book.invited==3,"reminder survives save")
 g.mins=1110.
 advance(.1)
 check(e.guests.present.is_empty() and not e.site.art.root.visible and e.site.art.posts.collision_layer==0 and e.site.water.level==1,"pack up the festival")
 check(not e.site.sheltered(Calendar.FIELD),"no invisible umbrella cover")
 stand(Calendar.FIELD+Calendar.SIGN+Vector3.BACK*.9)
 press("calendar")
 g.choose(1)
 g.choose(0)
 g.choose(0)
 check(g.day==3 and g.mins==660. and e.site.host.wedding,"join wedding from board")
 g.left=0.
 advance(.1)
 check(e.book.invited==-1 and e.info.title in g.notice,"deliver reminder only when notice is free")
 stand(Calendar.FIELD)
 press("Greet")
 g.choose(1)
 advance(.25)
 stand(Calendar.ENTRY)
 check(g.cash==50 and e.row.gift==0,"cancel before gifting")
 stand(Calendar.FIELD)
 press("Greet")
 g.choose(1)
 advance(2.3)
 check(e.row.blessed and g.cash==45 and e.row.gift==5 and e.book.contributions==2,"single gift")
 reload_save()
 stand(Calendar.FIELD)
 press("Greet")
 check(g.actions.size()==2 and g.cash==45 and e.row.gift==5,"no second charge after save")
 g.choose(0)
 advance(2.25)
 g.day=8
 g.mins=890.
 stand(carpet)
 for i in 3:
  press("Lay")
  advance(2.3)
 check(e.book.contributions==3 and e.site.water.level==2 and e.site.water.shade.visible,"permanent roof after three events")
 g.day=9
 g.mins=600.
 advance(.2)
 check(not e.site.art.root.visible and e.site.water.roof.collision_layer!=0,"roof persists between events")
 cover.count=0
 e.site.add_roofs(cover)
 check(cover.count==1 and e.site.sheltered(Calendar.FIELD+Calendar.WATER),"water shelter only")
 stand(Vector3(122.,0.,0.))
 check(not e.site.root.visible and e.site.water.roof.collision_layer==0,"cull venue contacts")
 e.restore({},9)
 stand(Calendar.ENTRY)
 check(e.book.level()==0 and not e.site.water.root.visible,"old saves")
 print("Village events   ",count," checks   ",errors," failures")
 quit(int(errors>0))
