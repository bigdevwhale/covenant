extends SceneTree

func _initialize():
	start.call_deferred()

func start():
	var path = ProjectSettings.get_setting("application/run/main_scene")
	var splash = load(path).instantiate()
	root.add_child(splash)
	current_scene = splash
	assert(not ProjectSettings.get_setting("application/boot_splash/show_image"))
	assert(splash.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	assert(splash.size == root.get_visible_rect().size)
	var expected = "portrait" if splash.size.y > splash.size.x else "landscape"
	assert(splash.texture.resource_path == "res://art/splash_%s.png" % expected)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(is_instance_valid(splash) and splash.is_inside_tree())
		var shot = root.get_texture().get_image()
		assert(shot.save_png("res://build/boot-%s.png" % expected) == OK)
	var start_time = Time.get_ticks_msec()
	while current_scene == null or current_scene == splash:
		if Time.get_ticks_msec() - start_time > 30000:
			push_error("Menu did not load")
			quit(1)
			return
		await process_frame
	assert(current_scene.scene_file_path == "res://main.tscn" and current_scene.menu)
	print("PASS: ", expected, " splash -> menu")
	quit()
