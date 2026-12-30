extends Node
## Prints a fingerprint of the shop's arrangement over many seeds
func _ready() -> void:
	var all := ""
	for s in 300:
		for t in Arrangement.make(s):
			all += "%s%d%s" % [t.kind, t.look, var_to_str(t.place)]
	print("FINGERPRINT ", all.sha256_text(), " ", all.length())
	get_tree().quit()
