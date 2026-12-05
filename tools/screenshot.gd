extends SceneTree
## Loads a scene, waits some frames, saves a PNG of the viewport.
## Args (after --): --out=path --scene=res://... --frames=N --yaw= --pitch= --dist= --quality=0..2

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1]
	var out: String = args.get("out", "screenshot.png")
	var scene_path: String = args.get("scene", "res://scenes/black_hole_showcase.tscn")
	var frames := int(args.get("frames", "60"))
	var settings := root.get_node_or_null("Settings")
	if settings and args.has("quality"):
		settings.set("quality", int(args["quality"]))
	var scene := (load(scene_path) as PackedScene).instantiate()
	if args.has("remove"):
		for n in String(args["remove"]).split(","):
			var node := scene.get_node_or_null(n)
			if node:
				node.free()
	root.add_child(scene)
	# --shader=NodePath:param=value[;...] overrides shader uniforms (debugging).
	if args.has("shader"):
		for spec in String(args["shader"]).split(";"):
			var parts := spec.split(":", true, 1)
			var kv := parts[1].split("=", true, 1)
			var gi := scene.get_node(parts[0]) as GeometryInstance3D
			(gi.material_override as ShaderMaterial).set_shader_parameter(kv[0], str_to_var(kv[1]))
	# --set=NodePath:prop=value[;...] sets properties after a few frames.
	if args.has("set"):
		for i in 5:
			await process_frame
		for spec in String(args["set"]).split(";"):
			var parts := spec.split(":", true, 1)
			var kv := parts[1].split("=", true, 1)
			scene.get_node(parts[0]).set(kv[0], str_to_var(kv[1]))
	if args.has("no_glow"):
		var we := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we:
			we.environment.glow_enabled = false
	var rig := scene.get_node_or_null("CameraRig")
	if rig and rig.has_method("set_view"):
		rig.set("auto_orbit", false)
		rig.call("set_view",
			float(args.get("yaw", str(rig.get("yaw")))),
			float(args.get("pitch", str(rig.get("pitch")))),
			float(args.get("dist", str(rig.get("distance")))))
	if args.has("hide_hud"):
		var hud := scene.get_node_or_null("HUD") as CanvasLayer
		if hud:
			hud.visible = false
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("Saved screenshot: ", out)
	quit(0)
