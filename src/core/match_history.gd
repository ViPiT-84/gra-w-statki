class_name MatchHistory
extends RefCounted
## Dziennik kapitana (wydanie 1.7): ostatnie partie z zapisem do powtórki, w pliku JSON.

const DEFAULT_PATH := "user://dziennik.json"
const MAX_RECORDS := 20


static func load_records(path: String = DEFAULT_PATH) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var out: Array = []
	if typeof(parsed) == TYPE_ARRAY:
		for r in parsed:
			if MatchRecord.is_valid(r):
				out.append(r)
	return out


## Dopisuje partię na początek (najnowsza pierwsza) i przycina listę.
static func push(records: Array, record: Dictionary) -> Array:
	var out := records.duplicate()
	out.push_front(record)
	while out.size() > MAX_RECORDS:
		out.pop_back()
	return out


static func save_records(records: Array, path: String = DEFAULT_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(records))
	file.close()
	return true


## Podsumowanie listy partii do nagłówka dziennika.
static func summary(records: Array) -> Dictionary:
	var wins := 0
	var best_acc := 0
	var fastest := 0
	for r in records:
		if bool(r.get("won", false)):
			wins += 1
			var shots := int(r.get("shots", 0))
			if fastest == 0 or shots < fastest:
				fastest = shots
		best_acc = maxi(best_acc, int(r.get("accuracy", 0)))
	return {"games": records.size(), "wins": wins, "best_accuracy": best_acc, "fastest_win": fastest}
