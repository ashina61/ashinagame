extends StyleBox
## Draws a frame painted at 2x (assets/ui/frames/<name>.svg or .png) as a
## nine-slice at half size, so corners stay crisp on phones and tablets.
## "fit" mode draws the whole picture into the largest centred square at the
## top of the rect (round medallions with a caption under them).

var texture: Texture2D
## Slice margins in logical pixels (the texture holds twice as many).
var slice := [16.0, 16.0, 16.0, 16.0]   # left, top, right, bottom
var fit := false
var modulate := Color.WHITE

func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if texture == null:
		return
	var rid := texture.get_rid()
	var ts := texture.get_size()
	if fit:
		var d := minf(rect.size.x, rect.size.y)
		var r := Rect2(rect.position + Vector2((rect.size.x - d) * 0.5, 0), Vector2(d, d))
		RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, r, rid, Rect2(Vector2.ZERO, ts), modulate)
		return
	var l: float = minf(slice[0], rect.size.x * 0.5)
	var t: float = minf(slice[1], rect.size.y * 0.5)
	var rr: float = minf(slice[2], rect.size.x * 0.5)
	var b: float = minf(slice[3], rect.size.y * 0.5)
	var sx := [0.0, slice[0] * 2.0, ts.x - slice[2] * 2.0, ts.x]
	var sy := [0.0, slice[1] * 2.0, ts.y - slice[3] * 2.0, ts.y]
	var dx := [rect.position.x, rect.position.x + l, rect.end.x - rr, rect.end.x]
	var dy := [rect.position.y, rect.position.y + t, rect.end.y - b, rect.end.y]
	for j in 3:
		for i in 3:
			var dst := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			if dst.size.x <= 0.0 or dst.size.y <= 0.0:
				continue
			var src := Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j])
			RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, dst, rid, src, modulate)
