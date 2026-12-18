extends RefCounted

static func run(g):
 var m=g.cast[1]
 var c=g.chaya
 var old=m.root.visible
 var home=m.root.transform
 var camera=g.cam.global_transform
 var visible=g.hero.root.visible
 c.cancel(g)
 m.root.visible=true
 m.root.position=c.board.position
 m.root.rotation.y=c.board.rotation.y
 g.check(c.begin(g) and c.active and c.board.visible,"Chaya adi begins at the counter")
 var ok=true
 var peak=0.
 var pours=0
 var flowing=false
 for j in 157:
  g.pose(m,.05,0.)
  c.tick(g,.05)
  c.camera(g,.05)
  if c.active and j==10:
   g.check(not g.hero.root.visible and g.cam.global_position.distance_to(m.head.global_position)<1.7,"Tea counter close-up and player occlusion")
  var total=c.ml[0]+c.ml[1]+c.airborne
  if absf(total-150.)>.001 or minf(c.ml[0],c.ml[1])<0. or c.airborne<-.0001:ok=false
  peak=maxf(peak,c.airborne)
  if c.stream.visible and not flowing:pours+=1
  flowing=c.stream.visible
 g.check(ok and peak>20. and pours==3,"Three separate tea pulls conserve 150 ml including liquid in flight")
 g.check(c.error<.004,"Rajan holds both vessels within 4 mm throughout the pour")
 g.check(not c.busy and not c.active and c.ml[1]==150. and c.cups[1].foam.visible and c.cups[1].node.position.distance_to(c.rest[1])<.0001,"Tea lands on the saucer with foam and camera released")
 g.check(c.begin(g,false) and c.busy and not c.active,"Ambient customer service keeps the player in control")
 c.tick(g,1.79)
 c.cancel(g)
 g.check(not c.board.visible and m.hands[0].visible and m.hands[1].visible and g.hero.root.visible==visible,"Skipping a pull restores hands and hero")
 m.root.transform=home
 m.root.visible=old
 g.cam.global_transform=camera
 g.pose(m,.016,0.)
 # Check background service in isolation. The full visit, visible glass
 # and payment are tested through the public controls in cafe_checks.gd.
 var cash=g.cash
 var energy=g.stamina
 var hero_mode=g.mode
 var active=g.active
 g.mode="foot"
 g.active="Rajan"
 m.root.visible=true
 g.cash=3
 g.tea_service.watch(g)
 g.check(g.cash==3 and c.active,"Watching the demonstration is free")
 c.cancel(g)
 var guest=g.tea_service.drinkers[0]
 var w=guest.person
 var visitor=w.m
 var showed=visitor.root.visible
 visitor.root.visible=true
 w.service="CHAYA"
 var served=false
 for j in 388:
  g.pose(m,.05,0.)
  g.pose(visitor,.05,0.)
  g.tea_service.tick(g,.05)
  if guest.cup.node.visible and not c.active and w.service=="DRINK":served=true
 g.check(served and w.service=="DONE" and not c.busy and not guest.cup.node.visible and visitor.hands[1].visible,"Rajan serves one waiting customer who takes three sips and returns the glass")
 w.service=""
 visitor.root.visible=showed
 g.mode=hero_mode
 g.active=active
 g.cash=cash
 g.stamina=energy
 m.root.visible=old
