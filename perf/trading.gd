extends "res://original_trading.gd"

func directory(g,page=0):
 super.directory(g,page)
 if page==0:g.actions.push_front(g.cafe.stall.directory_row(g))
