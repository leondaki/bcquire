extends Control
## Pre-game menu: every player starts here. Captures a display name and a
## mode (offline Hotseat, host a LAN game, or join one), stashes the choice
## into the NetConfig autoload, then hands off to ui/game/Game.tscn, whose
## _ready() reads NetConfig and kicks off the matching session automatically
## (see game.gd's _ready()/_host_networked_game()/_join_networked_game()).

var _name_edit: LineEdit
var _host_port_edit: LineEdit
var _join_addr_edit: LineEdit
var _join_port_edit: LineEdit
var _join_code_edit: LineEdit
var _status_lbl: Label

func _ready() -> void:
	_build_layout()

func _build_layout() -> void:
	UiStyle.apply_screen_scale(get_window())
	var t: ThemeDef = load("res://theme/default_theme.tres")
	theme = UiStyle.make_theme(t)

	var bg := ColorRect.new()
	bg.color = t.color_background
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Scrolls when the screen is too short, such as a phone on its side.
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_top", 16)
	scroll.add_child(margin)
	margin.add_child(center)

	var root := VBoxContainer.new()
	root.custom_minimum_size = Vector2(336, 0)
	root.add_theme_constant_override("separation", 14)
	center.add_child(root)

	var logo := UiStyle.make_logo(t, 44)
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(logo)

	_name_edit = _field("Player 1", "Your name")
	var who := _section(root, t, "Your name")
	who.add_child(_name_edit)

	var online := _section(root, t, "Play online")
	var host_online := _button("Host Online Game", _on_host_online_pressed)
	UiStyle.make_primary(host_online, t)
	online.add_child(host_online)
	_join_code_edit = _field("", "Join code")
	online.add_child(_row([_join_code_edit, _button("Join", _on_join_online_pressed)]))

	var local := _section(root, t, "Same device")
	local.add_child(_button("Play Hotseat", _on_hotseat_pressed))

	var lan := _section(root, t, "Same network")
	_host_port_edit = _field("8910", "Port")
	var port_lbl := Label.new()
	port_lbl.text = "Port"
	lan.add_child(_row([port_lbl, _host_port_edit, _button("Host", _on_host_pressed)]))
	_join_addr_edit = _field("127.0.0.1", "Host address")
	_join_port_edit = _field("8910", "Port")
	_join_port_edit.size_flags_stretch_ratio = 0.5
	lan.add_child(_row([_join_addr_edit, _join_port_edit, _button("Join", _on_join_pressed)]))

	_status_lbl = Label.new()
	root.add_child(_status_lbl)

## A titled panel; returns the box its controls go into.
func _section(parent: Control, t: ThemeDef, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS   # let a finger drag scroll
	parent.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UiStyle.section_label(title, t))
	return v

func _field(text: String, hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.tooltip_text = hint
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return e

func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(72, 40)
	b.pressed.connect(on_press)
	return b

func _row(controls: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for c in controls:
		row.add_child(c)
	return row

func _player_name() -> String:
	return _name_edit.text if not _name_edit.text.is_empty() else "Player 1"

func _on_hotseat_pressed() -> void:
	NetConfig.set_hotseat(_player_name())
	get_tree().change_scene_to_file("res://ui/game/Game.tscn")

func _on_host_pressed() -> void:
	var port := int(_host_port_edit.text) if _host_port_edit.text.is_valid_int() else 8910
	NetConfig.set_host(_player_name(), port)
	get_tree().change_scene_to_file("res://ui/game/Game.tscn")

func _on_join_pressed() -> void:
	var addr := _join_addr_edit.text if not _join_addr_edit.text.is_empty() else "127.0.0.1"
	var port := int(_join_port_edit.text) if _join_port_edit.text.is_valid_int() else 8910
	NetConfig.set_join(_player_name(), addr, port)
	get_tree().change_scene_to_file("res://ui/game/Game.tscn")

func _on_host_online_pressed() -> void:
	NetConfig.set_host_relay(_player_name())
	get_tree().change_scene_to_file("res://ui/game/Game.tscn")

func _on_join_online_pressed() -> void:
	var code := _join_code_edit.text.strip_edges().to_upper()
	NetConfig.set_join_relay(_player_name(), NetConfig.DEFAULT_RELAY_URL, code)
	get_tree().change_scene_to_file("res://ui/game/Game.tscn")
