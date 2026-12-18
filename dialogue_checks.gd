extends SceneTree

# These run against actual shaped glyphs, including the player's system fonts.
const Hud=preload("res://hud.gd")
const MANJU="Manju   ·   A ginger tabby from the house.\nBring a fish from the jetty."
var failures=0
func _initialize():call_deferred("run")

func expect(ok,label):
 if not ok:
  print("FAIL ",label)
  failures+=1

func check_text(par,width):
 expect(par.get_line_count()>0,"missing paragraph")
 for j in par.get_line_count():
  expect(par.get_line_width(j)<=width+.5,"paragraph exceeds available width")

func run():
 var h=Hud.new()
 var g={"ready_to_play":false,"paper":preload("res://newspaper.gd").new(),"dialogue":MANJU,"actions":[["Stroke her fur"],["Leave quietly"]]}
 h.g=g
 root.add_child(h)
 var width=h.title.get_string_size(MANJU.get_slice("\n",0),HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
 print("Manju heading ",width," px, previously 560 px available")
 var cases=[
  [MANJU,["Stroke her fur","Leave quietly"]],
  ["Striped squirrel   ·   The striped tail flicks. Stay still and watch.\nBring a fallen mango.",["Watch quietly","Leave quietly"]],
  ["Gopi is asleep.",["Leave quietly"]],
  ["Provisions\n99 bananas, 72 mangoes, rice, spices and okra.\nCook dal, spices and okra together at home.",["Eat a mango","Eat the banana","Mark the home kitchen","Back to bag"]],
  ["K".repeat(64)+"\n"+("The jetty is at the other end of town. ").repeat(6),["Move to the marked spot by the old house beyond the fields to meet the driver","Visit the market","Ask again","Maybe later"]]]
 for resolution in [Vector2(1440,900),Vector2(1280,800),Vector2(960,600),Vector2(540,440)]:
  h.size=resolution
  for sample in cases:
   g.dialogue=sample[0]
   g.actions=sample[1].map(func(x):return [x])
   var layout=h._menu_layout()
   var card=Rect2(layout.origin,layout.extent*layout.fit)
   expect(Rect2(Vector2.ZERO,resolution).encloses(card),"card outside viewport")
   check_text(layout.heading,layout.extent.x-60.)
   if sample[0]==MANJU and resolution.x>=960:
    expect(layout.heading.get_line_count()==1,"Manju heading fits on one line")
   if sample==cases.back():expect(layout.heading.get_line_count()>1,"long name wraps")
   var end=24.+layout.heading.get_size().y
   if layout.message:
    check_text(layout.message,layout.extent.x-60.)
    expect(layout.message_top>=end+10.,"heading overlaps body")
    end=layout.message_top+layout.message.get_size().y
   for i in g.actions.size():
    var row=layout.rows[i]
    check_text(row.option,row.rect.size.x-78.)
    expect(row.rect.position.y>=end+9. and row.rect.size.y>=row.option.get_size().y+16.,"row collision")
    end=row.rect.end.y
    var area=h.action_area(i)
    expect(card.encloses(area) and area.has_point(layout.origin+row.rect.get_center()*layout.fit),"click misses displayed action")
    if i>0:expect(not area.intersects(h.action_area(i-1)),"action hit boxes overlap")
   check_text(layout.footer,layout.extent.x-54.)
   expect(layout.footer_top>end and layout.footer_top+layout.footer.get_size().y<=layout.extent.y-14.,"footer overflow")
 g.dialogue=g.paper.READER
 expect(h.action_area(0)==g.paper.action_area(h,0),"newspaper uses its own click layout")
 h.free()
 print("DIALOGUE 20 layouts, failures = ",failures)
 quit(1 if failures else 0)
