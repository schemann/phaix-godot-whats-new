class_name Player
extends Node
## The player: it has health and loses it when it takes damage.

var health: int = 10


## Takes away health.
func apply_damage(amount: int) -> void:
	health = maxi(health - amount, 0)
