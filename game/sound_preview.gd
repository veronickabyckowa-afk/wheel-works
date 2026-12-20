extends SceneTree
# Export the exact game PCM sources for offline audio review.
const Bank=preload("res://sound_design.gd")
func _initialize():
	var dest:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	for id in Bank.PROFILES:Bank.loop_for(id).save_to_wav(dest.path_join(id+".wav"))
	for id in ["step_concrete","step_steel","step_outside","start","stop"]:Bank.foley(id).save_to_wav(dest.path_join(id+".wav"))
	Bank.score().save_to_wav(dest.path_join("score.wav"))
	quit()
