class_name Wish
extends RefCounted
## What a player wants to do right now, whatever they hold: thumbs, or mouse and keyboard.
var move := Vector2.ZERO                   ## x right, y back; length 0 to 1
var yaw := 0.0
var pitch := -0.12
var jump := false                          ## held
var fire := false                          ## held
var turn := 0.0                            ## radians to turn the object since the last look, then set to 0
