extends Control
## The HUD: it shows the player's health. Hit 3 is connected in the scene file, Hit 1 and Poison here.

@onready var player: Player = $Player
@onready var label: Label = $Health


func _ready() -> void:
	$Hit1.pressed.connect(hit)
	$Poison.pressed.connect(poison)


func _process(_delta: float) -> void:
	label.text = "Health: %d" % player.health


func hit() -> void:
	player.apply_damage(1)


func poison() -> void:
	player.call("take_damage", 1)
