extends SceneTree
## Headless check that the game screen fits every window shape, from a small
## phone to a desktop, in every phase; that rotating keeps the game going; and
## that tiles can be placed by tapping as well as dragging. Run with:
##   godot --headless --path <proj> --script sim/check_layout.gd

const Phase = AcqEnums.GamePhase
const SIZES := {
	"small phone": Vector2(360, 640),
	"phone": Vector2(390, 844),
	"phone on its side": Vector2(844, 390),
	"small phone on its side": Vector2(640, 360),
	"tablet": Vector2(820, 1180),
	"small window": Vector2(1000, 620),
	"desktop": Vector2(1280, 800),
	"large desktop": Vector2(1920, 1080),
}
const PHASES := ["place", "tapped", "buy", "tie", "dispose", "over"]

var passed := 0
var failed := 0
var _holder: Control
var _scene
var _cases := []
var _case := -1
var _wait := 0

func _process(_dt: float) -> bool:
	if _case == -1:
		for fantasy in [false, true]:
			for size_name in SIZES:
				for phase in PHASES:
					_cases.append([size_name, phase, fantasy])
		_check_tap_to_place()
		_next_case()
		return false
	# Containers need a few frames to settle after a resize or rebuild.
	_wait += 1
	if _wait < 4:
		return false
	_check_fits()
	if _case + 1 < _cases.size():
		_next_case()
		return false
	print("==== %d passed, %d failed ====" % [passed, failed])
	quit(1 if failed > 0 else 0)
	return true

func _open(size: Vector2, fantasy := false) -> void:
	if _holder:
		_holder.free()
	_holder = Control.new()
	get_root().add_child(_holder)
	_holder.size = size
	_scene = load("res://ui/game/Game.tscn").instantiate()
	_holder.add_child(_scene)
	_scene._animations_enabled = false
	if fantasy:
		_scene._theme = load(_scene.THEME_PATHS["fantasy"])
		_scene._build_layout()

func _next_case() -> void:
	_case += 1
	_wait = 0
	var c: Array = _cases[_case]
	# Start on the opposite shape so every case also covers a live resize.
	_open(Vector2(1280, 800) if SIZES[c[0]].x < 1000 else Vector2(390, 844), c[2])
	if c[1] == "over":
		_scene._generate_near_endgame()
		_scene.session.send_action(Action.make_place_tile(0, Vector2i(10, 4)))
		_scene.session.send_action(Action.make_buy_stock(0, {}, true))
	else:
		_scene._generate_midgame()
		match c[1]:
			"tapped": _scene.select_tile(Vector2i(4, 4))
			"buy": _scene.session.send_action(Action.make_place_tile(0, Vector2i(11, 0)))
			"tie": _scene.session.send_action(Action.make_place_tile(0, Vector2i(7, 4)))
			"dispose": _scene.session.send_action(Action.make_place_tile(0, Vector2i(4, 4)))
	_holder.size = SIZES[c[0]]

func _check_fits() -> void:
	var label := "%s, %s%s" % [_cases[_case][0], _cases[_case][1], ", fantasy" if _cases[_case][2] else ""]
	var screen := Rect2(Vector2.ZERO, _holder.size).grow(0.5)
	check(screen.encloses(_scene._board_grid.get_global_rect()), "%s: whole board on screen" % label)
	var side: Control = _scene._side
	check(side.size.x <= _scene._side_scroll.size.x + 0.5, "%s: side column not cut off (%s > %s)" % [
		label, side.size.x, _scene._side_scroll.size.x])
	check(screen.encloses(_scene._side_scroll.get_global_rect()), "%s: side column on screen" % label)
	if _scene._portrait:
		check(screen.encloses(_scene._rack_box.get_global_rect()), "%s: hand pinned on screen" % label)
	if _cases[_case][0] == "desktop":
		check(side.size.y <= _scene._side_scroll.size.y + 0.5, "%s: nothing to scroll" % label)

func _check_tap_to_place() -> void:
	_open(Vector2(390, 844))
	_scene._generate_midgame()
	var st: GameState = _scene.state
	_scene._cells[Vector2i(8, 6)].pressed.emit()
	check(_scene._selected_coord.x == -1, "a blocked tile cannot be picked")
	_scene._cells[Vector2i(0, 8)].pressed.emit()
	check(_scene._selected_coord.x == -1, "a square with no matching tile cannot be picked")
	_scene._find_rack_tile_node(Vector2i(11, 0)).pressed.emit()
	check(_scene._selected_coord == Vector2i(11, 0), "tapping a tile picks it")
	check(st.phase == Phase.PLACE_TILE, "picking does not commit the move")
	var place: Button = _scene._action_box.get_child(0)
	check(place.text == "Place 12A", "a Place button is offered")
	place.pressed.emit()
	check(st.phase == Phase.BUY_STOCK, "Place commits the move")
	check(_scene._selected_coord.x == -1, "the pick is cleared afterwards")

	# Lifting a tile to drag it fires its button; that must not count as a tap.
	_scene._generate_midgame()
	_scene.begin_drag(Vector2i(4, 4))
	_scene.select_tile(Vector2i(4, 4))
	check(_scene._selected_coord.x == -1, "dragging a tile does not pick it")
	_scene.end_drag()

	# With nothing to place, the screen offers a way on to buying.
	_scene._generate_midgame()
	_scene.state.players[0].rack = [Vector2i(8, 6)] as Array[Vector2i]
	_scene._refresh_all()
	var skip: Button = _scene._action_box.get_child(0)
	check(skip.text == "Skip to Buying", "a blocked hand offers Skip")
	skip.pressed.emit()
	check(_scene.state.phase == Phase.BUY_STOCK, "Skip moves on to buying")

func check(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s" % msg)
