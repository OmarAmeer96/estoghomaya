class_name ThingBody
extends MeshInstance3D
## What is seen of a thing, for real ones and hiders alike. Where no sun can come in through the street door, it does not have
## to throw a sun shadow: that saves half of the drawing. It depends on the place alone, so it is the same for everything there.


func _init() -> void:
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	layers = Shop.LAYER_THINGS
	set_notify_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED or what == NOTIFICATION_ENTER_TREE:
		var want := Flat.thing_layers(global_position) if Place.now == "flat" else Shop.LAYER_THINGS | (Shop.LAYER_IN_SUN if Shop.in_sun(global_position) else 0)
		if layers != want:
			layers = want
