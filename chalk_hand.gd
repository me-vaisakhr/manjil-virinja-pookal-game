extends RefCounted

# A chalk hand in 24 units per line, with caps at 3, x-height at 8 and baseline
# at 18. Each entry gives the ink width and the path of the chalk. A slash
# lifts the hand. "q" takes a bend (control point) followed by a destination.
const BOARD = preload("res://fonts/board.tres")
const SPACE := 7.5
const TRACK := 4.5
const GLYPHS := {
	"A":[12,"0 18 5 4 q 6 1 7 4 12 18/2 13 10 13"],
	"B":[11,"1 18 0 4 q 10 1 10 6 q 10 10 1 10 q 11 9 11 14 q 11 19 1 18"],
	"C":[11,"11 5 q 9 2 5 3 q 0 4 0 11 q 0 18 6 18 q 9 18 11 15"],
	"D":[12,"1 18 0 4 q 11 1 12 10 q 12 18 1 18"],
	"E":[10,"10 3 0 4 1 18 10 18/1 11 8 10"],
	"F":[10,"1 18 0 4 10 3/0 11 8 10"],
	"G":[12,"11 5 q 9 2 5 3 q 0 4 0 11 q 0 18 6 18 q 9 18 12 16 12 11 7 11"],
	"H":[11,"0 3 1 18/11 3 11 18/1 11 11 10"],
	"I":[6,"0 3 6 3/3 3 3 18/0 18 6 18"],
	"J":[9,"3 3 9 3/8 3 8 13 q 8 18 4 18 q 1 18 0 15"],
	"K":[11,"0 3 1 18/10 3 1 12/5 9 11 18"],
	"L":[9,"0 3 1 18 9 18"],
	"M":[14,"0 18 1 3 7 14 13 3 14 18"],
	"N":[12,"0 18 0 3 11 18 12 3"],
	"O":[12,"6 3 q 0 3 0 11 q 0 18 6 18 q 12 18 12 10 q 12 3 6 3"],
	"P":[11,"1 18 0 4 q 10 1 11 7 q 11 12 1 12"],
	"Q":[13,"6 3 q 0 3 0 11 q 0 18 6 18 q 12 18 12 10 q 12 3 6 3/7 14 13 20"],
	"R":[11,"1 18 0 4 q 10 1 10 7 q 10 11 1 11/5 11 11 18"],
	"S":[10,"10 5 q 8 2 4 3 q 0 4 1 7 q 1 9 6 10 q 11 11 10 15 q 9 18 5 18 q 2 18 0 16"],
	"T":[12,"0 4 12 3/6 4 6 18"],
	"U":[11,"0 3 0 12 q 0 18 6 18 q 11 18 11 12 11 3"],
	"V":[12,"0 3 6 18 12 3"],
	"W":[17,"0 3 4 18 9 6 13 18 17 3"],
	"X":[11,"0 3 11 18/11 3 0 18"],
	"Y":[12,"0 3 6 11 12 3/6 11 6 18"],
	"Z":[11,"0 4 11 3 0 18 11 18"],
	"a":[10,"8 10 q 7 8 4 8 q 0 9 0 14 q 0 18 3 18 q 7 18 8 12/8 8 8 15 q 8 18 10 18"],
	"b":[9,"0 3 0 18/0 13 q 2 8 6 8 q 9 8 9 13 q 9 18 4 18 q 1 18 0 16"],
	"c":[8,"8 9 q 7 8 5 8 q 0 8 0 14 q 0 18 4 18 q 6 18 8 16"],
	"d":[10,"8 10 q 7 8 4 8 q 0 9 0 14 q 0 18 3 18 q 7 18 8 12/9 3 8 15 q 8 18 10 18"],
	"e":[9,"0 13 q 9 13 8 10 q 8 8 5 8 q 0 8 0 14 q 0 18 5 18 q 7 18 9 16"],
	"f":[7,"7 4 q 6 2 4 3 q 2 4 2 8 3 18/0 10 6 9"],
	"g":[9,"8 10 q 7 8 4 8 q 0 9 0 14 q 0 17 3 17 q 7 17 8 12/8 8 8 17 q 8 22 4 22 q 2 22 0 21"],
	"h":[9,"0 3 0 18/0 14 q 2 8 6 8 q 9 8 9 12 9 18"],
	"i":[2,"1 4/1 8 1 16 q 1 18 2 18"],
	"j":[5,"5 4/5 8 5 17 q 5 24 0 21"],
	"k":[8,"0 3 0 18/8 8 0 14/4 12 8 18"],
	"l":[4,"1 3 1 15 q 1 19 4 17"],
	"m":[14,"0 8 0 18/0 13 q 2 8 5 8 q 7 8 7 12 7 18/7 13 q 9 8 12 8 q 14 8 14 12 14 18"],
	"n":[9,"0 8 0 18/0 13 q 2 8 6 8 q 9 8 9 12 9 18"],
	"o":[9,"5 8 q 0 8 0 14 q 0 18 4 18 q 9 18 9 13 q 9 8 5 8"],
	"p":[9,"0 8 0 22/0 13 q 2 8 6 8 q 9 8 9 12 q 9 18 4 18 q 1 18 0 16"],
	"q":[9,"8 10 q 7 8 4 8 q 0 9 0 14 q 0 18 3 18 q 7 18 8 12/8 8 9 22"],
	"r":[7,"0 8 0 18/0 14 q 2 7 7 8"],
	"s":[8,"8 9 q 6 7 3 8 q 0 9 1 11 q 1 12 5 13 q 8 14 7 16 q 5 20 0 17"],
	"t":[7,"3 4 3 15 q 3 20 7 17/0 9 7 9"],
	"u":[9,"0 8 0 14 q 0 18 3 18 q 7 18 8 12/8 8 8 15 q 8 18 9 18"],
	"v":[9,"0 8 4 18 9 8"],
	"w":[14,"0 8 3 18 7 10 10 18 14 8"],
	"x":[9,"0 8 9 18/9 8 0 18"],
	"y":[9,"0 8 4 18/9 8 4 19 q 3 23 0 22"],
	"z":[8,"0 9 8 8 0 18 8 18"],
	"0":[10,"5 3 q 0 3 0 11 q 0 18 5 18 q 10 18 10 10 q 10 3 5 3"],
	"1":[7,"0 7 4 3 4 18/0 18 7 18"],
	"2":[10,"0 7 q 1 3 5 3 q 10 3 9 8 q 8 11 0 18 10 18"],
	"3":[10,"0 5 q 2 3 5 3 q 9 3 9 6 q 9 10 4 10 q 10 10 10 14 q 10 18 5 18 q 2 18 0 16"],
	"4":[11,"8 18 8 3 0 13 11 13"],
	"5":[10,"10 3 1 3 1 10 q 3 9 5 9 q 10 9 10 13 q 10 18 5 18 q 2 18 0 16"],
	"6":[10,"9 4 q 7 2 4 4 q 0 6 0 13 q 0 18 5 18 q 10 18 10 13 q 10 9 6 9 q 2 9 0 13"],
	"7":[10,"0 4 10 3 q 5 11 3 18/3 10 8 10"],
	"8":[10,"5 10 q 9 9 9 6 q 9 3 5 3 q 1 3 1 6 q 1 9 5 10 q 10 11 10 14 q 10 18 5 18 q 0 18 0 14 q 0 11 5 10"],
	"9":[10,"1 17 q 3 19 6 17 q 10 15 10 8 q 10 3 5 3 q 0 3 0 8 q 0 12 4 12 q 8 12 10 8"],
	"!":[2,"1 3 1 13/1 18"],
	"\"":[5,"1 3 0 7/5 3 4 7"],
	"#":[12,"5 3 2 18/10 3 7 18/1 8 12 8/0 13 11 13"],
	"$":[10,"10 6 q 7 3 4 4 q 0 5 1 8 q 2 10 6 11 q 11 12 10 15 q 8 19 0 16/5 2 5 20"],
	"%":[14,"1 18 13 3/3 3 q 0 3 0 6 q 0 9 3 9 q 6 9 6 6 q 6 3 3 3/11 12 q 8 12 8 15 q 8 18 11 18 q 14 18 14 15 q 14 12 11 12"],
	"&":[13,"13 18 3 8 q 0 3 5 3 q 11 3 6 8 q 0 11 0 14 q 0 18 4 18 q 9 18 12 10"],
	"'":[2,"2 3 1 7"],
	"(":[5,"5 2 q -4 10 5 21"],
	")":[5,"0 2 q 9 10 0 21"],
	"*":[9,"4 3 4 12/0 5 9 10/0 10 9 5"],
	"+":[10,"0 11 10 11/5 6 5 16"],
	",":[3,"3 17 0 21"],
	"-":[7,"0 12 7 12"],
	".":[2,"1 18"],
	"/":[9,"9 2 0 20"],
	":":[2,"1 9/1 17"],
	";":[3,"3 9/3 17 0 21"],
	"<":[10,"10 6 0 11 10 16"],
	"=":[10,"0 9 10 9/0 13 10 13"],
	">":[10,"0 6 10 11 0 16"],
	"?":[9,"0 6 q 1 3 5 3 q 9 3 9 7 q 9 9 6 10 q 4 11 4 13/4 18"],
	"@":[16,"11 8 10 12 q 10 17 14 14 q 16 12 16 9 q 16 3 9 3 q 0 3 0 12 q 0 21 12 18/10 9 q 5 6 5 12 q 5 17 10 12"],
	"[":[5,"5 2 0 2 0 21 5 21"],
	"\\":[9,"0 2 9 20"],
	"]":[5,"0 2 5 2 5 21 0 21"],
	"^":[10,"0 10 5 3 10 10"],
	"_":[10,"0 20 10 20"],
	"\u0060":[3,"0 3 3 6"],
	"{":[6,"6 2 q 3 2 3 6 q 3 11 0 11 q 3 11 3 16 q 3 21 6 21"],
	"|":[2,"1 2 1 21"],
	"}":[6,"0 2 q 3 2 3 6 q 3 11 6 11 q 3 11 3 16 q 3 21 0 21"],
	"~":[11,"0 12 q 2 8 6 11 q 9 14 11 10"],
	"×":[10,"0 6 10 16/10 6 0 16"],
	"÷":[10,"0 11 10 11/5 6/5 16"],
	"−":[10,"0 11 10 11"],
	"±":[10,"0 9 10 9/5 4 5 14/0 18 10 18"],
	"≠":[10,"0 9 10 9/0 13 10 13/9 5 1 17"],
	"≤":[10,"10 5 0 10 10 15/0 18 10 18"],
	"≥":[10,"0 5 10 10 0 15/0 18 10 18"],
	"π":[11,"0 9 11 8/3 9 q 4 14 2 18/8 9 q 7 20 11 17"],
	"√":[14,"0 11 3 10 6 18 11 3 14 3"],
	"°":[6,"3 3 q 0 3 0 6 q 0 9 3 9 q 6 9 6 6 q 6 3 3 3"],
	"₹":[10,"0 3 10 3/0 7 10 7/2 3 q 7 3 7 7 q 7 11 1 11 8 18"],
	"←":[14,"0 11 14 11/5 6 0 11 5 16"],
	"→":[14,"0 11 14 11/9 6 14 11 9 16"],
	"–":[10,"0 12 10 12"],
	"—":[15,"0 12 15 12"],
	"…":[10,"1 18/5 18/9 18"],
	"‘":[2,"2 3 0 6"],
	"’":[2,"2 3 0 6"],
	"“":[6,"2 3 0 6/6 3 4 6"],
	"”":[6,"2 3 0 6/6 3 4 6"],
	"·":[2,"1 11"]
}

static var _paths := {}

# Bake each outline just once, independent of viewport or brush size.
static func _strokes(letter:String) -> Array:
	if not _paths.has(letter):
		var strokes := []
		for path in GLYPHS[letter][1].split("/"):
			var tokens:PackedStringArray = path.split(" ")
			var points := PackedVector2Array()
			var i := 0
			while i < tokens.size():
				if tokens[i] == "q":
					var start := points[-1]
					var ctrl := Vector2(float(tokens[i+1]),float(tokens[i+2]))
					var end := Vector2(float(tokens[i+3]),float(tokens[i+4]))
					for step in range(1,6):
						var t := step * 0.2
						points.append(start.lerp(ctrl,t).lerp(ctrl.lerp(end,t),t))
					i += 5
				else:
					points.append(Vector2(float(tokens[i]),float(tokens[i+1])))
					i += 2
			strokes.append(points)
		_paths[letter] = strokes
	return _paths[letter]

static func _draw_letter(canvas:CanvasItem, at:Vector2, letter:String, unit:float, ink:Color, index:int) -> void:
	# Stable pressure and slant variation without changing the world's RNG.
	var phase := float(index) * 2.31 + letter.unicode_at(0) * 0.83
	var pressure := cos(phase)
	var slant := sin(phase)
	var transform := Transform2D(Vector2(1,slant*0.024)*unit,Vector2(-0.06+pressure*0.017,1)*unit,at+Vector2(2.8,slant*0.22)*unit)
	var width := maxf(0.95,unit*(1.66+pressure*0.09))
	var chalk := Color(ink,ink.a*(0.96+pressure*0.04))
	for stroke:PackedVector2Array in _strokes(letter):
		var points := transform * stroke
		if points.size()==1:
			canvas.draw_circle(points[0],width*0.76,chalk,true,-1,true)
		else:
			canvas.draw_polyline(points,chalk,width,true)
			if not points[0].is_equal_approx(points[-1]):
				canvas.draw_circle(points[0],width*0.5,chalk,true,-1,true)
				canvas.draw_circle(points[-1],width*0.5,chalk,true,-1,true)

static func _layout(canvas:CanvasItem, origin:Vector2, words:String, size:float, ink:Color) -> float:
	if size <= 0.0 or words.is_empty():
		return 0.0
	var unit := size/24.0
	var pixels := maxi(1,roundi(size*0.77))
	var widest := 0.0
	var y := 0.0
	var index := 0
	for line in words.replace("\r\n","\n").replace("\r","\n").replace("\t","    ").split("\n"):
		var x := 0.0
		var first := true
		for word in line.split(" "):
			if not first:
				x += SPACE*unit
			first = false
			# Let the board font shape an entire word, including combining marks.
			var shaped := false
			for letter in word:
				if not GLYPHS.has(letter):
					shaped = true
					break
			if shaped:
				if canvas:
					var baseline := BOARD.get_ascent(pixels)+(size-BOARD.get_height(pixels))*0.5
					canvas.draw_string(BOARD,origin+Vector2(x,y+baseline),word,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,ink)
				x += BOARD.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
				index += word.length()
			else:
				for letter in word:
					if canvas:
						_draw_letter(canvas,origin+Vector2(x,y),letter,unit,ink,index)
					x += (float(GLYPHS[letter][0])+TRACK)*unit
					index += 1
		widest = maxf(widest,x)
		y += size
	return widest

static func measure(words:String,size:float) -> float:
	return _layout(null,Vector2.ZERO,words,size,Color.WHITE)

static func write(canvas:CanvasItem,origin:Vector2,words:String,size:float,ink:Color) -> void:
	_layout(canvas,origin,words,size,ink)
