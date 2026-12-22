class_name StarClock extends CanvasLayer
## The three stars in the corner of a level, which drain away as the run goes on. What's left
## when the player gets out is what he earns.

## Room around the stars on their strip of tarmac, which keeps them clear of pale floors.
const MARGIN := Vector2(18, 12)

var row := StarRow.new()

@onready var world: World = get_parent()


func _ready() -> void:
	var strip := ColorRect.new()
	strip.color = Town.TARMAC
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(32, 28)
	add_child(strip)
	row.position = MARGIN
	strip.add_child(row)
	strip.size = row.custom_minimum_size + MARGIN * 2
	visible = world.level >= 0
	# The end screens pause the game, so this can't wait for _process.
	world.won.connect(hide)
	world.game_over.connect(hide)


func _process(_delta: float) -> void:
	if visible:
		row.fills = Progress.left_of_stars(world.level, world.time)
