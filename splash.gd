extends TextureRect

const GAME = "res://main.tscn"
const PORTRAIT = "res://art/splash_portrait.png"
const LANDSCAPE = "res://art/splash_landscape.png"

func _ready():
	resized.connect(_fit_art)
	_fit_art()
	# Keep the game and its atlases out of the first frame's dependencies.
	if ResourceLoader.load_threaded_request(GAME) != OK:
		_open_game.call_deferred()

func _fit_art():
	var path = PORTRAIT if size.y > size.x else LANDSCAPE
	if texture == null or texture.resource_path != path:
		texture = load(path)

func _process(_delta):
	match ResourceLoader.load_threaded_get_status(GAME):
		ResourceLoader.THREAD_LOAD_LOADED:
			_open_game(ResourceLoader.load_threaded_get(GAME))
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_open_game()

func _open_game(scene: PackedScene = null):
	set_process(false)
	var tree = get_tree()
	var err = tree.change_scene_to_packed(scene) if scene else tree.change_scene_to_file(GAME)
	if err != OK:
		push_error("Cannot open %s: %s" % [GAME, error_string(err)])
