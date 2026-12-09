extends SceneTree

const CHECKMARK_TEXTURE: Texture2D = preload("res://assets/ui/runi_v55/icons/check.svg")

func _initialize() -> void:
	if CHECKMARK_TEXTURE == null:
		push_error("V60 checkmark texture failed to load.")
		quit(1)
		return
	var actual_size := Vector2i(CHECKMARK_TEXTURE.get_width(), CHECKMARK_TEXTURE.get_height())
	if actual_size != Vector2i(64, 64):
		push_error("V60 checkmark texture has unexpected size: %s" % actual_size)
		quit(1)
		return
	print("V60_CHECKMARK_SUMMARY passed=1 failed=0 size=64x64")
	quit(0)
