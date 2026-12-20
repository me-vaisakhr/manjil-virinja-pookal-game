extends "res://original_workday.gd"

func fit(h,x,y,s,pt,color,limit):
 if not h.get("touch"):
  super.fit(h,x,y,s,pt,color,limit)
  return
 while pt>12 and h.body.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>limit:pt-=1
 h.line_text(x,y,s,pt,color)
