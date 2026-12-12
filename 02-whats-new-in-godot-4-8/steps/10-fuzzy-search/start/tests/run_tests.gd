extends SceneTree
## Step 10, FuzzySearch: the checks of the start and the end project.
##   godot --headless --path . -s tests/run_tests.gd
## Types the query as the video does (a set of the box's text, then a call of filter(): setting LineEdit.text does not emit text_changed).

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 10 %s" % [Engine.get_version_info()["string"], side])
	var end := side == "end"
	var inv: Control = load("res://main.tscn").instantiate()
	root.add_child(inv)
	await _frames(3)
	var search: LineEdit = inv.get_node("Search")
	var list: ItemList = inv.get_node("List")
	check(list.item_count == 13, "an empty box lists all 13 items (%d)" % list.item_count)
	# typing, character by character, as the video does
	var query := "health potion"
	var typed := ""
	for c in query:
		typed += c
		search.text = typed
		search.caret_column = typed.length()
		inv.filter()
		await _frames(1)
		print("TYPED \"%s\" -> %s" % [typed, _items(list)])
	var found := _items(list)
	if end:
		check(found == ["Greater Health Potion", "Potion of Healing"], "end: \"health potion\" lists %s (RC 1 order)" % [found])
	else:
		check(found == ["Greater Health Potion"], "start: \"health potion\" lists %s" % [found])
	# more queries: single words, upper case, the words swapped, initials, another item and a nonsense word
	for q in ["health", "potion", "HEALTH POTION", "potion health", "hp", "sword", "xyz"]:
		search.text = q
		inv.filter()
		await _frames(1)
		print("QUERY \"%s\" -> %s" % [q, _items(list)])
	# the score and the matched characters of every hit of "health potion" (end side: the API itself)
	if end:
		var fuzzy := FuzzySearch.new()
		for r in fuzzy.search_all("health potion", inv.ITEMS):
			print("MATCH \"%s\" score %d original_index %d substrings %s" % [r.target, r.score, r.original_index, r.get_matched_substrings()])
		print("DEFAULTS max_results %d filter_low_scores %s filter_cutoff %s filter_factor %s max_misses %d case_sensitive %s use_exact_tokens %s start_offset %d" % [
			fuzzy.max_results, fuzzy.filter_low_scores, fuzzy.filter_cutoff, fuzzy.filter_factor, fuzzy.max_misses, fuzzy.case_sensitive, fuzzy.use_exact_tokens, fuzzy.start_offset])
		print("EMPTY QUERY search_all(\"\") -> %d results" % fuzzy.search_all("", inv.ITEMS).size())
	search.text = ""
	inv.filter()
	await _frames(1)
	check(list.item_count == 13, "an empty box lists all 13 items again")
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)


func _items(list: ItemList) -> Array:
	var out := []
	for i in list.item_count:
		out.append(list.get_item_text(i))
	return out
