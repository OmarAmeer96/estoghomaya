extends Node
## Runs one test or tool as a part of the game: godot --path . res://tests/run.tscn -- --do=tests/test_reach.gd [what it wants]
func _ready() -> void:
	var n: Node = load("res://" + Platform.arg("do")).new()
	n.name = "test"
	add_child(n)

## What follows after --do=..., for tools with plain words
static func words() -> Array:
	return Array(OS.get_cmdline_user_args()).filter(func(a): return not a.begins_with("--"))
