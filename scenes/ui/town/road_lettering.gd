class_name RoadLettering
## The game's lettering: road paint, with bowls cut from a few straight edges like the models.
##
## Every letter is a set of strokes, 1000 units to the em, turned into flat convex pieces.
## mesh() lays a line of them on the ground for the town, and tools/ui/build_font.gd writes the
## same letters to assets/fonts/road_paint.ttf for the rest of the UI.

const EM := 1000.0
const CAP := 700.0
const HALF := 58.0
const FALLBACK := "?"
const STAR := "★"

static var _pieces := {}


## How far a line runs, in ems.
static func width(text: String) -> float:
	var total := 0.0
	for c in text:
		total += _glyph(c)[0]
	return total / EM


## A line of paint on the XZ plane, starting at the origin and read from +Z. `cap` is the
## height of a capital in metres, and `stretch` makes it longer up the road, not wider.
static func mesh(text: String, cap: float, stretch := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var unit := cap / CAP
	var x := 0.0
	for c in text:
		for piece: PackedVector2Array in pieces(c):
			for i in range(1, piece.size() - 1):
				for p: Vector2 in [piece[0], piece[i + 1], piece[i]]:
					st.add_vertex(Vector3((x + p.x) * unit, 0, -p.y * unit * stretch))
		x += _glyph(c)[0]
	return st.commit()


## A letter's convex pieces, wound anticlockwise with Y up.
static func pieces(c: String) -> Array:
	if not _pieces.has(c):
		var glyph := _glyph(c)
		var band := PackedVector2Array([Vector2(-500, glyph[1]), Vector2(1500, glyph[1]),
				Vector2(1500, glyph[2]), Vector2(-500, glyph[2])])
		var made := []
		for stroke in glyph[3]:
			for quad in _stroke_quads(stroke):
				for piece in Geometry2D.intersect_polygons(quad, band):
					if _area(piece) < 0:
						piece.reverse()
					made.append(piece)
		if c == STAR:
			made = _star()
		_pieces[c] = made
	return _pieces[c]


## The same star as the locks' (LockMark), as a kite for each point.
static func _star() -> Array:
	var outline := LockMark.outline(LockMark.Shape.STAR)
	var middle := Vector2(370, 370)
	var made := []
	for i in range(0, outline.size(), 2):
		var kite := PackedVector2Array([middle])
		for j in [i - 1, i, i + 1]:
			kite.append(outline[posmod(j, outline.size())] * 740.0 + Vector2(370, 355))
		made.append(kite)
	return made


static func advance(c: String) -> float:
	return _glyph(c)[0]


static func _area(polygon: PackedVector2Array) -> float:
	var area := 0.0
	for i in polygon.size():
		area += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return area / 2.0


## A stroke as a quad for each of its segments, mitred where they meet, except at a sharp
## point like a V's, where they just cross. A stroke that ends where it starts is joined up.
static func _stroke_quads(stroke: PackedVector2Array) -> Array:
	var points := PackedVector2Array()
	for p in stroke:
		# A curve often starts where a stem ends.
		if points.is_empty() or points[-1].distance_to(p) > 1.0:
			points.append(p)
	var closed := points[0].distance_to(points[-1]) < 1.0
	var last := points.size() - 1
	var quads := []
	for i in last:
		var side := (points[i + 1] - points[i]).normalized().orthogonal()
		var before := side
		var after := side
		if i > 0 or closed:
			before = (points[i] - points[i - 1 if i > 0 else last - 1]).normalized().orthogonal()
		if i < last - 1 or closed:
			after = (points[i + 2 if i < last - 1 else 1] - points[i + 1]).normalized().orthogonal()
		var from := _mitre(side, before)
		var to := _mitre(side, after)
		quads.append(PackedVector2Array([points[i] - from, points[i + 1] - to, points[i + 1] + to, points[i] + from]))
	return quads


static func _mitre(side: Vector2, next: Vector2) -> Vector2:
	var middle := (side + next).normalized()
	if middle.dot(side) < 0.6:
		return side * HALF
	return middle * HALF / middle.dot(side)


# -- drawing the letters -------------------------------------------------------

static func _line(points: Array) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in range(0, points.size(), 2):
		line.append(Vector2(points[i], points[i + 1]))
	return line


## Part of an ellipse, from one angle to another in degrees, in straight edges.
static func _arc(cx: float, cy: float, rx: float, ry: float, from: float, to: float) -> PackedVector2Array:
	var steps := maxi(2, roundi(absf(to - from) / 36.0))
	var arc := PackedVector2Array()
	for i in steps + 1:
		var angle := deg_to_rad(lerpf(from, to, float(i) / steps))
		arc.append(Vector2(cx + cos(angle) * rx, cy + sin(angle) * ry))
	return arc


## A whole ellipse with flats at the top, bottom and sides.
static func _ring(cx: float, cy: float, rx: float, ry: float) -> PackedVector2Array:
	var out := 1.0 / cos(PI / 8)
	var ring := PackedVector2Array()
	for i in 9:
		var angle := TAU * (i + 0.5) / 8
		ring.append(Vector2(cx + cos(angle) * rx * out, cy + sin(angle) * ry * out))
	return ring


## [advance, lowest, highest, strokes]
static func _glyph(c: String) -> Array:
	match c:
		" ": return [260, 0, 1, []]
		"A": return [520, 0, 700, [_line([20, -70, 260, 730, 500, -70]), _line([120, 210, 400, 210])]]
		"B": return [510, 0, 700, [_line([110, 0, 110, 700]),
				_line([110, 642, 270, 642]) + _arc(270, 501, 115, 141, 90, -90) + _line([110, 360]),
				_line([110, 360, 285, 360]) + _arc(285, 209, 130, 151, 90, -90) + _line([110, 58])]]
		"C": return [510, 0, 700, [_arc(290, 350, 205, 292, 48, 312)]]
		"D": return [540, 0, 700, [_line([110, 0, 110, 700]),
				_line([110, 642, 230, 642]) + _arc(230, 350, 215, 292, 90, -90) + _line([110, 58])]]
		"E": return [460, 0, 700, [_line([110, 0, 110, 700]), _line([110, 642, 420, 642]), _line([110, 355, 385, 355]), _line([110, 58, 425, 58])]]
		"F": return [440, 0, 700, [_line([110, 0, 110, 700]), _line([110, 642, 415, 642]), _line([110, 340, 380, 340])]]
		"G": return [560, 0, 700, [_arc(290, 350, 205, 292, 48, 300) + _line([470, 175, 470, 330, 300, 330])]]
		"H": return [560, 0, 700, [_line([110, 0, 110, 700]), _line([450, 0, 450, 700]), _line([110, 355, 450, 355])]]
		"I": return [220, 0, 700, [_line([110, 0, 110, 700])]]
		"J": return [430, 0, 700, [_line([320, 700, 320, 230]) + _arc(190, 210, 130, 152, 0, -150)]]
		"K": return [490, 0, 700, [_line([110, 0, 110, 700]), _line([440, 790, 110, 280]), _line([210, 430, 470, -80])]]
		"L": return [430, 0, 700, [_line([110, 0, 110, 700]), _line([110, 58, 405, 58])]]
		"M": return [680, 0, 700, [_line([110, 0, 110, 700]), _line([570, 0, 570, 700]), _line([90, 740, 340, 240, 590, 740])]]
		"N": return [570, 0, 700, [_line([110, 0, 110, 700]), _line([460, 0, 460, 700]), _line([90, 740, 480, -40])]]
		"O": return [580, 0, 700, [_ring(290, 350, 212, 292)]]
		"P": return [480, 0, 700, [_line([110, 0, 110, 700]),
				_line([110, 642, 260, 642]) + _arc(260, 470, 140, 172, 90, -90) + _line([110, 298])]]
		"Q": return [580, -60, 700, [_ring(290, 350, 212, 292), _line([320, 230, 520, -90])]]
		"R": return [500, 0, 700, [_line([110, 0, 110, 700]),
				_line([110, 642, 260, 642]) + _arc(260, 480, 140, 162, 90, -90) + _line([110, 318]), _line([245, 330, 455, -80])]]
		"S": return [480, 0, 700, [_arc(240, 500, 150, 142, 35, 270) + _arc(240, 208, 160, 150, 90, -145)]]
		"T": return [470, 0, 700, [_line([20, 642, 450, 642]), _line([235, 0, 235, 642])]]
		"U": return [550, 0, 700, [_line([110, 700, 110, 230]) + _arc(275, 230, 165, 172, 180, 360) + _line([440, 700])]]
		"V": return [510, 0, 700, [_line([20, 770, 255, -30, 490, 770])]]
		"W": return [740, 0, 700, [_line([20, 770, 195, -30, 370, 620, 545, -30, 720, 770])]]
		"X": return [500, 0, 700, [_line([20, -70, 480, 770]), _line([20, 770, 480, -70])]]
		"Y": return [490, 0, 700, [_line([10, 770, 245, 320, 480, 770]), _line([245, 0, 245, 350])]]
		"Z": return [470, 0, 700, [_line([45, 642, 420, 642]), _line([390, 700, 80, 0]), _line([45, 58, 430, 58])]]
		"a": return [500, 0, 500, [_line([390, 0, 390, 500]), _ring(235, 250, 155, 192)]]
		"b": return [500, 0, 700, [_line([110, 0, 110, 700]), _ring(265, 250, 155, 192)]]
		"c": return [420, 0, 500, [_arc(240, 250, 160, 192, 48, 312)]]
		"d": return [500, 0, 700, [_line([390, 0, 390, 700]), _ring(235, 250, 155, 192)]]
		"e": return [480, 0, 500, [_arc(240, 250, 160, 192, 0, 312), _line([90, 230, 455, 230])]]
		"f": return [320, 0, 700, [_line([140, 0, 140, 530]) + _arc(250, 540, 110, 102, 180, 80), _line([25, 442, 300, 442])]]
		"g": return [500, -200, 500, [_line([390, 500, 390, -40]) + _arc(235, -40, 155, 102, 0, -145), _ring(235, 250, 155, 192)]]
		"h": return [500, 0, 700, [_line([110, 0, 110, 700]), _arc(250, 270, 140, 172, 180, 0) + _line([390, 0])]]
		"i": return [220, 0, 700, [_line([110, 0, 110, 500]), _line([110, 580, 110, 700])]]
		"j": return [240, -200, 700, [_line([130, 500, 130, -40]) + _arc(30, -40, 100, 102, 0, -90), _line([130, 580, 130, 700])]]
		"k": return [430, 0, 700, [_line([110, 0, 110, 700]), Geometry2D.intersect_polyline_with_polygon(_line([400, 580, 110, 190]), _line([-99, -99, 999, -99, 999, 500, -99, 500]))[0], _line([195, 310, 410, -70])]]
		"l": return [220, 0, 700, [_line([110, 0, 110, 700])]]
		"m": return [730, 0, 500, [_line([110, 0, 110, 500]), _arc(237, 270, 128, 172, 180, 0) + _line([365, 0]), _arc(493, 270, 127, 172, 180, 0) + _line([620, 0])]]
		"n": return [500, 0, 500, [_line([110, 0, 110, 500]), _arc(250, 270, 140, 172, 180, 0) + _line([390, 0])]]
		"o": return [470, 0, 500, [_ring(235, 250, 160, 192)]]
		"p": return [500, -200, 500, [_line([110, -200, 110, 500]), _ring(265, 250, 155, 192)]]
		"q": return [500, -200, 500, [_line([390, -200, 390, 500]), _ring(235, 250, 155, 192)]]
		"r": return [340, 0, 500, [_line([110, 0, 110, 500]), _arc(270, 262, 160, 180, 180, 80)]]
		"s": return [400, 0, 500, [_arc(200, 348, 120, 94, 30, 270) + _arc(200, 152, 128, 94, 90, -150)]]
		"t": return [340, 0, 640, [_line([140, 640, 140, 160]) + _arc(245, 160, 105, 102, 180, 280), _line([25, 442, 315, 442])]]
		"u": return [500, 0, 500, [_line([110, 500, 110, 230]) + _arc(250, 230, 140, 172, 180, 360), _line([390, 0, 390, 500])]]
		"v": return [420, 0, 500, [_line([10, 570, 210, -30, 410, 570])]]
		"w": return [620, 0, 500, [_line([10, 570, 165, -30, 310, 440, 455, -30, 610, 570])]]
		"x": return [420, 0, 500, [_line([10, -70, 410, 570]), _line([10, 570, 410, -70])]]
		"y": return [420, -200, 500, [_line([10, 570, 220, 10]), _line([410, 570, 120, -270])]]
		"z": return [400, 0, 500, [_line([40, 442, 360, 442]), _line([325, 500, 75, 0]), _line([40, 58, 365, 58])]]
		"0": return [500, 0, 700, [_ring(250, 350, 172, 292)]]
		"1": return [340, 0, 700, [_line([210, 0, 210, 700]), _line([30, 500, 230, 660])]]
		"2": return [470, 0, 700, [_arc(230, 480, 150, 162, 165, -25) + _line([75, 40]), _line([45, 58, 420, 58])]]
		"3": return [470, 0, 700, [_arc(215, 502, 145, 140, 150, -90) + _line([150, 362]), _line([150, 362]) + _arc(215, 210, 160, 152, 90, -150)]]
		"4": return [490, 0, 700, [_line([340, 0, 340, 700]), _line([350, 740, 60, 210]), _line([40, 215, 460, 215])]]
		"5": return [470, 0, 700, [_line([405, 642, 115, 642]), _line([120, 700, 105, 340]), _line([105, 385]) + _arc(225, 228, 165, 170, 90, -145)]]
		"6": return [480, 0, 700, [_ring(240, 222, 155, 164), _arc(350, 260, 265, 390, 180, 105)]]
		"7": return [430, 0, 700, [_line([25, 642, 400, 642]), _line([375, 700, 140, -70])]]
		"8": return [480, 0, 700, [_ring(240, 508, 132, 134), _ring(240, 214, 157, 156)]]
		"9": return [480, 0, 700, [_ring(240, 478, 155, 164), _arc(130, 440, 265, 390, 0, -75)]]
		".": return [220, 0, 125, [_line([110, 0, 110, 125])]]
		",": return [220, -120, 125, [_line([125, 160, 60, -160])]]
		":": return [220, 0, 480, [_line([110, 0, 110, 125]), _line([110, 355, 110, 480])]]
		"!": return [220, 0, 700, [_line([110, 0, 110, 125]), _line([110, 215, 110, 700])]]
		"?": return [420, 0, 700, [_arc(200, 505, 135, 137, 160, -50) + _line([200, 330, 200, 210]), _line([200, 0, 200, 125])]]
		"'": return [180, 470, 700, [_line([90, 470, 90, 700])]]
		"-": return [340, 0, 700, [_line([50, 280, 290, 280])]]
		"<": return [420, 0, 700, [_line([350, 570, 100, 330, 350, 90])]]
		">": return [420, 0, 700, [_line([70, 570, 320, 330, 70, 90])]]
		"&": return [560, 0, 700, [_ring(235, 520, 105, 122), _line([170, 420, 520, -60]), _line([290, 415, 190, 370]) + _arc(230, 205, 150, 147, 130, 330) + _line([470, 330])]]
		"(": return [280, -80, 760, [_arc(330, 340, 220, 450, 120, 240)]]
		")": return [280, -80, 760, [_arc(-50, 340, 220, 450, 60, -60)]]
		STAR: return [800, 0, 700, []]
		"/": return [380, 0, 700, [_line([20, -70, 360, 770])]]
	return _glyph(FALLBACK)
