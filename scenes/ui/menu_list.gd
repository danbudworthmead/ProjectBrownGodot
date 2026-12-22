class_name MenuList extends VBoxContainer
## A column of menu buttons for the keyboard or mouse. The focused button is the
## highlighted one, and moving the mouse over a button focuses it. A mouse that's just
## resting where a button appears doesn't, so Enter always starts on the first button.


## Quiet while the list opens and focuses its first button by itself.
var _opening := false


func add_button(text: String, on_pressed: Callable, sound := &"ui_select") -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(Sounds.play.bind(sound))
	button.pressed.connect(on_pressed)
	return add_item(button)


func add_item(button: Button) -> Button:
	button.gui_input.connect(_on_button_input.bind(button))
	# Buttons draw their hover colour even when focused, so match it to the highlight.
	button.focus_entered.connect(func():
		button.add_theme_color_override("font_hover_color", button.get_theme_color("font_focus_color")))
	button.focus_entered.connect(_on_button_focused)
	button.focus_exited.connect(button.remove_theme_color_override.bind("font_hover_color"))
	add_child(button)
	return button


## Show the list with a button focused: the first, unless told otherwise.
func open(focused := 0) -> void:
	show()
	_opening = true
	if get_child_count() > focused:
		(get_child(focused) as Button).grab_focus()
	_opening = false


func _on_button_focused() -> void:
	if not _opening:
		Sounds.play(&"ui_move")


func _on_button_input(event: InputEvent, button: Button) -> void:
	if event is InputEventMouseMotion and event.relative != Vector2.ZERO and not button.has_focus():
		button.grab_focus()
