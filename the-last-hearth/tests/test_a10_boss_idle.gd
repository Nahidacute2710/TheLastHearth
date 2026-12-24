extends "res://tests/test_case.gd"
## A10: the Foreman and the Ash Antler never freeze: standing they breathe, and phases 2-3 loop like 1.


## Standing still they still live: chest, smoke, burning tines. Eight pictures, none like the next.
func test_foreman_and_antler_move_while_standing() -> void:
	for path: String in ["res://assets/enemies/hollow_foreman/enm_hollow_foreman_v2_frames.tres", "res://assets/enemies/ash_antler/enm_ash_antler_v2_frames.tres"]:
		var frames: SpriteFrames = load(path) as SpriteFrames
		for anim: StringName in frames.get_animation_names():
			var first: StringName = StringName(String(anim).replace("_p2", "").replace("_p3", ""))
			check_eq(frames.get_animation_loop(anim), frames.get_animation_loop(first), "%s: loops like %s" % [anim, first])
		for suffix: String in ["", "_p2", "_p3"]:
			for dir: String in ["down", "up", "side"]:
				var anim: StringName = StringName("idle%s_%s" % [suffix, dir])
				check(frames.get_frame_count(anim) == 8 and frames.get_animation_loop(anim), "%s %s: eight pictures, looping" % [path.get_file(), anim])
				var before: PackedByteArray = PackedByteArray()
				for i: int in frames.get_frame_count(anim) + 1:
					var data: PackedByteArray = frames.get_frame_texture(anim, i % frames.get_frame_count(anim)).get_image().get_data()
					check(data != before, "%s %s: picture %d differs from the one before" % [path.get_file(), anim, i])
					before = data
