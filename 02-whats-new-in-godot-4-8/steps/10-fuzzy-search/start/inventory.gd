extends Control
## A backpack with a search box: the list shows the items that match what is typed.

const ITEMS: PackedStringArray = [
	"Iron Sword", "Potion of Healing", "Wooden Shield", "Greater Health Potion", "Rope", "Poison Vial",
	"Torch", "Leather Boots", "Mana Elixir", "Silver Key", "Healing Herb", "Bread Loaf", "Oak Bow",
]
@onready var search: LineEdit = $Search
@onready var list: ItemList = $List

func _ready() -> void:
	search.text_changed.connect(filter)
	search.grab_focus()
	filter()

## Fills the list: every item while the box is empty, else the items that match the text.
func filter(_text: String = "") -> void:
	list.clear()
	for item in ITEMS if search.text.is_empty() else matches(search.text):
		list.add_item(item)

## The items that contain the query, ignoring upper and lower case.
func matches(query: String) -> PackedStringArray:
	var found := PackedStringArray()
	for item in ITEMS:
		if item.to_lower().contains(query.to_lower()):
			found.append(item)
	return found
