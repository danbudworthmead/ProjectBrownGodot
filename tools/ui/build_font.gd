extends SceneTree
## Writes RoadLettering's letters to assets/fonts/road_paint.ttf, for the UI.
##   godot --headless --path . -s tools/ui/build_font.gd
## Run a headless import afterwards.

const OUT := "res://assets/fonts/road_paint.ttf"
const FAMILY := "Road Paint"
const CHARS := " !&'(),-./0123456789:<>?ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz★"
const ASCENT := 800
const DESCENT := 230


func _initialize() -> void:
	var glyphs := [_glyph_data("?")]
	var advances := [RoadLettering.advance("?")]
	for c in CHARS:
		glyphs.append(_glyph_data(c))
		advances.append(RoadLettering.advance(c))
	var glyf := _buffer()
	var loca := _buffer()
	var hmtx := _buffer()
	var most_points := 0
	var most_contours := 0
	for i in glyphs.size():
		loca.put_u32(glyf.get_position())
		glyf.put_data(glyphs[i].data)
		hmtx.put_u16(int(advances[i]))
		hmtx.put_16(glyphs[i].left)
		most_points = maxi(most_points, glyphs[i].points)
		most_contours = maxi(most_contours, glyphs[i].contours)
	loca.put_u32(glyf.get_position())

	var head := _buffer()
	for v in [0x00010000, 0x00010000, 0, 0x5F0F3CF5]:
		head.put_u32(v)
	head.put_u16(3)
	head.put_u16(int(RoadLettering.EM))
	for i in 2:
		head.put_u64(0)
	for v in [-100, -DESCENT, 1000, ASCENT]:
		head.put_16(v)
	for v in [0, 8, 2, 1, 0]:
		head.put_16(v)
	var hhea := _buffer()
	hhea.put_u32(0x00010000)
	for v in [ASCENT, -DESCENT, 0, 1000, 0, 0, 1000, 1, 0, 0, 0, 0, 0, 0, 0, glyphs.size()]:
		hhea.put_16(v)
	var maxp := _buffer()
	maxp.put_u32(0x00010000)
	for v in [glyphs.size(), most_points, most_contours, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0]:
		maxp.put_u16(v)
	_write({"OS/2": _os2(), "cmap": _cmap(), "glyf": glyf, "head": head, "hhea": hhea,
			"hmtx": hmtx, "loca": loca, "maxp": maxp, "name": _names(), "post": _post()})
	quit()


func _buffer() -> StreamPeerBuffer:
	var buffer := StreamPeerBuffer.new()
	buffer.big_endian = true
	return buffer


## One simple glyph: a contour for each piece. They overlap, which TrueType fills solid.
func _glyph_data(c: String) -> Dictionary:
	var out := _buffer()
	var pieces: Array = RoadLettering.pieces(c)
	var points: Array[Vector2i] = []
	var ends := []
	for piece: PackedVector2Array in pieces:
		# TrueType's outlines go clockwise.
		for i in range(piece.size() - 1, -1, -1):
			points.append(Vector2i(piece[i].round()))
		ends.append(points.size() - 1)
	if points.is_empty():
		return {"data": PackedByteArray(), "left": 0, "points": 0, "contours": 0}
	var low := points[0]
	var high := points[0]
	for p in points:
		low = low.min(p)
		high = high.max(p)
	out.put_16(ends.size())
	for v in [low.x, low.y, high.x, high.y]:
		out.put_16(v)
	for end in ends:
		out.put_u16(end)
	out.put_u16(0)
	for i in points.size():
		out.put_u8(1)
	var last := Vector2i.ZERO
	for p in points:
		out.put_16(p.x - last.x)
		last.x = p.x
	for p in points:
		out.put_16(p.y - last.y)
		last.y = p.y
	while out.get_position() % 4:
		out.put_u8(0)
	return {"data": out.data_array, "left": low.x, "points": points.size(), "contours": ends.size()}


## Format 4: a segment for each character, which is plenty for so few.
func _cmap() -> StreamPeerBuffer:
	var out := _buffer()
	var count := CHARS.length() + 1
	for v in [0, 1, 3, 1]:
		out.put_u16(v)
	out.put_u32(12)
	var power := int(floor(log(count) / log(2)))
	for v in [4, 16 + count * 8, 0, count * 2, 2 << power, power, count * 2 - (2 << power)]:
		out.put_u16(v)
	for pass_ in 2:
		for c in CHARS:
			out.put_u16(c.unicode_at(0))
		out.put_u16(0xFFFF)
		if pass_ == 0:
			out.put_u16(0)
	for i in CHARS.length():
		out.put_u16((i + 1 - CHARS.unicode_at(i)) & 0xFFFF)
	out.put_u16(1)
	for i in count:
		out.put_u16(0)
	return out


func _names() -> StreamPeerBuffer:
	var out := _buffer()
	var names := {1: FAMILY, 2: "Regular", 4: FAMILY, 6: FAMILY.replace(" ", "")}
	out.put_u16(0)
	out.put_u16(names.size())
	out.put_u16(6 + names.size() * 12)
	var text := _buffer()
	for id in names:
		for v in [3, 1, 0x409, id, names[id].length() * 2, text.get_position()]:
			out.put_u16(v)
		for c in names[id]:
			text.put_u16(c.unicode_at(0))
	out.put_data(text.data_array)
	return out


func _post() -> StreamPeerBuffer:
	var out := _buffer()
	out.put_u32(0x00030000)
	out.put_u32(0)
	out.put_16(-100)
	out.put_16(50)
	for i in 5:
		out.put_u32(0)
	return out


func _os2() -> StreamPeerBuffer:
	var out := _buffer()
	for v in [4, 480, 700, 5, 0, 650, 600, 0, 75, 650, 600, 0, 350, 50, 250, 0]:
		out.put_16(v)
	for i in 10:
		out.put_u8(0)
	for i in 4:
		out.put_u32(0)
	out.put_data("BRWN".to_ascii_buffer())
	for v in [0x40, 32, 122, ASCENT, -DESCENT, 0, ASCENT, DESCENT]:
		out.put_16(v)
	out.put_u32(1)
	out.put_u32(0)
	for v in [500, 700, 0, 32, 0]:
		out.put_16(v)
	return out


func _write(tables: Dictionary) -> void:
	var out := _buffer()
	out.put_u32(0x00010000)
	for v in [tables.size(), 128, 3, tables.size() * 16 - 128]:
		out.put_u16(v)
	var at := 12 + tables.size() * 16
	var body := _buffer()
	for tag in tables:
		var data: PackedByteArray = tables[tag].data_array
		var length := data.size()
		while data.size() % 4:
			data.append(0)
		out.put_data(tag.to_ascii_buffer())
		var total := 0
		for i in range(0, data.size(), 4):
			total += (data[i] << 24) | (data[i + 1] << 16) | (data[i + 2] << 8) | data[i + 3]
		out.put_u32(total & 0xFFFFFFFF)
		out.put_u32(at + body.get_position())
		out.put_u32(length)
		body.put_data(data)
	out.put_data(body.data_array)
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	FileAccess.open(OUT, FileAccess.WRITE).store_buffer(out.data_array)
	print("%s: %d letters, %d bytes" % [OUT, CHARS.length(), out.data_array.size()])
