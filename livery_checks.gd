extends RefCounted
const Finishes=preload("res://livery.gd")
const Enamel=preload("res://enamel.gd")

static func _key(g,code,shift=false):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 e.shift_pressed=shift
 g._unhandled_input(e)

static func run(g):
 var workshop=g.livery
 var before=workshop.snapshot()
 var calls=g.service_model
 g.dialogue=""
 g.board={}
 workshop.restore({})
 _key(g,KEY_Y)
 _key(g,KEY_P)
 g.check(workshop.active and workshop.panel.visible,"paint shop opens inside the vehicle viewer")
 if not workshop.active:return
 g.check(g.viewer.cam.h_offset>0.,"preview is framed beside the paint drawer")
 _key(g,KEY_F)
 var pending=workshop.draft.duplicate(true)
 g.check(pending.size()==15 and workshop.snapshot().is_empty(),"fleet recolour staged without changing the save")
 var coverage=true
 for record in g.viewer.RECORDS:
  var k=record[0]
  var scheme=Finishes.scheme(k,pending.get(k,{}))
  var slots=Enamel.channels(k)
  coverage=coverage and "body" in slots and scheme.has_all(slots) and Enamel.defaults(k).has_all(slots)
  coverage=coverage and scheme==Finishes.scheme(k,JSON.parse_string(JSON.stringify(pending.get(k,{}))))
 g.check(coverage,"all 15 models have deterministic colours and paint masks for their supported parts")
 var taxi=Finishes.scheme("taxi",pending.taxi)
 var bus=Finishes.scheme("bus",pending.bus)
 g.check(taxi.body.get_luminance()<.22 and taxi.roof.r>.8 and taxi.roof.b<.3 and bus.body.r>bus.body.g*2. and bus.roof.g>.6,"random fleet retains taxi and KSRTC identity")
 _key(g,KEY_A,true)
 g.check(workshop.draft.is_empty(),"fleet reset restores the original finishes")
 _key(g,KEY_Z)
 g.check(workshop.draft==pending,"one undo reverses a whole-fleet reset")
 _key(g,KEY_ESCAPE)
 g.check(not workshop.active and g.viewer and is_zero_approx(g.viewer.cam.h_offset) and workshop.snapshot().is_empty(),"cancel clears staged paint and recentres the studio")
 _key(g,KEY_P)
 _key(g,KEY_R)
 var randomised=workshop.draft.duplicate(true)
 _key(g,KEY_R)
 g.check(randomised!=workshop.draft and workshop.draft.size()==1,"individual shuffle leaves other models intact")
 _key(g,KEY_A)
 _key(g,KEY_H)
 for c in "1c4e62":
  var e=InputEventKey.new()
  e.unicode=c.unicode_at(0)
  e.pressed=true
  g._unhandled_input(e)
 _key(g,KEY_ENTER)
 _key(g,KEY_W)
 g.check(workshop.active and workshop.draft.get("bus",{}).get("body")=="1c4e62" and workshop.preview.get("wear")==.4,"hex entry and wear change only the preview")
 _key(g,KEY_BRACKETRIGHT)
 g.check(g.viewer.item[0]=="jeep" and workshop.draft.has("bus"),"browse to another model without losing staged edits")
 _key(g,KEY_DOWN)
 _key(g,KEY_RIGHT)
 _key(g,KEY_ENTER)
 var colours=workshop.snapshot()
 g.check(not workshop.active and colours.has_all(["bus","jeep"]) and colours.size()==2 and calls==g.service_model,"save paints two vehicles without changing the bus on duty")
 _key(g,KEY_ESCAPE)
 workshop.restore({"taxi":{"body":"oops"},"jeep":{"wear":-1,"roof":true},"alien":{"body":"baadff"}})
 g.check(workshop.snapshot()=={"jeep":{"wear":0.}},"malformed colour entries are ignored and wear is bounded")
 workshop.restore(JSON.parse_string(JSON.stringify(colours)))
 g.check(workshop.snapshot()==colours,"saved custom finishes survive a JSON round trip")
 workshop.restore(before)

