class_name SpriteSheet
## Monta um SpriteFrames a partir de uma sprite sheet em grade (uma animação por linha).
##
## anims: Array de [nome, linha, quantidade de quadros, fps, repete?]


static func build_frames(sheet: Texture2D, frame_size: Vector2i, anims: Array) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for a in anims:
		var anim_name: StringName = a[0]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, a[3])
		frames.set_animation_loop(anim_name, a[4])
		for i in range(a[2]):
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			tex.region = Rect2(Vector2(i * frame_size.x, a[1] * frame_size.y), frame_size)
			frames.add_frame(anim_name, tex)
	return frames
