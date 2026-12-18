extends RefCounted
static func run(g):
 var saved=[g.flags,g.actor.position,g.pos,g.mins,g.game_time,g.active,g.prompt,g.test]
 g.test=true
 g.flags={}
 g.mins=610.
 g.shops.tick(g)
 g.switches.sync(g)
 var reachable=g.switches.boards.size()==5
 var guarded=true
 var button=InputEventKey.new()
 button.keycode=KEY_E
 button.pressed=true
 for b in g.switches.boards:
  var p=b.node.position-b.node.basis.z*.49
  # Reach across from the central aisle, clear of the school desk.
  if b.kind=="SCHOOL":p-=b.node.basis.x*.41+b.node.basis.z*.09
  p.y=g.surface_height(p.x,p.z)+.035
  g.pos=p
  g.actor.position=p
  g.update_prompt()
  var approach=(g.active=="Switchboard" and b.light.visible and preload("res://shop_layout_checks.gd")._open(g,p,p))
  if not approach:
   print("Unreachable ",b.kind," at ",p," saw ",g.active)
   reachable=false
   continue
  var old=b.levers[0].rotation.x
  g._unhandled_input(button)
  reachable=reachable and not b.light.visible and absf(b.levers[0].rotation.x-old)>1. and g.flags.get(b.key,false)
  g._unhandled_input(button)
  reachable=reachable and b.light.visible and is_equal_approx(b.levers[0].rotation.x,old)
  g.actor.position=p+b.node.basis.z*1.02
  guarded=guarded and not g.switches.nearby(g)
  if b.kind!="CHAYA":continue
  g.actor.position=p
  var shop=g.cafe_layout.period
  for i in 20:
   g.game_time+=.06
   g.shops.tick(g)
  var before=shop.fan.rotation.y
  button.keycode=KEY_X
  g._unhandled_input(button)
  for i in 20:
   g.game_time+=.06
   g.shops.tick(g)
  var stopped=shop.fan.rotation.y
  g.game_time+=.1
  g.shops.tick(g)
  g.check(b.light.visible and b.levers[1].rotation.x>0. and not is_equal_approx(before,stopped) and is_equal_approx(stopped,shop.fan.rotation.y),"Tea fan coasts to rest separately from lights")
  g._unhandled_input(button)
  button.keycode=KEY_E
  g.game_time+=.1
  g.shops.tick(g)
  g.check(not is_equal_approx(stopped,shop.fan.rotation.y) and b.levers[1].rotation.x<0.,"Tea fan spins up after restoring power")
  g.actor.position=Vector3.ZERO
  g.mins=181.
  g.shops.tick(g)
  g.actor.position=p
  g.switches.use(g)
  guarded=guarded and not b.light.visible and not g.flags.get(b.key,false) and not g.switches.nearby(g)
  g.mins=610.
  g.shops.tick(g)
  guarded=guarded and b.light.visible
 g.check(reachable,"Five reachable wall plates, E changes real room lights and lever angles")
 g.check(guarded,"Switchboards respect walls and shop hours")
 g.flags=saved[0]
 g.actor.position=saved[1]
 g.pos=saved[2]
 g.mins=saved[3]
 g.game_time=saved[4]
 g.active=saved[5]
 g.prompt=saved[6]
 g.test=saved[7]
 g.shops.tick(g)
 g.switches.sync(g)
