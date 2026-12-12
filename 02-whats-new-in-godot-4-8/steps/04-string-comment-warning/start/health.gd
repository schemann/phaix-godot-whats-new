extends Label
## Shows the player's health: it starts at 3 and heals one point.

var health: int = 3


func _ready() -> void:
	heal(1)


func heal(amount: int) -> void:
	"""Heals the player."""
	health += amount
	text = "Health: %d" % health
