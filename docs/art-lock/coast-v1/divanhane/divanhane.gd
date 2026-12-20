extends Node2D
# Use under a parent with origin at the top left of the 1672 x 941 reference.
const LEVELS := [1,5,10,15,20]
const CENTER := Vector2(835,356)
var building := Sprite2D.new()
@export var level := 1:
	set(value):
		level = maxi(value,1)
		if is_node_ready():
			refresh()

func _ready() -> void:
	var ground := Sprite2D.new()
	ground.texture = load(get_script().resource_path.get_base_dir()+"/plaza.png")
	ground.position = Vector2(835,322)
	add_child(ground)
	var shade := Sprite2D.new()
	shade.texture = load(get_script().resource_path.get_base_dir()+"/shadow.png")
	shade.position = ground.position
	add_child(shade)
	building.centered = false
	building.position = CENTER
	building.offset = -Vector2(312,416)
	building.scale = Vector2.ONE * 0.25
	add_child(building)
	refresh()

func refresh() -> void:
	var stage := LEVELS.bsearch(level,false)
	building.texture = load(get_script().resource_path.get_base_dir()+"/divan_%d.png"%stage)
