extends Node2D
## Painted coordinates, independent of the import resolution and camera.
var stage := -1

func set_stage(value: int) -> void:
	if value != stage:
		stage = value
		queue_redraw()

func _draw() -> void:
	if stage < 1:
		return
	draw_set_transform(Vector2(-1280, -720), 0, Vector2(2560.0/1672, 1440.0/941))
	for p in [Vector2(853,664),Vector2(911,664),Vector2(628,364),Vector2(997,366)]:
		_standard(p)
	if stage >= 2:
		for p in [Vector2(412,67),Vector2(595,45),Vector2(735,48),Vector2(960,50),Vector2(1083,82),Vector2(1394,232),Vector2(1435,481),Vector2(336,596),Vector2(509,646),Vector2(702,668),Vector2(1080,653)]:
			_standard(p)
	if stage >= 3:
		for p in [Vector2(686,365),Vector2(944,365),Vector2(686,473),Vector2(944,473)]:
			_fountain(p)

func _standard(p: Vector2) -> void:
	draw_line(p, p+Vector2(14,4),Color("392a1966"),3)
	draw_line(p,p-Vector2(0,32),Color("4b3020"),3)
	draw_line(p-Vector2(1,0),p-Vector2(1,32),Color("ecc075"),1)
	draw_circle(p-Vector2(0,33),2.2,Color("ffd376"))
	var q := p-Vector2(0,30)
	draw_colored_polygon(PackedVector2Array([q,q+Vector2(16,3),q+Vector2(12,9),q+Vector2(16,15),q+Vector2(0,13)]), Color("992822"))
	draw_line(q+Vector2(1,1),q+Vector2(15,4),Color("ffbe68"),1.4)
	draw_circle(q+Vector2(7,7),3,Color("ffe6be"))
	draw_circle(q+Vector2(8,6.5),2.4,Color("992822"))

func _fountain(p: Vector2) -> void:
	draw_set_transform(Vector2(-1280,-720)+p*Vector2(2560.0/1672,1440.0/941),0,Vector2(1.53,0.79))
	for i in 5:
		draw_circle(Vector2(0, [6,4,1,0,0][i]), [18,17,16,13,11][i], Color(["49361977","896849","fce5b6","766350","38a5aa"][i]))
	draw_line(Vector2.ZERO,Vector2(0,-19),Color("f9e3b6"),5)
	draw_circle(Vector2(0,-16),7,Color("fff2d6"))
	draw_circle(Vector2(0,-18),5,Color("74d2cb"))
	draw_line(Vector2(0,-17),Vector2(0,-29),Color("e6fffe"),1.8)
