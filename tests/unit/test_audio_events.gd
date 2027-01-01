extends GutTest
## M1AUDIO: every mapped event names a sound AudioDirector builds; each screen has a music context; a screen change sets
## the expected context (a spy stands in for the autoload: no real audio); the volume sliders reach the director.

const SCENE := "res://scenes/b/b_game.tscn"
const SAVE := "user://gut_audio_events.save"


class Spy extends Node:
	var sfx: Array[String] = []
	var music: Array[String] = []

	func play_sfx(name: String) -> void:
		sfx.append(name)

	func play_music(ctx: String, _corp: StringName = &"") -> void:
		if music.is_empty() or music[-1] != ctx:
			music.append(ctx)


func before_each() -> void:
	AudioEvents.reset()


func test_every_event_names_an_existing_sfx() -> void:
	for e in AudioEvents.SFX:
		assert_true(AudioDirector._sfx.has(AudioEvents.sfx_of(e)), "event %s -> %s" % [e, AudioEvents.sfx_of(e)])
	for e in [&"ui_press", &"ui_confirm", &"ui_refuse", &"card_pick", &"card_play", &"send_it", &"wedge_taken", &"wedge_lost",
			&"fight_won", &"fight_lost", &"guided_step", &"raid_send", &"raid_fire", &"site_lost", &"raid_end", &"reward_pick", &"map_move"]:
		assert_true(AudioEvents.SFX.has(e), "mapped: %s" % e)


func test_music_contexts_exist() -> void:
	for sc in AudioEvents.MUSIC:
		assert_true(AudioDirector.CONTEXTS.has(AudioEvents.music_of(sc)), sc)


func test_moves_make_their_events() -> void:
	assert_eq(AudioEvents.events_for("x", false, "map", "map"), [&"ui_refuse"])
	assert_eq(AudioEvents.events_for("fw:send", true, "fight", "fight", {"wedges_gain": 1}), [&"send_it", &"wedge_taken"])
	assert_eq(AudioEvents.events_for("fw:play:0@1", true, "fight", "fight"), [&"card_play"])
	assert_eq(AudioEvents.events_for("fw:send", true, "fight", "reward", {"wedges_gain": -1, "fight_over": "lost"}), [&"send_it", &"wedge_lost", &"fight_lost"])
	assert_eq(AudioEvents.events_for("fw:play:0@1", true, "fight", "fight", {"guided": true}), [&"guided_step"])
	assert_eq(AudioEvents.events_for("round", true, "raid", "raid", {"site_lost": true}), [&"raid_send", &"raid_fire", &"site_lost"])
	assert_eq(AudioEvents.events_for("continue", true, "raid", "after"), [&"raid_end"])
	assert_eq(AudioEvents.events_for("site:a@0", true, "map", "netrun"), [&"map_move"])
	assert_eq(AudioEvents.events_for("pick:1", true, "reward", "map"), [&"reward_pick"])


func test_repeats_are_rate_capped() -> void:
	var spy := Spy.new()
	add_child_autofree(spy)
	AudioEvents.play(&"raid_fire", spy, 1000)
	AudioEvents.play(&"raid_fire", spy, 1050)
	AudioEvents.play(&"raid_fire", spy, 1200)
	assert_eq(spy.sfx.size(), 2)


func test_screen_music_does_not_restart_in_the_same_context() -> void:
	var spy := Spy.new()
	add_child_autofree(spy)
	for sc in ["title", "map", "ops", "netrun", "fight", "fight", "raid", "after"]:
		AudioEvents.music_for_screen(sc, spy)
	assert_eq(spy.music, ["rebel_cell", "grid", "hq", "netrun", "combat", "raid"])


func test_title_and_new_campaign_set_the_screen_music() -> void:
	AudioDirector.muted = true
	AudioDirector.stop_music()
	AudioDirector.played.clear()
	var game: BGame = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE
	assert_eq(AudioDirector.current_context, "rebel_cell", "the title bed")
	game.new_campaign(7)
	assert_eq(AudioDirector.current_context, AudioEvents.music_of(String(game.gs.c.screen)), "the first screen's bed")
	AudioDirector.muted = false
	AudioDirector.stop_music()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func test_volume_sliders_reach_the_director() -> void:
	var m0: float = Settings.master_volume
	var s0: float = Settings.sfx_volume
	var u0: float = Settings.music_volume
	Settings.set_master_volume(0.5)
	Settings.set_sfx_volume(0.25)
	Settings.set_music_volume(0.4)
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Master")), linear_to_db(0.5), 0.01, "master")
	assert_almost_eq(AudioDirector._players[0].volume_db, linear_to_db(0.25), 0.01, "sfx")
	assert_almost_eq(AudioDirector._music_player.volume_db, linear_to_db(0.4), 0.01, "music")
	Settings.set_master_volume(m0)
	Settings.set_sfx_volume(s0)
	Settings.set_music_volume(u0)
