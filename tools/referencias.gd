extends SceneTree
## Gera imagens de referência dos personagens para o trailer (Google Flow).
##   godot --path . --script res://tools/referencias.gd -- PASTA_DE_SAIDA

const Kit = preload("res://scripts/draw_kit.gd")
const Pal = preload("res://scripts/palette.gd")

var out_dir: String = "res://docs/referencias"
var canvas: Node2D
var step: int = 0


class Board extends Node2D:
	var mode: String = "lia"
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 720), Color("#060a14"))
		match mode:
			"lia":
				Kit.glow(self, Vector2(640, 360), 260, Pal.CYAN, 0.08)
				Kit.astronaut(self, Vector2(640, 400), 0.0, 1.0, false, false, false, Color.WHITE, 5.0)
			"lia_flutuando":
				Kit.glow(self, Vector2(640, 360), 260, Pal.PURPLE, 0.10)
				Kit.astronaut(self, Vector2(640, 400), 0.6, 1.0, false, false, true, Color.WHITE, 5.0)
			"iris":
				Kit.iris_avatar(self, Vector2(640, 360), 200, 0.0)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Kit.setup()
	canvas = Board.new()
	root.add_child(canvas)


func _process(_delta: float) -> bool:
	step += 1
	var modes: Array = ["lia", "lia_flutuando", "iris"]
	var i: int = step / 4
	if i >= modes.size():
		Kit.release()
		return true
	if step % 4 == 1:
		canvas.mode = modes[i]
		canvas.queue_redraw()
	elif step % 4 == 3:
		var img: Image = root.get_texture().get_image()
		img.save_png("%s/%s.png" % [out_dir, modes[i]])
		print("salvo: ", modes[i])
	return false
